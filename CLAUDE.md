# EncTools（autoenc スクリプト群）

GitHub: https://github.com/mezakinoyakata/EncTools
実行するのは各マシンの `C:\ap\aviutl\` にあるコピー。このリポジトリはその写しなので二重管理になる。変更したら両方に反映する（`C:\ap\aviutl` に反映するのはユーザーの指示があったときだけ）。

## スクリプト

| ファイル | 中身 |
|---|---|
| autoenc.ps1 | AviUtl 版。`$SERVER_PATH\interace\`、出力プラグイン 5 |
| autoenc1.ps1 | AviUtl 版。サーバーを `\\c33381\D` に固定、`24fps\`、プラグイン 6 |
| autoenc2.ps1 | AviUtl 版。`$SERVER_PATH\24fps\`、プラグイン 6。auc（`auc\`）で AviUtl を操作 |
| autoenc_ffmpeg.ps1 | ffmpeg 版（SVT-AV1）。AviUtl を ffmpeg に置き換えただけで、ほかは autoenc2 と同じ。対象は .mp4 のみ |
| autoenc_all.ps1 | 上をまとめて 1 本にしたもの。`$ENCODER` = svt / nvenc / aviutl。ブランチ `refactor-common`、**未テスト** |
| profile/ | PowerShell の `$PROFILE`（Invoke-Encode、Go60、Go24） |

既存のスクリプトはいじらない。作り直すときは新しいファイルにする。

## 処理の流れ（全スクリプト共通）

`$SERVER_PATH\24fps\` を監視 → `$SERVER_PATH\processing\<PC名>\` へ移動 → エンコードして `\\8100t\D\autoenc\` に出力 → 成功したらソースを `$SERVER_PATH\after\` へ、失敗したら `24fps\` へ戻す。起動時に processing に残ったファイルを `24fps\` へ戻す。
`$SERVER_PATH` は呼び出す前に設定する。設定済みなら上書きしない（ffmpeg 版では未設定のとき `\\8100t\D`）。
ログ: `C:\ap\aviutl\encode_log_<PC名>.txt`、ffmpeg の詳細ログ: `C:\ap\aviutl\ffmpeg_last_<PC名>.txt`

## 決まったこと（2026-11-28）

- 入力は x264 でインターレースを残した中間 mp4。逆テレシネで 24fps にして圧縮率を上げる。目標は元の半分くらい、元より大きいのは論外、画質は落とさない、音ずれは絶対に起こさない
- 逆テレシネ: `fieldmatch=order=tff:combmatch=full,yadif=deint=interlaced,decimate`、音声は `-c:a copy`
- 映像: `libsvtav1 -preset 6 -crf 30 -pix_fmt yuv420p10le`（全編で元の 57%、VMAF 約 96.2）
  - **crf 30 に根拠はない**（2026-11-29 判明）。最初の 1 本で「アニメでよく使われる目安」と思い込みで選び、サイズが半分に近かったので残っただけ。NVENC・x265 の比較もこの値に画質を揃えただけなので、「SVT-AV1 が有利」「x265 は 24% 大きい」は VMAF 96 の 1 点でしか言えない
  - CRF 28 の x265（527 kbps）でもユーザーには見分けがつかなかった。やり直すなら、各エンコーダーを CRF 数段階で振って VMAF とビットレートの関係を出し、見分けがつかない一番低い画質で決める
- NVENC: `av1_nvenc -preset p7 -tune hq -rc vbr -cq 33 -multipass fullres`（画質を SVT crf30 に合わせた値）。RTX 4070（5950X）なら使える。RTX 2070 の機械では AV1 NVENC は使えない
- x265 はユーザーが候補から外した
- ffmpeg: `C:\ap\ffmpeg-2026-11-26-git-17de9f8597-full_build\bin\ffmpeg.exe`（SVT-AV1 v4.3.1）。旧版 2025-11-17 も残してある
- コア数・スレッド数・優先度は指定していない（SVT-AV1 の既定のまま）

## 未解決

- 逆テレシネに失敗するファイルでの検証をしていない（失敗しても ffmpeg は終了コード 0 なので、ソースが after へ移ってしまう）
- 出力先に同名のファイルがあると `-y` で上書きする
- 各マシンに同じパスで ffmpeg を置く必要がある

## 守ること

- 聞かれたことにまず短く答える。頼まれていないことをしない、別の話にそらさない
- コードの変更はブランチを切る。ドキュメントだけなら main に直接入れてよい
- 監視スクリプトを本番のパスのまま起動しない（エラー経路の確認でも本番のファイルを掴む）。テストの出力先はユーザーがそのとき決める。scratchpad（隠しの AppData）には置かない
- ユーザーがエンコード中のことがある。動かす前に ffmpeg・powershell のプロセスを確認し、並行して動かさない
- 5600X へは `ssh -i ~/.ssh/id_ed25519_5600x uchi@5600x`（リモートのシェルは cmd。PowerShell は `-EncodedCommand` で渡す）
