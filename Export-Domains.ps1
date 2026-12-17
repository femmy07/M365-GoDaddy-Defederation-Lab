#requires -Version 7.2
[CmdletBinding()]
param(
 [Parameter(Mandatory)][guid]$TenantId,
 [Parameter(Mandatory)][string]$Destination
)
$ErrorActionPreference='Stop'
if ($TenantId -eq [guid]::Empty) {throw 'Supply a tenant ID'}
if ($Destination -notlike '*.json') {throw 'Use a new .json path'}
if (Test-Path -LiteralPath $Destination) {throw 'Refusing to overwrite a snapshot'}
Import-Module Microsoft.Graph.Authentication -ErrorAction Stop
if (Get-MgContext) { throw 'Start a clean PowerShell session without an existing Graph connection.' }
try {
 Connect-MgGraph -TenantId $TenantId.ToString() -Scopes 'Domain.Read.All' -ContextScope Process -NoWelcome -ErrorAction Stop
 if ((Get-MgContext).TenantId -ne $TenantId.ToString()) {throw 'Unexpected tenant context'}
 $uri='https://graph.microsoft.com/v1.0/domains?$select=id,isVerified,authenticationType'
 $seen=[Collections.Generic.HashSet[string]]::new()
 $items=@(while ($uri) {
  if ($uri -cnotmatch '^https://graph\.microsoft\.com/v1\.0/domains\?' -or !$seen.Add($uri)) {throw 'Invalid paging link'}
  $page=Invoke-MgGraphRequest -Method GET -Uri $uri -OutputType PSObject -ErrorAction Stop
  if ($null -eq $page.value) {throw 'Missing Graph response data'}
  foreach ($d in $page.value) {
   if (!$d.id -or $d.isVerified -isnot [bool] -or !$d.authenticationType) {throw 'Incomplete domain record'}
   [pscustomobject]@{id=$d.id;isVerified=$d.isVerified;authenticationType=$d.authenticationType}
  }
  $uri=$page.'@odata.nextLink'
 })
 if (!$items.Count) {throw 'No domains returned'}
 [ordered]@{tenantId=$TenantId.ToString();capturedUtc=[datetime]::UtcNow.ToString('o');domains=$items} |
  ConvertTo-Json -Depth 5 | Out-File -LiteralPath $Destination -NoClobber -Encoding utf8
} finally {if (Get-MgContext) {Disconnect-MgGraph | Out-Null}}
