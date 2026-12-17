#requires -Version 7.2
[CmdletBinding()]
param(
 [string]$Before, [string]$After, [string]$Checks,
 [string]$OutputRoot="$PSScriptRoot/reports"
)
$ErrorActionPreference='Stop'
$demo=!$PSBoundParameters.ContainsKey('Before') -and !$PSBoundParameters.ContainsKey('Checks') -and !$PSBoundParameters.ContainsKey('After')
if ($demo) {
 $Before="$PSScriptRoot/sample/before.json"
 $Checks="$PSScriptRoot/sample/checks.csv"
} elseif (!$Before -or !$Checks) {throw 'Supply both -Before and -Checks. Add -After only for post-move verification.'}
$phase=if ($After) {'After'} else {'Before'}
$label=if ($demo) {'DEMO'} else {'Supplied evidence'}
function Read-Snapshot($path) {
 $s=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
 if (![guid]::TryParseExact([string]$s.tenantId,'D',[ref]([guid]::Empty)) -or $s.tenantId -eq [guid]::Empty.ToString()) {throw 'Invalid tenant GUID'}
 if ($s.domains -isnot [array] -or !$s.domains.Count) {throw 'A non-empty domains array is required'}
 $map=@{}
 foreach ($d in $s.domains) {
  if ($d.id -isnot [string] -or $d.id -notmatch '^[a-z0-9][a-z0-9.-]*[.][a-z0-9-]+$' -or $map.ContainsKey($d.id)) {throw 'Missing, invalid or duplicate domain'}
  if ($d.isVerified -isnot [bool] -or $d.authenticationType -isnot [string] -or $d.authenticationType -notin 'Managed','Federated') {throw 'Invalid verification or authentication field'}
  $map[$d.id]=$d
 }
 [pscustomobject]@{Tenant=$s.tenantId;Domains=$map}
}
$old=Read-Snapshot $Before
if ($old.Tenant -eq '11111111-1111-4111-8111-111111111111') { $label='DEMO' }
$current=$old
if ($After) {
 $current=Read-Snapshot $After
 if ($old.Tenant -ne $current.Tenant) {throw 'Tenant mismatch. Stop and confirm the original tenant ID.'}
}
$required=switch ($phase) {
 'Before' { 'AccountValidated','IndependentContact','PlansActiveBeyondFiveBusinessDays','AllDomainsReviewed','AdminSignInAndMFA','ProofpointMX','ArchiveDisposition','LicenceMapping','RecoveryAndCommunications' }
 'After' { 'ProviderCompletion','AdminAccessAndCredentialRotation','UserSignInAndMFA','ReplacementLicences','MailFlowAndDelegation','CollaborationAndFiles','ArchiveAndRetention','CustomerAcceptance' }
}
$inputs=@(Import-Csv -LiteralPath $Checks)
$rows=@(
 foreach ($name in (@($old.Domains.Keys)+@($current.Domains.Keys) | Sort-Object -Unique)) {
  $a=$old.Domains[$name]; $b=$current.Domains[$name]
  $result=if (!$a) {'Review added domain'} elseif (!$b) {'Missing domain'} elseif (!$b.isVerified) {'Unverified'} elseif ($After -and $b.authenticationType -ne 'Managed') {'Review federation'} else {'Pass'}
  [pscustomobject]@{Item=$name;Baseline=$a.authenticationType;Observed=$b.authenticationType;Owner='Identity lead';Result=$result;Evidence='Domain snapshot'}
 }
 foreach ($r in $required) {
  $hits=@($inputs | Where-Object { $_.Phase -eq $phase -and $_.Check -eq $r })
  $h=$hits | Select-Object -First 1
  $result=if ($hits.Count -ne 1) {'Missing or duplicate'} elseif ([string]::IsNullOrWhiteSpace($h.Owner) -or [string]::IsNullOrWhiteSpace($h.Evidence)) {'Evidence required'} elseif ($h.Status -eq 'Pass') {'Pass'} elseif ($h.Status -eq 'NA' -and $r -in 'ProofpointMX','ArchiveDisposition') {'NA'} else {'Pending or failed'}
  [pscustomobject]@{Item=$r;Baseline='';Observed=$h.Status;Owner=$h.Owner;Result=$result;Evidence=$h.Evidence}
 }
)
$open=@($rows | Where-Object Result -notin 'Pass','NA').Count
$decision=if ($open) {'HOLD'} else {'READY FOR HUMAN REVIEW'}
$dir=Join-Path $OutputRoot ([guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$cols='Item','Baseline','Observed','Owner','Result','Evidence'
$rows | ForEach-Object {
 $out=[ordered]@{}
 foreach ($c in $cols) {
  $v=[string]$_.$c
  if ($v -match '^[\s\p{C}]*[=+@-]') {$v="'$v"}
  $out[$c]=$v
 }
 [pscustomobject]$out
} | Export-Csv -LiteralPath "$dir/Review.csv" -NoTypeInformation -Encoding utf8BOM
$colour=if ($open) {'#993b16'} else {'#126659'}
& {
@"
<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Microsoft 365 transition review</title>
<style>body{margin:4%;font:16px/1.5 system-ui;color:#17354b;background:#f4f8fa}header{padding:24px;background:#13334c;color:white;border-left:8px solid #3ccab5}h1{margin:6px 0}h2{color:$colour}div{overflow:auto}table{width:100%;background:white;border-collapse:collapse}th,td{text-align:left;padding:12px;border-bottom:1px solid #dbe6ed}th{background:#195765;color:white}tr.issue{background:#fff0df}td{overflow-wrap:anywhere}@media print{body{margin:0;font-size:10px}td,th{padding:4px}div{overflow:visible}}</style>
<header>$label &middot; $phase move<h1>Microsoft 365 transition review</h1>Tenant $($old.Tenant) &middot; $([datetime]::UtcNow.ToString('u'))</header>
<h2>$decision &middot; $open unresolved</h2>
<p>Evidence review only. A domain setting does not prove partner removal, successful sign-in or service continuity.</p>
<div><table><thead><tr><th>Check or domain</th><th>Before</th><th>Observed</th><th>Owner</th><th>Result</th><th>Reference</th></tr></thead><tbody>
"@
 foreach ($row in $rows) {
  if ($row.Result -in 'Pass','NA') {'<tr>'} else {'<tr class="issue">'}
  foreach ($c in $cols) { "<td>$([Net.WebUtility]::HtmlEncode([string]$row.$c))</td>" }
  '</tr>'
 }
 '</tbody></table></div><p>Before and after reviews are separate. Retain both reports with the approved change record.</p></html>'
} | Set-Content -LiteralPath "$dir/Review.html" -Encoding utf8
[pscustomobject]@{Decision=$decision;Open=$open;Report=(Resolve-Path -LiteralPath "$dir/Review.html").Path}
