$sourceRoot = "\\c33381\ParityShare\bak"
$destinationRoot = "\\c33381\ParityShare\sorted"

$removePatterns = @(
    '＜アニメ＞',
    '【アニメ】',
    '【再】',
    '再放送',
    'セレクション',
    '選'
)

$files = Get-ChildItem -Path $sourceRoot -Recurse -Filter *.mp4 -File

foreach ($file in $files) {
    $originalPath = $file.FullName
    $baseName = $file.BaseName
    $title = $baseName

    foreach ($pattern in $removePatterns) {
        $title = $title -replace [regex]::Escape($pattern), ""
    }

    if ($title.Trim() -eq "") {
        $title = $baseName
    }

    # 保存先ファイルパス（サブディレクトリを作らず、sorted直下にファイルを保存）
    $destPath = Join-Path $destinationRoot ($title.Trim() + ".mp4")

    try {
        Move-Item -LiteralPath $originalPath -Destination $destPath -ErrorAction Stop
        Write-Host "移動: $originalPath -> $destPath"
    } catch {
        Write-Host "エラー: $($originalPath)`n -> $($_.Exception.Message)"
    }
}
