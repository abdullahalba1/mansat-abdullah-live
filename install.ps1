$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

Write-Host ""
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "       Installing Mansat Abdullah" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""

$srcDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$appDir   = Join-Path $env:LOCALAPPDATA "MansatAbdullah"
$desktop  = [Environment]::GetFolderPath("Desktop")
$startMenu = [Environment]::GetFolderPath("Programs")
$startup   = [Environment]::GetFolderPath("Startup")

# Arabic display name (built from code points to avoid encoding issues in the script itself)
$arName = -join ([char]0x645,[char]0x646,[char]0x635,[char]0x629,' ',[char]0x639,[char]0x628,[char]0x62F,[char]0x627,[char]0x644,[char]0x644,[char]0x647)
$tempLnk = "MansatAbdullah_tmp.lnk"
$finalLnk = "$arName.lnk"

Write-Host "[1/5] Copying files to: $appDir" -ForegroundColor Yellow
if (-not (Test-Path $appDir)) { New-Item -ItemType Directory -Path $appDir | Out-Null }
Get-ChildItem -Path $srcDir -File | Where-Object { $_.Name -notmatch '^(install\.(bat|ps1))$' } | ForEach-Object {
  Copy-Item $_.FullName -Destination $appDir -Force
}

Write-Host "[2/5] Finding browser..." -ForegroundColor Yellow
$browser = $null
$candidates = @(
  "${env:ProgramFiles}\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "${env:ProgramFiles}\Microsoft\Edge\Application\msedge.exe"
)
foreach ($c in $candidates) { if (Test-Path $c) { $browser = $c; break } }
if (-not $browser) {
  Write-Host "ERROR: Chrome or Edge not found." -ForegroundColor Red
  exit 1
}
Write-Host "       Using: $browser" -ForegroundColor Green

$indexPath = Join-Path $appDir "index.html"
$appUrl    = "file:///" + $indexPath.Replace('\','/')
$userData  = Join-Path $appDir "browser-data"
if (-not (Test-Path $userData)) { New-Item -ItemType Directory -Path $userData | Out-Null }
$shortcutArgs = "--app=`"$appUrl`" --user-data-dir=`"$userData`" --window-size=1400,900"

function Make-Shortcut($folder) {
  $wsh = New-Object -ComObject WScript.Shell
  $tmpPath = Join-Path $folder $tempLnk
  $finalPath = Join-Path $folder $finalLnk
  if (Test-Path $tmpPath) { Remove-Item $tmpPath -Force }
  if (Test-Path $finalPath) { Remove-Item $finalPath -Force }
  $s = $wsh.CreateShortcut($tmpPath)
  $s.TargetPath = $browser
  $s.Arguments = $shortcutArgs
  $s.WorkingDirectory = $appDir
  $iconFile = Join-Path $appDir "app-icon.ico"
  if (Test-Path $iconFile) { $s.IconLocation = "$iconFile,0" } else { $s.IconLocation = "$browser,0" }
  $s.Save()
  # Rename to Arabic using .NET (handles Unicode properly)
  [System.IO.File]::Move($tmpPath, $finalPath)
  return $finalPath
}

Write-Host "[3/5] Creating Desktop shortcut..." -ForegroundColor Yellow
try {
  $d = Make-Shortcut $desktop
  Write-Host "       $d" -ForegroundColor Green
} catch {
  Write-Host "       Failed: $_" -ForegroundColor Red
}

Write-Host "[4/5] Creating Start Menu shortcut..." -ForegroundColor Yellow
try {
  $m = Make-Shortcut $startMenu
  Write-Host "       $m" -ForegroundColor Green
} catch {
  Write-Host "       Failed: $_" -ForegroundColor Red
}

Write-Host "[5/5] Adding to Windows Startup (auto-launch on boot)..." -ForegroundColor Yellow
try {
  $u = Make-Shortcut $startup
  Write-Host "       $u" -ForegroundColor Green
  Write-Host "       The app will open automatically when Windows starts." -ForegroundColor Green
} catch {
  Write-Host "       Failed: $_" -ForegroundColor Red
}

Write-Host ""
Write-Host "================================================" -ForegroundColor Green
Write-Host "   Done! The app will auto-start with Windows." -ForegroundColor Green
Write-Host "================================================" -ForegroundColor Green
Write-Host ""
