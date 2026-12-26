# Run once from the society-app-full folder:
#   powershell -ExecutionPolicy Bypass -File .\add_logo.ps1
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not (Test-Path "app\assets\images\logo.png")) {
    Write-Host "logo.png was not found in app\assets\images - extract the zip into the project folder first."
    exit 1
}

# 1. install the icon tool
Push-Location app
flutter pub add dev:flutter_launcher_icons
Pop-Location

# 2. tell Flutter about the logo image and the icon settings
$p = Join-Path $PSScriptRoot "app\pubspec.yaml"
$text = [System.IO.File]::ReadAllText($p)

if ($text -notmatch "assets/images/logo.png") {
    $lines = [System.IO.File]::ReadAllLines($p)
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($l in $lines) {
        $out.Add($l)
        if ($l -match '^\s*uses-material-design:\s*true') {
            $out.Add('')
            $out.Add('  assets:')
            $out.Add('    - assets/images/logo.png')
        }
    }
    [System.IO.File]::WriteAllLines($p, $out)
    Write-Host "pubspec.yaml: logo added to assets"
}

$text = [System.IO.File]::ReadAllText($p)
if ($text -notmatch "(?m)^flutter_launcher_icons:") {
    $cfg = @"

flutter_launcher_icons:
  android: true
  ios: false
  image_path: "assets/images/logo.png"
"@
    [System.IO.File]::AppendAllText($p, $cfg)
    Write-Host "pubspec.yaml: icon settings added"
}

# 3. make the phone's app icon from the logo
Push-Location app
flutter pub get
dart run flutter_launcher_icons
Pop-Location

# 4. app name under the icon
$manifest = Join-Path $PSScriptRoot "app\android\app\src\main\AndroidManifest.xml"
$m = [System.IO.File]::ReadAllText($manifest)
$m2 = $m -replace 'android:label="society_manager"', 'android:label="Society Manager"'
if ($m2 -ne $m) {
    [System.IO.File]::WriteAllText($manifest, $m2)
    Write-Host "App name set to Society Manager"
}

Write-Host ""
Write-Host "Done. Now run:  powershell -ExecutionPolicy Bypass -File .\run_app.ps1"
Write-Host "If the old icon still shows, uninstall the app from the phone first."
