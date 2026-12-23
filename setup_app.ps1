# Run once from the society-app folder:
#   powershell -ExecutionPolicy Bypass -File .\setup_app.ps1
Set-Location $PSScriptRoot

if (-not (Test-Path "app\pubspec.yaml")) {
    Write-Host "Creating Flutter project (first time, takes a minute)..."
    flutter create --project-name society_manager app
}

New-Item -ItemType Directory -Force -Path "app\lib" | Out-Null
Copy-Item "app_src\lib\*" "app\lib\" -Recurse -Force
Remove-Item "app\test\widget_test.dart" -ErrorAction SilentlyContinue

Push-Location app
flutter pub add http shared_preferences
Pop-Location

# allow plain http to the local Flask server (development only)
$manifest = Join-Path $PSScriptRoot "app\android\app\src\main\AndroidManifest.xml"
$text = [System.IO.File]::ReadAllText($manifest)
if ($text -notmatch "usesCleartextTraffic") {
    $text = $text -replace "<application", "<application android:usesCleartextTraffic=`"true`""
    [System.IO.File]::WriteAllText($manifest, $text)
    Write-Host "Android manifest updated."
}

Write-Host ""
Write-Host "Setup done. Now start Flask (see README), then run:  powershell -ExecutionPolicy Bypass -File .\run_app.ps1"
