$sourceDir = "C:\Users\Hunter\Desktop\CapCut\playlist(5).m3u8\index"
$destDir = "C:\Users\Hunter\Desktop\mv"
$outputFile = Join-Path $destDir "001.mp4"

# Ensure destination directory exists
if (-not (Test-Path $destDir)) {
    Write-Host "Creating directory $destDir"
    New-Item -ItemType Directory -Force -Path $destDir | Out-Null
}

# Create output file stream
try {
    $outputStream = [System.IO.File]::Create($outputFile)
    Write-Host "Created output file: $outputFile"

    $count = 0
    # Loop from 0 to 322
    for ($i = 0; $i -le 322; $i++) {
        $fileName = "$i.ts"
        $filePath = Join-Path $sourceDir $fileName
        
        if (Test-Path $filePath) {
            try {
                $inputStream = [System.IO.File]::OpenRead($filePath)
                $inputStream.CopyTo($outputStream)
                $inputStream.Close()
                $count++
                if ($i % 50 -eq 0) {
                    Write-Host "Processed $i.ts..."
                }
            } catch {
                Write-Error "Error reading $fileName : $_"
            }
        } else {
            Write-Warning "File not found: $fileName"
        }
    }
    Write-Host "Done. Merged $count files."
} catch {
    Write-Error "Error creating output file: $_"
} finally {
    if ($outputStream) {
        $outputStream.Close()
        $outputStream.Dispose()
    }
}
