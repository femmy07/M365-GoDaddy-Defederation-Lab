$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$tmp=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
[void][IO.Directory]::CreateDirectory($tmp)
function Assert-Result($ok,$name) { if (!$ok) {throw "FAILED $name"}; "PASS $name" }
function Invoke-Review {
 & "$root/Assess.ps1" -Before "$root/sample/before.json" -Checks "$tmp/input.csv" -After "$tmp/new.json" -OutputRoot $tmp
}
function Expect-Error([scriptblock]$action,$pattern) {
 try { & $action | Out-Null } catch { if ($_.Exception.Message -like $pattern) {return $true}; throw }
 return $false
}
try {
 $demo=& "$root/Assess.ps1" -OutputRoot $tmp
 Assert-Result ($demo.Open -eq 1 -and $demo.Decision -eq 'HOLD') 'unresolved MX'
 $old="$root/sample/before.json"
 $file="$tmp/new.json"
 $csv="$tmp/input.csv"
 Copy-Item "$root/sample/checks.csv" $csv
 Copy-Item "$root/sample/after.json" $file
 Assert-Result ((Invoke-Review).Decision -eq 'READY FOR HUMAN REVIEW') 'post-move sample'
 Copy-Item $old $file -Force
 Assert-Result ((Invoke-Review).Open -eq 1) 'remaining federation'
 $snap=Get-Content $old -Raw | ConvertFrom-Json
 $snap.domains=@($snap.domains[1])
 $snap | ConvertTo-Json -Depth 5 | Set-Content $file
 Assert-Result ((Invoke-Review).Open -eq 1) 'missing domain'
 $snap.domains[0].isVerified=$false
 $snap | ConvertTo-Json -Depth 5 | Set-Content $file
 Assert-Result ((Invoke-Review).Open -eq 2) 'unverified domain'
 $snap.domains+=$snap.domains[0]
 $snap | ConvertTo-Json -Depth 5 | Set-Content $file
 Assert-Result (Expect-Error {Invoke-Review} '*duplicate domain*') 'duplicate domain'
 $snap=Get-Content $old -Raw | ConvertFrom-Json
 $snap.tenantId=[guid]::NewGuid().ToString()
 $snap | ConvertTo-Json -Depth 5 | Set-Content $file
 Assert-Result (Expect-Error {Invoke-Review} '*Tenant mismatch*') 'wrong tenant'
 Copy-Item "$root/sample/after.json" $file -Force
 $checks=Import-Csv $csv
 $checks[-1].Status='NA'
 $checks[-1].Evidence='=test<script>'
 $checks | Export-Csv $csv -NoTypeInformation
 $r=Invoke-Review
 Assert-Result ($r.Open -eq 1) 'mandatory sign-off'
 Assert-Result ((Get-Content $r.Report -Raw).Contains('&lt;script&gt;') -and (Import-Csv (Join-Path (Split-Path $r.Report) 'Review.csv'))[-1].Evidence.StartsWith("'=")) 'output encoding'
 ($checks+$checks[-2]) | Export-Csv $csv -NoTypeInformation
 Assert-Result ((Invoke-Review).Open -eq 2) 'duplicate evidence'
 $checks[0..10] | Export-Csv $csv -NoTypeInformation
 Assert-Result ((Invoke-Review).Open -eq 6) 'missing checks'
 function Import-Module {}
 $script:connected=$false
 $tenant=[guid]::NewGuid()
 function Get-MgContext {if ($script:connected) { @{TenantId=$tenant.ToString()} }}
 function Connect-MgGraph { param($Scopes) if ($Scopes -ne 'Domain.Read.All') {throw 'Wrong scope'}; $script:connected=$true }
 function Disconnect-MgGraph { $script:connected=$false }
 function Invoke-MgGraphRequest {
  param($Method,$Uri)
  if ($Method -ne 'GET') {throw 'Unexpected write'}
  if ($Uri -like '*page=2') {return @{value=@($snap.domains[1])}}
  @{value=@($snap.domains[0]);'@odata.nextLink'='https://graph.microsoft.com/v1.0/domains?page=2'}
 }
 $dest="$tmp/snapshot.json"
 & "$root/Export-Domains.ps1" -TenantId $tenant -Destination $dest
 Assert-Result (((Get-Content $dest -Raw|ConvertFrom-Json).domains.Count -eq 2) -and !$script:connected) 'read-only paging and logout'
 Assert-Result (Expect-Error { & "$root/Export-Domains.ps1" -TenantId $tenant -Destination $dest } '*overwrite*') 'protect previous snapshot'
} finally {Remove-Item -LiteralPath $tmp -Recurse -Force}
