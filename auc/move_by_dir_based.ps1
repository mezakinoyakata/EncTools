# PowerShell スクリプト
$sourceFolder = "\\c33381\ParityShare\bak"
$files = Get-ChildItem -Path $sourceFolder -Recurse -Filter *.mp4

foreach ($file in $files) {
    $originalPath = $file.FullName
    $filename = $file.BaseName
    $ext = $file.Extension

    # 揺らぎ補正処理
    $normalized = $filename

    # ＜アニメギルド＞や【アニメ】などのタグを削除
    $normalized = $normalized -replace '[＜【（\\[\\(]*(アニメ|アニメギルド|新番組|セレクション|再)[＞】）\\]\\)]*', ''
    $normalized = $normalized -replace '【再】|再放送|セレクション|再', ''
    $normalized = $normalized -replace '\s+', ' '  # 空白類を1個に
    $normalized = $normalized.Trim()

    # ファイル名からタイトル部分を抽出（副題や放送局・日付など除外可能なら追加）
    # 今回はフォルダ名にそのまま使う
    $targetFolder = "D:\Sorted\$normalized"

    # フォルダが存在しなければ作成
    if (!(Test-Path $targetFolder)) {
        New-Item -ItemType Directory -Path $targetFolder | Out-Null
    }

    # ファイル移動（元のファイル名を維持）
    try {
        Move-Item -LiteralPath $originalPath -Destination "$targetFolder\$($file.Name)" -ErrorAction Stop
    } catch {
        Write-Host "エラー発生: $_"
    }
}
