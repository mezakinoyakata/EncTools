#Requires -Version 3.0
$SOURCE_SERVER     = "\\c33381\D"
$SOURCE_FOLDER     = "$SOURCE_SERVER\24fps\"
$MOVE_FOLDER       = "$SOURCE_SERVER\after\"
$OUTPUT_FOLDER     = "\\8100t\D\autoenc\"
$AVIUTL_PATH       = "C:\ap\aviutl\aviutl.exe"
$AUC_FOLDER        = "C:\ap\aviutl\auc\"
$OUTPUT_PLUGIN     = 6
$OUTPUT_EXT        = ".mp4"
$WATCH_INTERVAL    = 30

$MACHINE_NAME      = $env:COMPUTERNAME
$PROCESSING_FOLDER = "$SOURCE_SERVER\processing\$MACHINE_NAME\"
$LOG_FILE          = "C:\ap\aviutl\encode_log_$MACHINE_NAME.txt"

function Write-Log([string]$msg) {
    $line = "{0}  [{1}]  {2}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $MACHINE_NAME, $msg
    Write-Host $line
    Add-Content -Path $LOG_FILE -Value $line -Encoding UTF8
}

function Move-FileSafe([string]$src, [string]$dst) {
    try {
        Copy-Item -Path $src -Destination $dst -Force -ErrorAction Stop
        $srcSize = (Get-Item $src -ErrorAction Stop).Length
        $dstSize = (Get-Item $dst -ErrorAction Stop).Length
        if ($srcSize -ne $dstSize) {
            Write-Log "ERROR: size mismatch src=$srcSize dst=$dstSize [$dst]"
            Remove-Item $dst -Force -ErrorAction SilentlyContinue
            return $false
        }
        Remove-Item $src -Force -ErrorAction Stop
        return $true
    } catch {
        Write-Log "ERROR: Move-FileSafe: $($_.Exception.Message)"
        return $false
    }
}

function Invoke-Auc([string]$cmd, [string]$arg = "") {
    $exe = Join-Path $AUC_FOLDER "auc_$cmd.exe"
    if (-not (Test-Path $exe)) {
        Write-Log "ERROR: not found: $exe"
        return -1
    }
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $exe
        $psi.Arguments = $arg
        $psi.UseShellExecute = $false
        $p = [System.Diagnostics.Process]::Start($psi)
        if ($null -eq $p) { return -1 }
        $p.WaitForExit()
        return $p.ExitCode
    } catch {
        Write-Log "ERROR: auc_$cmd.exe failed: $($_.Exception.Message)"
        return -1
    }
}

function Ensure-Folder([string]$path) {
    if (-not (Test-Path $path)) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        Write-Log "Created: $path"
    }
}

function Wait-ForEncode([string]$hwnd, [string]$outPath) {
    $ret = Invoke-Auc "wait" "$hwnd"
    if ($ret -ne 0) {
        Write-Log "ERROR: auc_wait returned $ret"
        return $false
    }
    if (Test-Path $outPath) {
        return $true
    } else {
        Write-Log "ERROR: output file not found after wait: $outPath"
        return $false
    }
}

function Invoke-Recovery {
    foreach ($f in @(Get-ChildItem -Path $PROCESSING_FOLDER -File -ErrorAction SilentlyContinue)) {
        $ext = $f.Extension.ToLower()
        if ($ext -eq ".ts" -or $ext -eq ".m2t" -or $ext -eq ".m2ts") {
            try {
                Move-Item -Path $f.FullName -Destination (Join-Path $SOURCE_FOLDER $f.Name) -Force -ErrorAction Stop
                Write-Log "Recovery: $($f.Name) -> SOURCE"
            } catch {
                Write-Log "ERROR: recovery move failed [$($f.Name)]: $($_.Exception.Message)"
            }
        }
    }
}

# ============================================================
Ensure-Folder $SOURCE_FOLDER
Ensure-Folder $MOVE_FOLDER
Ensure-Folder $OUTPUT_FOLDER
Ensure-Folder $PROCESSING_FOLDER

Write-Log "===== Start ====="
Write-Log "AUC_FOLDER : $AUC_FOLDER"
Write-Log "auc exe    : $((Get-ChildItem $AUC_FOLDER -Filter 'auc_*.exe' -ErrorAction SilentlyContinue).Name -join ', ')"

Invoke-Recovery

while ($true) {

    $files = @(Get-ChildItem -Path $SOURCE_FOLDER -File -ErrorAction SilentlyContinue |
        Where-Object { ".ts",".m2t",".m2ts" -contains $_.Extension.ToLower() })

    foreach ($file in $files) {

        $srcPath    = $file.FullName
        $output     = Join-Path $OUTPUT_FOLDER ($file.BaseName + $OUTPUT_EXT)
        $localInput = Join-Path $PROCESSING_FOLDER $file.Name

        $grabbed = $false
        try {
            Move-Item -Path $srcPath -Destination $localInput -ErrorAction Stop
            $grabbed = $true
        } catch { }
        if (-not $grabbed) { continue }

        Write-Log "Grabbed: $($file.Name)"

        $hwnd = Invoke-Auc "findwnd"
        if ($hwnd -le 0) {
            $hwnd = Invoke-Auc "exec" "`"$AVIUTL_PATH`""
            if ($hwnd -le 0) {
                Write-Log "ERROR: cannot launch AviUtl"
                try {
                    Move-Item -Path $localInput -Destination $srcPath -Force -ErrorAction Stop
                } catch {
                    Write-Log "ERROR: failed to return file to SOURCE: $($_.Exception.Message)"
                }
                exit 1
            }
            Start-Sleep -Seconds 8
        }

        Invoke-Auc "open" "$hwnd `"$localInput`"" | Out-Null
        Invoke-Auc "wait" "$hwnd" | Out-Null
        Start-Sleep -Seconds 3

        Write-Log "Encoding: $($file.Name)"
        $plugRet = Invoke-Auc "plugout" "$hwnd $OUTPUT_PLUGIN `"$output`""
        Write-Log "plugout returned: $plugRet"

        if (Wait-ForEncode $hwnd $output) {
            Invoke-Auc "close" "$hwnd" | Out-Null
            Write-Log "Done: $($file.BaseName)$OUTPUT_EXT"

            if (Move-FileSafe $localInput (Join-Path $MOVE_FOLDER $file.Name)) {
                Write-Log "Moved: $($file.Name)"
            } else {
                Write-Log "ERROR: move to MOVE_FOLDER failed, source kept in PROCESSING"
            }
        } else {
            if (Test-Path $output) {
                try {
                    Remove-Item $output -Force -ErrorAction Stop
                } catch {
                    Write-Log "ERROR: failed to remove partial output: $($_.Exception.Message)"
                }
            }
            try {
                Move-Item -Path $localInput -Destination $srcPath -Force -ErrorAction Stop
                Write-Log "FAILED: $($file.Name) returned to SOURCE"
            } catch {
                Write-Log "ERROR: failed to return $($file.Name) to SOURCE: $($_.Exception.Message)"
            }
        }

        Start-Sleep -Seconds 2
    }

    Start-Sleep -Seconds $WATCH_INTERVAL
}
