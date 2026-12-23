# Run from the society-app folder (phone plugged in, USB debugging on, Flask running):
#   powershell -ExecutionPolicy Bypass -File .\run_app.ps1
Set-Location $PSScriptRoot
$adb = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
& $adb reverse tcp:5000 tcp:5000
Set-Location (Join-Path $PSScriptRoot "app")
flutter run
