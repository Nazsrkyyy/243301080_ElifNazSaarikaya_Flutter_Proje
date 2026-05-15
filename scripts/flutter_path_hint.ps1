# Flutter SDK bu makinede: %LOCALAPPDATA%\flutter
# Kalıcı PATH için (Yönetici PowerShell isteyebilir):
#   [Environment]::SetEnvironmentVariable("Path", $env:Path + ";$env:LOCALAPPDATA\flutter\bin", "User")
# Sonra terminali kapatıp açın; doğrulama: flutter --version

Write-Host "Flutter: $env:LOCALAPPDATA\flutter\bin"
& "$env:LOCALAPPDATA\flutter\bin\flutter.bat" --version
