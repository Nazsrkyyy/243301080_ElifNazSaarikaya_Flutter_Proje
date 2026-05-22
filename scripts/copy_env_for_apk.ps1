# APK'ya Supabase anahtarlarını göm: kök .env → assets/env/.env
$root = Split-Path -Parent $PSScriptRoot
$src = Join-Path $root ".env"
$dst = Join-Path $root "assets\env\.env"
if (-not (Test-Path $src)) {
  Write-Error "Kök .env bulunamadı: $src"
  exit 1
}
Copy-Item $src $dst -Force
Write-Host "OK: $dst güncellendi. Sonra: flutter build apk"
