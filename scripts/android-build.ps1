# Androidアプリ（デバッグ版）を作る。-Install を付けると、USBでつないだ実機に入れる。
#
# 使い方（リポジトリの直下で、PowerShell）：
#   .\scripts\android-build.ps1            # frontend/ をコピーして、ビルドする
#   .\scripts\android-build.ps1 -Install   # ビルドして、実機に入れる
#
# なぜスクリプトにするか：システムの Java（27）ではなく、Android Studio 同梱の Java（JBR）を、
# このビルドのときだけ指定するため。cap は Node.js 24 以上が必要。
param(
  [switch]$Install
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot

# Android Studio と一緒に更新されるので、版は指定しない
$jbr = Join-Path $env:ProgramFiles "Android\Android Studio\jbr"
if (-not (Test-Path "$jbr\bin\javac.exe")) {
  throw "Android Studio 同梱の Java が見つかりません: $jbr"
}
$env:JAVA_HOME = $jbr
if (-not $env:ANDROID_HOME) {
  $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
}

Push-Location $root
try {
  # frontend/ の中身を、アプリの中（android/app/src/main/assets/public）にコピーする
  npx cap sync android
  if ($LASTEXITCODE -ne 0) { throw "cap sync に失敗しました。" }

  Push-Location android
  try {
    .\gradlew.bat assembleDebug --console=plain -q
    if ($LASTEXITCODE -ne 0) { throw "ビルドに失敗しました。" }
  } finally {
    Pop-Location
  }

  $apk = "android\app\build\outputs\apk\debug\app-debug.apk"
  Write-Output "できたファイル: $apk"

  if ($Install) {
    # -r は、入っているアプリを、データを残したまま入れ替える指定
    adb install -r $apk
    if ($LASTEXITCODE -ne 0) { throw "実機へのインストールに失敗しました。USBデバッグの接続を確認してください。" }
  }
} finally {
  Pop-Location
}
