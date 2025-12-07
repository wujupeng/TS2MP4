param([string]$Version = "1.1.0")
Add-Type -AssemblyName System.Drawing
$ProjectRoot = Split-Path -Parent $PSCommandPath
$Dist = Join-Path $ProjectRoot "dist"
$Png = Join-Path $ProjectRoot "ts2mp4.png"
if (-not (Test-Path $Dist)) { New-Item -ItemType Directory -Force -Path $Dist | Out-Null }
$Exe = Join-Path $Dist "TS2MP4-v$Version.exe"
$Ico = Join-Path $ProjectRoot "ts2mp4.ico"
$IcoSetup = Join-Path $ProjectRoot "ts2mp4-setup.ico"
$Iss = Join-Path $Dist "TS2MP4-Setup-v$Version.iss"
$SetupOut = Join-Path $Dist "TS2MP4-Setup-v$Version.exe"
if (-not (Test-Path $Exe)) { Write-Error "Executable not found: $Exe. Run Build.ps1 first."; exit 1 }
# helper: try find iscc.exe in common locations
function Get-IsccPath {
  $candidates = @()
  if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles "Inno Setup 6\\ISCC.exe") }
  if ($env:ProgramFilesx86) { $candidates += (Join-Path $env:ProgramFilesx86 "Inno Setup 6\\ISCC.exe") }
  if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA "Programs\\Inno Setup 6\\ISCC.exe") }
  foreach ($p in $candidates) { if (Test-Path $p) { return $p } }
  try {
    $pf = @("$env:ProgramFiles","$env:ProgramFiles(x86)","$env:LOCALAPPDATA") | Where-Object { $_ }
    foreach ($root in $pf) {
      $hit = Get-ChildItem -Path $root -Recurse -ErrorAction SilentlyContinue -Filter ISCC.exe | Select-Object -First 1
      if ($hit) { return $hit.FullName }
    }
  } catch {}
  return $null
}

# ensure smaller installer icon (64x64)
function New-SetupIco($pngPath, $icoPath, [int]$size = 64) {
  if (-not (Test-Path $pngPath)) { return }
  try {
    $imgOrig = [System.Drawing.Image]::FromFile($pngPath)
    $bmp = New-Object System.Drawing.Bitmap($size, $size)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.DrawImage($imgOrig, 0,0, $size, $size)
    $msPng = New-Object System.IO.MemoryStream
    $bmp.Save($msPng, [System.Drawing.Imaging.ImageFormat]::Png)
    $pngBytes = $msPng.ToArray()
    $g.Dispose(); $bmp.Dispose(); $imgOrig.Dispose(); $msPng.Dispose()
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]1)
    $wByte = if ($size -ge 256) { [byte]0 } else { [byte]$size }
    $hByte = $wByte
    $bw.Write([byte]$wByte); $bw.Write([byte]$hByte); $bw.Write([byte]0); $bw.Write([byte]0)
    $bw.Write([UInt16]0); $bw.Write([UInt16]0)
    $bw.Write([UInt32]$pngBytes.Length); $bw.Write([UInt32]22)
    $bw.Write($pngBytes); $bw.Flush()
    [System.IO.File]::WriteAllBytes($icoPath, $ms.ToArray())
    $bw.Close(); $ms.Close()
  } catch {}
}
if (-not (Test-Path $IcoSetup) -and (Test-Path $Png)) { New-SetupIco $Png $IcoSetup 64 }

$issContent = @"
#define MyAppName "TS2MP4"
#define MyAppVersion "$Version"
[Setup]
AppId={{4D8B4E0B-6B6A-4CF4-A6C8-TS2MP4-$Version}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
DefaultDirName={pf}\{#MyAppName}
DefaultGroupName={#MyAppName}
OutputDir=$Dist
OutputBaseFilename=TS2MP4-Setup-v$Version
Compression=lzma
SolidCompression=yes
SetupIconFile=$IcoSetup
DisableWelcomePage=no
DisableDirPage=no
DisableProgramGroupPage=no
UninstallDisplayIcon=$IcoSetup

[Files]
Source: "$Exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\TS2MP4"; Filename: "{app}\TS2MP4-v$Version.exe"; WorkingDir: "{app}"; IconFilename: "$IcoSetup"
Name: "{group}\Uninstall TS2MP4"; Filename: "{uninstallexe}"
Name: "{userdesktop}\TS2MP4"; Filename: "{app}\TS2MP4-v$Version.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create desktop shortcut"; Flags: unchecked
"@
[System.IO.File]::WriteAllText($Iss, $issContent, (New-Object System.Text.UTF8Encoding($true)))
function Find-IsccCmd { Get-Command iscc -ErrorAction SilentlyContinue }
$isccCmd = Find-IsccCmd
if (-not $isccCmd) {
  Write-Host "Inno Setup 'iscc' not found. Attempting to install via winget..."
  try { winget install -e --id JRSoftware.InnoSetup --silent } catch {}
  Start-Sleep -Seconds 3
  $isccCmd = Find-IsccCmd
}
if ($isccCmd) {
  & $isccCmd.Source $Iss
  if (Test-Path $SetupOut) { Write-Host "Installer built: $SetupOut" } else { Write-Error "Installer build failed" }
} else {
  $isccPath = Get-IsccPath
  if ($isccPath) {
    & $isccPath $Iss
    if (Test-Path $SetupOut) { Write-Host "Installer built: $SetupOut" } else { Write-Error "Installer build failed" }
  } else {
    Write-Error "iscc not available. Install Inno Setup manually, then run: iscc $Iss"
  }
}
