function Invoke-Encode {
    $jlse_dir = "C:\ap\join_logo_scp\"
    $list = Get-Clipboard -Format FileDropList
    if (-not $list) { return }

    foreach ($f in $list) {
        $out = Join-Path $PWD.ProviderPath "$($f.BaseName).mp4"
        
        # 1. フルパスで直接jlse_batを叩く（cdはしない）
        & "${jlse_dir}jlse_bat.bat" "$($f.FullName)"

        # 2. 生成されたavsを読み込み、元の仕様通りのlibx265・16:9でエンコード
        $avs_path = "${jlse_dir}result\$($f.BaseName)\in_cutcm_logo.avs"
        if (Test-Path $avs_path) {
            
            # IF文（数判定）は不要。$args が呼び出し元の引数をそのまま展開する
            & "${jlse_dir}ffmpeg.exe" -i $avs_path $args -c:v libx265 -c:a aac -aspect 16:9 -threads 8 "$out"
            
            # 3. 後始末
            Remove-Item -Recurse -Force "${jlse_dir}result\$($f.BaseName)"
            if (Test-Path "$($f.FullName).lwi") { Remove-Item -Force "$($f.FullName).lwi" }
        }

        # 4. 成功時のみ、元の階層の ..\after へTSを移動
        if ($LASTEXITCODE -eq 0) {
            $dest = Join-Path $f.DirectoryName "..\after"
            if (!(Test-Path $dest)) { New-Item -Type Directory -Path $dest -Force }
            Move-Item "$($f.FullName)" $dest
        }
    }
}

# 呼び出し元：FFmpegに渡したいオプションをそのまま書く
function Go60 { Invoke-Encode -vf bwdif=1 }
function Go24 { Invoke-Encode -vf pullup -r 24000/1001 }

cd c:\ap\aviutl
