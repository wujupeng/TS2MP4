param(
  [string]$Version = "1.0.0"
)
$ProjectRoot = Split-Path -Parent $PSCommandPath
$Src = Join-Path $ProjectRoot "TS2MP4.GUI.ps1"
$Png = Join-Path $ProjectRoot "ts2mp4.png"
$Ico = Join-Path $ProjectRoot "ts2mp4.ico"
$Dist = Join-Path $ProjectRoot "dist"
if (-not (Test-Path $Dist)) { New-Item -ItemType Directory -Force -Path $Dist | Out-Null }
function Convert-PngToIco($pngPath, $icoPath) {
  if (-not (Test-Path $pngPath)) { return }
  try {
    $pngBytes = [System.IO.File]::ReadAllBytes($pngPath)
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]1)
    try { $bmp = [System.Drawing.Image]::FromStream((New-Object System.IO.MemoryStream($pngBytes))) } catch { $bmp = $null }
    $w = if ($bmp) { [byte][Math]::Min(255, [int]$bmp.Width) } else { [byte]0 }
    $h = if ($bmp) { [byte][Math]::Min(255, [int]$bmp.Height) } else { [byte]0 }
    $bw.Write([byte]$w); $bw.Write([byte]$h); $bw.Write([byte]0); $bw.Write([byte]0)
    $bw.Write([UInt16]0); $bw.Write([UInt16]0)
    $bw.Write([UInt32]$pngBytes.Length); $bw.Write([UInt32]22)
    $bw.Write($pngBytes); $bw.Flush()
    [System.IO.File]::WriteAllBytes($icoPath, $ms.ToArray())
    $bw.Close(); $ms.Close()
  } catch {}
}
if ((Test-Path $Png) -and -not (Test-Path $Ico)) { Convert-PngToIco $Png $Ico }
$exeName = "TS2MP4-v$Version.exe"
$outExe = Join-Path $Dist $exeName
$cmd = $null
if (Get-Command Invoke-PS2EXE -ErrorAction SilentlyContinue) {
  $cmd = { Invoke-PS2EXE -inputFile $Src -outputFile $outExe -iconFile $Ico -title "TS2MP4" -version $Version -noConsole }
} elseif (Get-Command Invoke-ps2exe -ErrorAction SilentlyContinue) {
  $cmd = { Invoke-ps2exe -inputFile $Src -outputFile $outExe -iconFile $Ico -title "TS2MP4" -version $Version -noConsole }
} else {
  try { Install-Module -Name ps2exe -Scope CurrentUser -Force -Repository PSGallery -AllowClobber } catch {}
  if (Get-Command Invoke-PS2EXE -ErrorAction SilentlyContinue) {
    $cmd = { Invoke-PS2EXE -inputFile $Src -outputFile $outExe -iconFile $Ico -title "TS2MP4" -version $Version -noConsole }
  } elseif (Get-Command Invoke-ps2exe -ErrorAction SilentlyContinue) {
    $cmd = { Invoke-ps2exe -inputFile $Src -outputFile $outExe -iconFile $Ico -title "TS2MP4" -version $Version -noConsole }
  }
}
if ($cmd -ne $null) { & $cmd } else { Write-Error "ps2exe not installed. Please install and retry." }
if (Test-Path $outExe) { Write-Host "Build completed: $outExe" } else { Write-Error "Build failed" }
