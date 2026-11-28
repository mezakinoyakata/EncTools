'''
''' AviUtlエンコード＆ファイル移動 サンプルスクリプト
'''
' あるフォルダの中のファイル全部について、
' プロファイル＆出力プラグイン指定でエンコードし、
' エンコードが終わったら指定のフォルダに移動するスクリプト

On Error Resume Next

' キャプチャしたファイルがあるフォルダ(最後の文字は"\")
Const SOURCE_FOLDER  = "D:\work\src\1920anime\"

' エンコードが終わったファイルを移すフォルダ(最後の文字は"\")
Const MOVE_FOLDER    = "D:\work\after\"

' エンコードしたデータを出力するフォルダ(最後の文字は"\")
Const OUTPUT_FOLDER  = "D:\work\enc\"

' プロファイル番号(メニューの一番上が0)
Const OUTPUT_PROFILE = 0

' 出力プラグイン番号(メニューの一番上が0)
Const OUTPUT_PLUGIN  = 1

' 出力ファイルの拡張子
Const OUTPUT_EXT     = ".mp4"

' AviUtlのフルパス
Const AVIUTL_PATH    = "C:\ap\aviutl\aviutl.exe"

' AviUtl Controlを置いてあるフォルダ(最後の文字は"\")
Const AUC_FOLDER     = ".\" ' = スクリプトと同じフォルダ

Dim WHSHell, Fs
Set WSHShell = WScript.CreateObject("WScript.Shell")
Set Fs = CreateObject("Scripting.FileSystemObject")

Function Auc(command, arg)
  Auc = WSHShell.Run("""" & AUC_FOLDER & "auc_" & command & ".exe"" " & arg, 2, True)
End Function


Dim srcFiles, srcFile, date, input, output, i, hwnd, open, ans

' AviUtlのウィンドウ番号を取得

hwnd = Auc("findwnd", "")
open = 0
If hwnd = 0 Then
  hwnd = Auc("exec", """" & AVIUTL_PATH & """")
  If hwnd = 0 Then
    Call WScript.Quit(-1)
  End if
  open = 1
End if

' SOURCE_FOLDER で一番古いファイルを探す
Set srcFiles = Fs.GetFolder(SOURCE_FOLDER).Files
For Each srcFile In srcFiles
  date   = srcFile.DateLastModified
  input  = srcFile.Path
  output = OUTPUT_FOLDER & Fs.GetBaseName(input) & OUTPUT_EXT
  If Fs.GetExtensionName(input) = "m2t" or Fs.GetExtensionName(input) = "ts" Then
    ' キャプチャしたファイルを開く
ans = MsgBox("open " & input, vbYesNo)
If ans = vbYes Then
    Call Auc("open",    CStr(hwnd) & " """ & input & """")
'    Call Auc("wait",    CStr(hwnd))
'    Call WScript.Sleep(3000)
    
    ' 出力プラグインから出力する
ans = MsgBox("save " & input, vbYesNo)
If ans = vbYes Then
    Call Auc("plugbatch", CStr(hwnd) & " " & CStr(OUTPUT_PLUGIN) & " """ & output & """")
End If
End If
    ' 出力が終わるまで待つ
'    Call Auc("wait",    CStr(hwnd))
    
    ' ファイルを閉じる
'    Call Auc("close",   CStr(hwnd))
'    Call WScript.Sleep(3000)
    
    ' エンコードが終わったファイルを移動する
'    Call Fs.MoveFile(input, MOVE_FOLDER)
  End if
Next
