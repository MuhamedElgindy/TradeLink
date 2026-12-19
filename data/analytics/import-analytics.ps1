param([string]$Org = 'TalinDev', [switch]$Execute, [string]$RepUsername = 'salesrep.gindy@tradelink.demo', [string]$ManagerUsername = 'salesmanager.gindy@tradelink.demo')
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$work = Join-Path $root 'resolved'
function Invoke-Sf([string[]]$Arguments) {
    $raw = & sf @Arguments --target-org $Org --json
    $code = $LASTEXITCODE
    $response = ($raw -join "`n") | ConvertFrom-Json
    if ($code -ne 0 -or $response.status -ne 0) { throw ($raw -join "`n") }
    return $response.result
}
function Query([string]$Soql) { (Invoke-Sf @('data','query','--query',$Soql)).records }
function Rows([string]$File) { Import-Csv (Join-Path $root $File) }
function Map([string]$Object,[string]$Key) {
    $m = @{}
    foreach ($r in (Query "SELECT Id,$Key FROM $Object WHERE $Key != null")) {
        if ($m.ContainsKey([string]$r.$Key)) { throw "Duplicate key $Object / $($r.$Key)" }
        $m[[string]$r.$Key] = $r.Id
    }
    return $m
}
function Resolve($Map,[string]$Key) {
    if ([string]::IsNullOrWhiteSpace($Key)) { return '' }
    if (-not $Map.ContainsKey($Key)) { throw "Unresolved key: $Key" }
    return $Map[$Key]
}
function Convert-Row($Row,$Links) {
    $h = [ordered]@{}
    foreach ($prop in $Row.PSObject.Properties) {
        if ($Links.ContainsKey($prop.Name)) {
            $link = $Links[$prop.Name]; $h[$link[0]] = Resolve $link[1] $prop.Value
        } else { $h[$prop.Name] = $prop.Value }
    }
    [pscustomobject]$h
}
# Windows PowerShell 5.1 Export-Csv UTF8 adds a BOM. Write UTF-8 without BOM
# and explicitly match the Bulk API line-ending setting.
function Write-BulkCsv($Records,[string]$Path) {
    $csv = @($Records | ConvertTo-Csv -NoTypeInformation)
    $content = ($csv -join "`r`n") + "`r`n"
    [System.IO.File]::WriteAllText($Path, $content, (New-Object System.Text.UTF8Encoding($false)))
}
function Import-New([string]$Object,[string]$File,$Records,[string]$Key,$Existing) {
    $all = @($Records | Where-Object { $_ -ne $null })
    $pending = @($all | Where-Object { -not $Existing.ContainsKey([string]$_.$Key) })
    Write-Host "$Object : $($pending.Count) new, $($all.Count-$pending.Count) existing"
    if ($pending.Count -eq 0) { return }
    $path = Join-Path $work $File
    Write-BulkCsv $pending $path
    $result = Invoke-Sf @('data','import','bulk','--sobject',$Object,'--file',$path,'--line-ending','CRLF','--wait','10')
    $result | ConvertTo-Json -Depth 12 | Write-Host
    # Check the actual records after each stage; do not rely on exit code alone.
}
function Confirm-Keys($Records,[string]$Key,$Map) {
    foreach ($r in $Records) { if (-not $Map.ContainsKey([string]$r.$Key)) { throw "Missing imported record: $($r.$Key)" } }
}
function Stage([string]$Object,[string]$File,[string]$Key,$Links) {
    $records = @(Rows $File | ForEach-Object { Convert-Row $_ $Links })
    $existing = Map $Object $Key
    Import-New $Object $File $records $Key $existing
    $after = Map $Object $Key
    Confirm-Keys $records $Key $after
    return $after
}
if (-not $Execute) {
    Write-Host "Preview only. Target: $Org"
    Get-ChildItem $root -Filter '*.csv' | ForEach-Object { Write-Host "$($_.Name): $(@(Import-Csv $_.FullName).Count) rows" }
    Write-Host 'Run with -Execute to import. Existing matching keys are skipped. This package adds analytics records only; the pilot stays intact.'
    return
}
New-Item -ItemType Directory -Force -Path $work | Out-Null
# Preflight: verify target users and important picklists before any records are written.
function UserId([string]$Username) {
    $safe = $Username.Replace("'", "\'")
    $match = @(Query "SELECT Id,Name,IsActive FROM User WHERE Username = '$safe'")
    if ($match.Count -ne 1 -or -not $match[0].IsActive) {
        throw "Expected one active user for $Username. Supply -RepUsername / -ManagerUsername if needed."
    }
    return $match[0].Id
}
function Check-Picklist([string]$Object,[string]$Field,[string[]]$Values) {
    $desc = Invoke-Sf @('sobject','describe','--sobject',$Object)
    $fieldInfo = @($desc.fields | Where-Object { $_.name -eq $Field })
    if ($fieldInfo.Count -ne 1) { throw "Missing field: $Object.$Field" }
    $active = @($fieldInfo[0].picklistValues | Where-Object { $_.active } | ForEach-Object { $_.value })
    foreach ($value in $Values) {
        if ($active -notcontains $value) { throw "Inactive or missing picklist value: $Object.$Field = $value" }
    }
}
$owners = @{REP=(UserId $RepUsername);MGR=(UserId $ManagerUsername)}
if ($owners.REP -eq $owners.MGR) { throw 'Expected different Sales Rep and Sales Manager users.' }
Check-Picklist 'Case' 'Status' @('New','Closed')
Check-Picklist 'Case' 'Type' @('Stock Shortage','Delivery Delay')
Check-Picklist 'Task' 'Status' @('Not Started','Completed')
Check-Picklist 'Order' 'Status' @('Draft')
Check-Picklist 'Order' 'Fulfillment_Status__c' @('Fulfilled','Partially Fulfilled')
$stdCheck = @(Query 'SELECT Id,IsActive FROM Pricebook2 WHERE IsStandard = true')
if ($stdCheck.Count -ne 1 -or -not $stdCheck[0].IsActive) { throw 'Activate the Standard Price Book first.' }
# Check the existing distributors before inserting the 8 new retailers.
$existingAccounts = Map 'Account' 'External_Account_ID__c'
foreach ($dist in @('DIST-001','DIST-002','DIST-003')) {
    if (-not $existingAccounts.ContainsKey($dist)) { throw "Pilot distributor missing: $dist" }
}
$a = Stage 'Account' '01_accounts.csv' 'External_Account_ID__c' @{OwnerKey=@('OwnerId',$owners)}
$outlets = @(Rows '02_retail_outlets.csv' | ForEach-Object {
    $r = Convert-Row $_ @{RetailerKey=@('Retailer__c',$a);DistributorKey=@('Distributor__c',$a);OwnerKey=@('OwnerId',$owners)}
    $r | Add-Member NoteProperty Assigned_Sales_Rep__c $r.OwnerId -PassThru
})
Import-New 'Retail_Outlet__c' '02_retail_outlets.csv' $outlets 'External_Outlet_ID__c' (Map 'Retail_Outlet__c' 'External_Outlet_ID__c')
$o = Map 'Retail_Outlet__c' 'External_Outlet_ID__c'; Confirm-Keys $outlets 'External_Outlet_ID__c' $o
$c = Stage 'Contact' '03_contacts.csv' 'External_Contact_ID__c' @{AccountKey=@('AccountId',$a);OutletKey=@('Retail_Outlet__c',$o);OwnerKey=@('OwnerId',$owners)}
$p = Stage 'Product2' '04_products.csv' 'External_Product_ID__c' @{}
# Price books: use existing Standard Price Book and create only the two pilot books.
$std = @(Query 'SELECT Id,IsActive FROM Pricebook2 WHERE IsStandard = true')
if ($std.Count -ne 1) { throw 'Expected exactly one Standard Price Book.' }
if (-not $std[0].IsActive) { throw 'Activate Standard Price Book in Salesforce, then rerun.' }
$books = @{}
foreach ($r in (Query "SELECT Id,Name,IsActive FROM Pricebook2 WHERE Name IN ('TradeLink Wholesale','TradeLink Retail')")) {
    if ($books.ContainsKey($r.Name)) { throw "Duplicate price book: $($r.Name)" }
    if (-not $r.IsActive) { throw "Activate price book: $($r.Name)" }
    $books[$r.Name] = $r.Id
}
$bookRows = @(Rows '05_pricebooks.csv')
Import-New 'Pricebook2' '05_pricebooks.csv' $bookRows 'Name' $books
$books = @{STANDARD=$std[0].Id}
foreach ($r in (Query "SELECT Id,Name,IsActive FROM Pricebook2 WHERE Name IN ('TradeLink Wholesale','TradeLink Retail')")) {
    if ($books.ContainsKey($r.Name) -or -not $r.IsActive) { throw "Invalid price book: $($r.Name)" }
    $books[$r.Name]=$r.Id
}
Confirm-Keys $bookRows 'Name' $books
function EntryMap {
    $m=@{}
    $bookIds = ($books.Values | ForEach-Object { "'$_'" }) -join ','
    $productIds = ((Rows '04_products.csv' | ForEach-Object { "'$(Resolve $p $_.External_Product_ID__c)'" }) -join ',')
    foreach ($r in (Query "SELECT Id,Pricebook2Id,Product2Id,IsActive FROM PricebookEntry WHERE Pricebook2Id IN ($bookIds) AND Product2Id IN ($productIds)")) {
        $key = "$($r.Pricebook2Id)|$($r.Product2Id)"
        if ($m.ContainsKey($key) -or -not $r.IsActive) { throw "Duplicate or inactive price entry: $key" }
        $m[$key]=$r.Id
    }
    return $m
}
# Standard prices must exist before custom prices.
foreach ($phase in @('standard','custom')) {
    $entries = EntryMap
    $pending = @()
    foreach ($r in (Rows '06_pricebook_entries.csv')) {
        if (($phase -eq 'standard') -ne ($r.BookKey -eq 'STANDARD')) { continue }
        $bid=Resolve $books $r.BookKey; $productId=Resolve $p $r.ProductKey
        if (-not $entries.ContainsKey("$bid|$productId")) {
            $pending += [pscustomobject]@{Pricebook2Id=$bid;Product2Id=$productId;UnitPrice=$r.UnitPrice;IsActive='true';UseStandardPrice='false'}
        }
    }
    if ($pending.Count) {
        $path=Join-Path $work "06_entries_$phase.csv"
        Write-BulkCsv $pending $path
        Invoke-Sf @('data','import','bulk','--sobject','PricebookEntry','--file',$path,'--line-ending','CRLF','--wait','10') | ConvertTo-Json -Depth 12 | Write-Host
    }
    $entries=EntryMap
    foreach ($r in (Rows '06_pricebook_entries.csv')) {
        if (($phase -eq 'standard') -ne ($r.BookKey -eq 'STANDARD')) { continue }
        $key="$(Resolve $books $r.BookKey)|$(Resolve $p $r.ProductKey)"
        if (-not $entries.ContainsKey($key)) { throw "Missing price entry $key" }
    }
}
$orders = Stage 'Order' '07_orders.csv' 'External_Order_ID__c' @{AccountKey=@('AccountId',$a);OutletKey=@('Retail_Outlet__c',$o);BookKey=@('Pricebook2Id',$books);OwnerKey=@('OwnerId',$owners)}
$lines = @(Rows '08_order_items.csv' | ForEach-Object {
    $r=$_; $key="$(Resolve $books $r.BookKey)|$(Resolve $p $r.ProductKey)"
    [pscustomobject]@{External_Order_Item_ID__c=$r.External_Order_Item_ID__c;OrderId=(Resolve $orders $r.OrderKey);PricebookEntryId=(Resolve $entries $key);Quantity=$r.Quantity;UnitPrice=$r.UnitPrice;Delivered_Quantity__c=$r.Delivered_Quantity__c}
})
Import-New 'OrderItem' '08_order_items.csv' $lines 'External_Order_Item_ID__c' (Map 'OrderItem' 'External_Order_Item_ID__c')
Confirm-Keys $lines 'External_Order_Item_ID__c' (Map 'OrderItem' 'External_Order_Item_ID__c')
$cases = Stage 'Case' '09_cases.csv' 'External_Case_ID__c' @{AccountKey=@('AccountId',$a);ContactKey=@('ContactId',$c);OutletKey=@('Retail_Outlet__c',$o);OrderKey=@('Related_Order__c',$orders);DistributorKey=@('Distributor__c',$a);OwnerKey=@('OwnerId',$owners)}
$tasks = @(Rows '10_tasks.csv' | ForEach-Object {
    Convert-Row $_ @{OutletKey=@('WhatId',$o);ContactKey=@('WhoId',$c);OwnerKey=@('OwnerId',$owners)}
})
function TaskMap {
    $m=@{}; foreach ($r in (Query "SELECT Id,Subject FROM Task WHERE Subject LIKE 'TradeLink Analytics - Outlet Visit %'")) {
        if ($m.ContainsKey($r.Subject)) { throw "Duplicate analytics task: $($r.Subject)" }; $m[$r.Subject]=$r.Id
    }; return $m
}
Import-New 'Task' '10_tasks.csv' $tasks 'Subject' (TaskMap)
Confirm-Keys $tasks 'Subject' (TaskMap)
$performance = Stage 'Outlet_Performance__c' '11_outlet_performance.csv' 'External_Performance_ID__c' @{OutletKey=@('Retail_Outlet__c',$o);OwnerKey=@('OwnerId',$owners)}
Write-Host 'Analytics import complete. All CSV keys accounted for; existing matching records were skipped.' -ForegroundColor Green
