$sourceRoot = "\\c33381\ParityShare\bak"
$destinationRoot = "D:\Sorted"

# 除去タグパターン
$removePatterns = @(
    "＜アニメギルド＞",
    "＜アニメ＞",
    "【アニメ】",
    "【再】",
    "〈再〉",
    "再放送",
    "セレクション",
    "傑作選"
)

# SJISでも扱えるファイル名取得（dir 経由）
$files = Get-ChildItem -Path $sourceRoot -Recurse -Filter *.mp4 -File

foreach ($file in $files) {
    $origFullPath = $file.FullName
    $baseName = $file.BaseName
    $title = $baseName

    foreach ($pattern in $removePatterns) {
        $title = $title -replace [regex]::Escape($pattern), ""
    }

    if ($title.Trim() -eq "") {
        $title = $baseName
    }

    $title = $title.Trim()
    $destDir = Join-Path $destinationRoot $title
    if (-not (Test-Path $destDir)) {
        New-Item -Path $destDir -ItemType Directory | Out-Null
    }

    $destPath = Join-Path $destDir $file.Name

    try {
        Move-Item -LiteralPath $origFullPath -Destination $destPath -ErrorAction Stop
    } catch {
        Write-Host "エラー: $($_.Exception.Message)"
    }
}
