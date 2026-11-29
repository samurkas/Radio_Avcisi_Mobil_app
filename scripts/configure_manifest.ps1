$ErrorActionPreference = 'Stop'
$path = Join-Path $PSScriptRoot '../android/app/src/main/AndroidManifest.xml'
[xml]$doc = Get-Content -LiteralPath $path -Raw -Encoding UTF8
$ns = 'http://schemas.android.com/apk/res/android'
$app = $doc.manifest.application
foreach ($permission in 'android.permission.INTERNET','android.permission.ACCESS_NETWORK_STATE') {
    $existing = $doc.SelectNodes('/manifest/uses-permission') | Where-Object { $_.GetAttribute('name', $ns) -eq $permission }
    if (-not $existing) {
        $node = $doc.CreateElement('uses-permission')
        $node.SetAttribute('name', $ns, $permission) | Out-Null
        $doc.DocumentElement.InsertBefore($node, $app) | Out-Null
    }
}
$app.SetAttribute('label', $ns, "Radyo Avc$([char]0x131)s$([char]0x131)") | Out-Null
$doc.Save($path)
