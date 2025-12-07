Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$AppName = "TS2MP4"
$AppVersion = "1.1.1"
function Get-AppRoot() {
  try {
    if ($PSCommandPath -and $PSCommandPath.Trim().Length -gt 0) { return Split-Path -Parent $PSCommandPath }
    if ($PSScriptRoot -and $PSScriptRoot.Trim().Length -gt 0) { return $PSScriptRoot }
    $exeDir = [System.IO.Path]::GetDirectoryName([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName)
    if ($exeDir -and $exeDir.Trim().Length -gt 0) { return $exeDir }
    return (Get-Location).Path
  } catch { return (Get-Location).Path }
}
$ProjectRoot = Get-AppRoot
$IconPng = [System.IO.Path]::Combine($ProjectRoot, "ts2mp4.png")
$IconIco = [System.IO.Path]::Combine($ProjectRoot, "ts2mp4.ico")
function Convert-PngToIco($pngPath, $icoPath) {
  if (-not (Test-Path $pngPath)) { return }
  try {
    $pngBytes = [System.IO.File]::ReadAllBytes($pngPath)
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([UInt16]0)       # reserved
    $bw.Write([UInt16]1)       # icon type
    $bw.Write([UInt16]1)       # count
    try { $bmp = [System.Drawing.Image]::FromStream((New-Object System.IO.MemoryStream($pngBytes))) } catch { $bmp = $null }
    $iw = if ($bmp) { [int]$bmp.Width } else { 0 }
    $ih = if ($bmp) { [int]$bmp.Height } else { 0 }
    $wByte = if ($iw -ge 256) { [byte]0 } else { [byte][Math]::Min(255, $iw) }
    $hByte = if ($ih -ge 256) { [byte]0 } else { [byte][Math]::Min(255, $ih) }
    $bw.Write([byte]$wByte)    # 0 means 256
    $bw.Write([byte]$hByte)    # 0 means 256
    $bw.Write([byte]0)         # color count
    $bw.Write([byte]0)         # reserved
    $bw.Write([UInt16]0)       # planes
    $bw.Write([UInt16]0)       # bitcount
    $bw.Write([UInt32]$pngBytes.Length)             # size
    $bw.Write([UInt32]22)                             # offset after header+entry
    $bw.Write($pngBytes)
    $bw.Flush()
    [System.IO.File]::WriteAllBytes($icoPath, $ms.ToArray())
    $bw.Close(); $ms.Close()
  } catch {}
}
if ((Test-Path $IconPng) -and -not (Test-Path $IconIco)) { Convert-PngToIco $IconPng $IconIco }
$ffmpegAvailable = $null -ne (Get-Command ffmpeg -ErrorAction SilentlyContinue)
$form = New-Object System.Windows.Forms.Form
$form.Text = "$AppName v$AppVersion"
function Set-AppIcon($frm) {
  try {
    if (Test-Path $IconIco) { $frm.Icon = New-Object System.Drawing.Icon($IconIco); return }
    $exePath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
    $ico = [System.Drawing.Icon]::ExtractAssociatedIcon($exePath)
    if ($ico) { $frm.Icon = $ico }
  } catch {}
}
Set-AppIcon $form
$form.Size = New-Object System.Drawing.Size(860,520)
$form.MinimumSize = New-Object System.Drawing.Size(620,420)
$form.StartPosition = "CenterScreen"
$lblInput = New-Object System.Windows.Forms.Label
$lblInput.Text = "Input Root"
$lblInput.Location = New-Object System.Drawing.Point(20,20)
$lblInput.Size = New-Object System.Drawing.Size(100,20)
$lblInput.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left)
$txtInput = New-Object System.Windows.Forms.TextBox
$txtInput.Location = New-Object System.Drawing.Point(130,18)
$txtInput.Size = New-Object System.Drawing.Size(360,22)
$txtInput.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right)
$btnInput = New-Object System.Windows.Forms.Button
$btnInput.Text = "Browse"
$btnInput.Location = New-Object System.Drawing.Point(500,16)
$btnInput.Size = New-Object System.Drawing.Size(80,26)
$btnInput.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right)
$lblOutput = New-Object System.Windows.Forms.Label
$lblOutput.Text = "Output Dir"
$lblOutput.Location = New-Object System.Drawing.Point(20,60)
$lblOutput.Size = New-Object System.Drawing.Size(100,20)
$lblOutput.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left)
$txtOutput = New-Object System.Windows.Forms.TextBox
$txtOutput.Location = New-Object System.Drawing.Point(130,58)
$txtOutput.Size = New-Object System.Drawing.Size(360,22)
$txtOutput.Text = [System.IO.Path]::Combine($env:USERPROFILE, "Desktop", "mv")
$txtOutput.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right)
$btnOutput = New-Object System.Windows.Forms.Button
$btnOutput.Text = "Browse"
$btnOutput.Location = New-Object System.Drawing.Point(500,56)
$btnOutput.Size = New-Object System.Drawing.Size(80,26)
$btnOutput.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right)
$chkFfmpeg = New-Object System.Windows.Forms.CheckBox
if ($ffmpegAvailable) { $chkFfmpeg.Text = "Use ffmpeg (detected)"; $chkFfmpeg.Checked = $true } else { $chkFfmpeg.Text = "Use ffmpeg (not detected)"; $chkFfmpeg.Enabled = $false }
$chkFfmpeg.Location = New-Object System.Drawing.Point(20,96)
$chkFfmpeg.Size = New-Object System.Drawing.Size(200,24)
$chkFfmpeg.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left)
$btnStart = New-Object System.Windows.Forms.Button
$btnStart.Text = "Start"
$btnStart.Location = New-Object System.Drawing.Point(500,96)
$btnStart.Size = New-Object System.Drawing.Size(80,28)
$btnStart.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right)
$logBox = New-Object System.Windows.Forms.TextBox
$logBox.Location = New-Object System.Drawing.Point(20,140)
$logBox.Size = New-Object System.Drawing.Size(560,280)
$logBox.Multiline = $true
$logBox.ScrollBars = "Vertical"
$logBox.Anchor = ([System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right -bor [System.Windows.Forms.AnchorStyles]::Bottom)
$progress = New-Object System.Windows.Forms.ProgressBar
$progress.Location = New-Object System.Drawing.Point(20,350)
$progress.Size = New-Object System.Drawing.Size(560,20)
$progress.Anchor = ([System.Windows.Forms.AnchorStyles]::Left -bor [System.Windows.Forms.AnchorStyles]::Right -bor [System.Windows.Forms.AnchorStyles]::Bottom)
$fbd = New-Object System.Windows.Forms.FolderBrowserDialog
$btnInput.Add_Click({ if ($fbd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $txtInput.Text = $fbd.SelectedPath } })
$btnOutput.Add_Click({ if ($fbd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { $txtOutput.Text = $fbd.SelectedPath } })
$btnStart.Add_Click({
  $root = $txtInput.Text
  $outRoot = $txtOutput.Text
  if (-not [System.IO.Directory]::Exists($root)) { [System.Windows.Forms.MessageBox]::Show("Please select a valid input directory") | Out-Null; return }
  if (-not [System.IO.Directory]::Exists($outRoot)) { [System.IO.Directory]::CreateDirectory($outRoot) | Out-Null }
  $useFfmpeg = $chkFfmpeg.Checked -and $ffmpegAvailable
  $dirs = Get-ChildItem -Path $root -Directory -Recurse
  $targets = @()
  $tsRoot = Get-ChildItem -Path $root -Filter "*.ts" -File -ErrorAction SilentlyContinue
  if ($tsRoot.Count -gt 0) { $numsR = @(); foreach ($fr in $tsRoot) { if ($fr.BaseName -match '^\d+$') { $numsR += [int]$fr.BaseName } }; if ($numsR.Count -gt 0 -and ($numsR -contains 0)) { $targets += $root } }
  foreach ($d in $dirs) {
    $tsFiles = Get-ChildItem -Path $d.FullName -Filter "*.ts" -File -ErrorAction SilentlyContinue
    if ($tsFiles.Count -gt 0) {
      $nums = @()
      foreach ($f in $tsFiles) { if ($f.BaseName -match '^\d+$') { $nums += [int]$f.BaseName } }
      if ($nums.Count -gt 0 -and ($nums -contains 0)) { $targets += $d.FullName }
    }
  }
  if ($targets.Count -eq 0) { $logBox.AppendText("No convertible directories found`r`n"); return }
  $progress.Minimum = 0
  $progress.Maximum = $targets.Count
  $progress.Value = 0
  $targets = $targets | Sort-Object
  $dirIndexMap = @{}
  $nextIndex = 1
  foreach ($dir in $targets) {
    $logBox.AppendText("Processing: $dir`r`n")
    $ts = Get-ChildItem -Path $dir -Filter "*.ts" -File -ErrorAction SilentlyContinue
    $nums = @()
    foreach ($f in $ts) { if ($f.BaseName -match '^\d+$') { $nums += [int]$f.BaseName } }
    if ($nums.Count -eq 0) { $progress.Value += 1; continue }
    $max = ($nums | Measure-Object -Maximum).Maximum
    $norm = [System.IO.Path]::GetFullPath($dir).TrimEnd('\\')
    if ($dirIndexMap.ContainsKey($norm)) {
      $outName = ("{0:D3}.mp4" -f $dirIndexMap[$norm])
    } else {
      $outName = ("{0:D3}.mp4" -f $nextIndex)
      $dirIndexMap[$norm] = $nextIndex
      $nextIndex += 1
    }
    $outFile = Join-Path $outRoot $outName
    if ($useFfmpeg) {
      $listFile = Join-Path $dir "list.txt"
      $lines = @()
      for ($i=0; $i -le $max; $i++) { $p = Join-Path $dir ("$i.ts"); if (Test-Path $p) { $q = $p.Replace("'","''"); $lines += "file '$q'" } }
      [System.IO.File]::WriteAllLines($listFile, $lines)
      $psi = New-Object System.Diagnostics.ProcessStartInfo
      $psi.FileName = "ffmpeg"
      $psi.Arguments = "-y -f concat -safe 0 -i `"$listFile`" -c copy `"$outFile`""
      $psi.UseShellExecute = $false
      $psi.RedirectStandardOutput = $true
      $psi.RedirectStandardError = $true
      $p1 = [System.Diagnostics.Process]::Start($psi)
      $p1.WaitForExit()
      $err = $p1.StandardError.ReadToEnd()
      if ($err) { $logBox.AppendText($err + "`r`n") }
      if (Test-Path $listFile) { Remove-Item $listFile -Force }
    } else {
      $outStream = [System.IO.File]::Create($outFile)
      for ($i=0; $i -le $max; $i++) {
        $fp = Join-Path $dir ("$i.ts")
        if (Test-Path $fp) {
          $inStream = [System.IO.File]::OpenRead($fp)
          $inStream.CopyTo($outStream)
          $inStream.Close()
          if ($i % 50 -eq 0) { $logBox.AppendText("  $i.ts`r`n") }
        }
      }
      $outStream.Close()
    }
    $logBox.AppendText("Output: $outFile`r`n")
    $progress.Value += 1
    $form.Refresh()
  }
  $logBox.AppendText("Done`r`n")
})
$form.Controls.AddRange(@($lblInput,$txtInput,$btnInput,$lblOutput,$txtOutput,$btnOutput,$chkFfmpeg,$btnStart,$logBox,$progress))
$form.Topmost = $true
[void]$form.ShowDialog()
