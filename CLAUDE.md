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
| profile/ | PowerShell の `$PROFILE`（Invoke-Encode、Go60、Go24）。実物は `C:\Users\uchi\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1`、リポジトリのコピーは 11/29 の変更前のまま |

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
- x265 はユーザーが候補から外した（11/28。根拠は上の crf 30 基準の比較なので弱い。11/29 の TS 比較でも同じ VMAF なら SVT-AV1 が小さかった）
- ffmpeg: `C:\ap\ffmpeg-2026-11-26-git-17de9f8597-full_build\bin\ffmpeg.exe`（SVT-AV1 v4.3.1）。旧版 2025-11-17 も残してある
- コア数・スレッド数・優先度は指定していない（SVT-AV1 の既定のまま）

## 2026-11-29 の比較（TS 基準でやり直したもの）

素材は「うちの弟どもがすみません 第21話」（BS11）の TS。join_logo_scp で CMカットした avs（`C:\ap\join_logo_scp\test\ref_cutcm.avs`）から、0:30・9:30・18:30 の 40 秒ずつを avs の Trim で切り出し（`test\cmp\clip1〜3.avs`）。基準はそれに逆テレシネだけをかけた無圧縮映像（見る用は `clipN_ref.mp4`、x264 可逆）。逆テレシネは全部 `fieldmatch…decimate`、10bit、音声 AAC、VMAF は同じ測り方（平均と下位 1%）。スクリプトは scratchpad の `tscmp\tscmp.ps1` と `sizecmp.ps1`。

| SVT-AV1 | VMAF | kbps(音声込) | | x265 medium | VMAF | kbps |
|---|---|---|---|---|---|---|
| crf 26 | 96.21 | 1,330 | | crf 18 | 96.16 | 2,657 |
| crf 30 | 95.91 | 1,080 | | crf 22 | 95.09 | 1,197 |
| crf 34 | 95.47 | 867 | | crf 26 | 93.14 | 705 |
| crf 38 | 94.88 | 712 | | crf 30 | 89.90 | 495 |
| crf 42 | 94.16 | 592 | | crf 34 | 84.70 | 376 |
| crf 46 | 93.24 | 499 | | | | |
| crf 50 | 92.16 | 430 | | | | |
| crf 54 | 90.61 | 372 | | | | |

- 同じ VMAF なら x265 は SVT-AV1 の 1.5〜2 倍のビットレートが要る（測った全範囲で）
- ユーザーが見比べて **SVT-AV1 crf 42 で良い**と判断（x265 crf 30 より良く見えた）。ただしサイズは x265 crf 30 の方が 2 割小さい（ユーザーは小さいと思っていたので訂正した）
- ユーザーは「サンプリングが恣意的」と感じている → サイズを SVT crf42（3 か所合計 8.46MB）に揃えて x265・NVENC と比べ直し中（`test\cmp\sizecmp.log`）。結果は下に追記する
- 1 作品だけの結果。別の作品でも確かめてから autoenc に入れる。autoenc_ffmpeg.ps1 を crf 42 に変えるかはユーザーの返事待ち。変えたらこれまでの出力は全部やり直し（ソースは `after\`）

### この日にやり直した原因（同じことをしない）

1. 本番パスのまま autoenc_all.ps1 を「エラー経路の確認」で起動し、本番ファイルを 1 本掴んだ（PS5.1 から `powershell -Command` に渡した引用符が消えた）
2. `$PROFILE` の x265 を crf 指定なし（既定 28）のまま「動いた」と報告。画質を見ずにサイズだけ並べた
3. AV1 版を `pullup` のまま流し、条件が揃っていないので止めて捨てた
4. Go24 のフィルターを引用符なしで書き、PowerShell がカンマで配列にして失敗
5. スクリプトを BOM なしで保存し、日本語コメントが化けて次の行を巻き込んだ
6. `-File` で `46,50,54` を渡して 1 つの数（465054）になった
7. そもそも autoenc の crf 30 が根拠なし、しかも基準が x264 中間 mp4（圧縮済み）だった

→ 比較は「素材・基準・逆テレシネ・測り方」を先に揃え、基準の値を思い込みで決めない。見せる前に 1 回小さく試す。

## $PROFILE（Invoke-Encode / Go24 / Go60）

- クリップボードの TS を join_logo_scp で CMカット → エンコード → 成功したら TS を `..\after` へ移す。出力はカレントフォルダ
- 2026-11-29 に x265 から SVT-AV1 に変更（crf 30。42 にするかは未定）。avs は 32bit の AviSynth+/L-SMASH で読むので、join_logo_scp の 32bit ffmpeg で無圧縮にして新しい ffmpeg にパイプ（cmd 経由）
- Go24 の逆テレシネを autoenc と同じ `fieldmatch…decimate` に変更（元は `pullup -r 24000/1001`）
- 動かすのに必要だったこと: 32bit 版 `LSMASHSource.dll` を `C:\Program Files (x86)\AviSynth+\plugins+\` に入れる（8/9 の AviSynth+ 入れ直しで消えていた）
- `C:\ap\join_logo_scp\logo\` にロゴデータ（.lgd）が無い。CM 判定は無音とシーンチェンジだけで行っている
- Claude Code のシェルでは `NoDefaultCurrentDirectoryInExePath=1` が設定されていて jlse_bat の `call "obs_param.bat"` が失敗する。テストでは `set NoDefaultCurrentDirectoryInExePath=` と `chcp 932` をしてから動かす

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
