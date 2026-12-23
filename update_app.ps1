# Copies the Flutter source from app_src\lib into app\lib (overwrites those files).
#   powershell -ExecutionPolicy Bypass -File .\update_app.ps1
Set-Location $PSScriptRoot
Copy-Item "app_src\lib\*" "app\lib\" -Recurse -Force
Write-Host "app\lib updated. Now run: powershell -ExecutionPolicy Bypass -File .\run_app.ps1"
