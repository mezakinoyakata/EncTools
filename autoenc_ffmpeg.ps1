#Requires -Version 3.0

# 呼び出し側で $SERVER_PATH が設定されていればそれを使う
if ([string]::IsNullOrEmpty($SERVER_PATH)) { $SERVER_PATH = "\\8100t\D" }

$SOURCE_FOLDER     = "$SERVER_PATH\24fps\"
$MOVE_FOLDER       = "$SERVER_PATH\after\"
$OUTPUT_FOLDER     = "\\8100t\D\autoenc\"
$FFMPEG_PATH       = "C:\ap\ffmpeg-2026-11-26-git-17de9f8597-full_build\bin\ffmpeg.exe"
$VIDEO_FILTER      = "fieldmatch=order=tff:combmatch=full,yadif=deint=interlaced,decimate"
$VIDEO_CODEC_ARGS  = @("-c:v","libsvtav1","-preset","6","-crf","30","-pix_fmt","yuv420p10le")
$OUTPUT_EXT        = ".mp4"
$WATCH_INTERVAL    = 30

$MACHINE_NAME      = $env:COMPUTERNAME
$PROCESSING_FOLDER = "$SERVER_PATH\processing\$MACHINE_NAME\"
$LOG_FILE          = "C:\ap\aviutl\encode_log_$MACHINE_NAME.txt"
$FFMPEG_LOG        = "C:\ap\aviutl\ffmpeg_last_$MACHINE_NAME.txt"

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

function Invoke-FFmpeg([string]$inPath, [string]$outPath) {
    # 画面には進捗とエラーだけ、詳細ログは FFREPORT で $FFMPEG_LOG へ
    $ffArgs = @("-hide_banner","-nostdin","-loglevel","error","-stats","-y",
              "-i","`"$inPath`"",
              "-map","0:v:0","-map","0:a",
              "-vf",$VIDEO_FILTER) + $VIDEO_CODEC_ARGS + @(
              "-c:a","copy",
              "-movflags","+faststart",
              "`"$outPath`"")
    $env:FFREPORT = "file=" + (($FFMPEG_LOG -replace '\\','/') -replace ':','\:') + ":level=32"
    try {
        $p = Start-Process -FilePath $FFMPEG_PATH -ArgumentList $ffArgs -NoNewWindow -Wait -PassThru
        if ($null -eq $p) { return -1 }
        return $p.ExitCode
    } catch {
        Write-Log "ERROR: ffmpeg failed to start: $($_.Exception.Message)"
        return -1
    } finally {
        Remove-Item Env:FFREPORT -ErrorAction SilentlyContinue
    }
}

function Ensure-Folder([string]$path) {
    if (-not (Test-Path $path)) {
        New-Item -ItemType Directory -Path $path -Force | Out-Null
        Write-Log "Created: $path"
    }
}

function Invoke-Recovery {
    foreach ($f in @(Get-ChildItem -Path $PROCESSING_FOLDER -File -ErrorAction SilentlyContinue)) {
        $ext = $f.Extension.ToLower()
        if ($ext -eq ".mp4") {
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
Write-Log "SERVER_PATH: $SERVER_PATH"
Write-Log "FFMPEG_PATH: $FFMPEG_PATH"
Write-Log "VIDEO      : $VIDEO_FILTER / $($VIDEO_CODEC_ARGS -join ' ')"

Invoke-Recovery

while ($true) {

    $files = @(Get-ChildItem -Path $SOURCE_FOLDER -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Extension.ToLower() -eq ".mp4" })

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

        if (-not (Test-Path $FFMPEG_PATH)) {
            Write-Log "ERROR: ffmpeg not found: $FFMPEG_PATH"
            try {
                Move-Item -Path $localInput -Destination $srcPath -Force -ErrorAction Stop
            } catch {
                Write-Log "ERROR: failed to return file to SOURCE: $($_.Exception.Message)"
            }
            exit 1
        }

        Write-Log "Encoding: $($file.Name)"
        $ret = Invoke-FFmpeg $localInput $output
        Write-Log "ffmpeg returned: $ret"

        if ($ret -eq 0 -and (Test-Path $output)) {
            Write-Log "Done: $($file.BaseName)$OUTPUT_EXT"

            if (Move-FileSafe $localInput (Join-Path $MOVE_FOLDER $file.Name)) {
                Write-Log "Moved: $($file.Name)"
            } else {
                Write-Log "ERROR: move to MOVE_FOLDER failed, source kept in PROCESSING"
            }
        } else {
            if ($ret -eq 0) { Write-Log "ERROR: output file not found after encode: $output" }
            else { Write-Log "ERROR: ffmpeg log: $((Get-Content $FFMPEG_LOG -Tail 3 -ErrorAction SilentlyContinue) -join ' | ')" }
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
