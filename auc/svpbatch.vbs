'''
''' AviUtlエンコード＆ファイル移動 サンプルスクリプト
'''
' あるフォルダの中のファイル全部について、
' プロファイル＆出力プラグイン指定でエンコードし、
' エンコードが終わったら指定のフォルダに移動するスクリプト

On Error Resume Next

' キャプチャしたファイルがあるフォルダ(最後の文字は"\")
Const SOURCE_FOLDER  = "D:\work\src\svpbatch\"

' エンコードが終わったファイルを移すフォルダ(最後の文字は"\")
Const MOVE_FOLDER    = "D:\work\after\"

' エンコードしたデータを出力するフォルダ(最後の文字は"\")
Const OUTPUT_FOLDER  = "D:\work\enc\"

' プロファイル番号(メニューの一番上が0)
Const OUTPUT_PROFILE = 0

' 出力プラグイン番号(メニューの一番上が0)
Const OUTPUT_PLUGIN  = 2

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
Const ForReading = 1 
Const ForWriting = 2 
 
Set objFile = Fs.OpenTextFile("c:\ap\aviutl\auc\svpdummy.avs", ForReading) 
 
strContents = objFile.ReadAll 
objFile.Close 
' SOURCE_FOLDER で一番古いファイルを探す
Set srcFiles = Fs.GetFolder(SOURCE_FOLDER).Files
For Each srcFile In srcFiles
  date   = srcFile.DateLastModified
  input  = srcFile.Path
  output = OUTPUT_FOLDER & Fs.GetBaseName(input) & OUTPUT_EXT
  If Fs.GetExtensionName(input) = "m2t" or Fs.GetExtensionName(input) = "ts" or Fs.GetExtensionName(input) = "m2ts" Then
'ファイルを上書きコピーする
	strFirstLine = "FilePass=""" &input&""""
	strNewContents = strFirstLine & vbCrLf & strContents 
	 
	Set objFile = Fs.OpenTextFile("c:\ap\aviutl\auc\svpwork.avs", ForWriting) 
	objFile.WriteLine strNewContents 
	objFile.Close
    Call Auc("open",    CStr(hwnd) & " """ & "c:\ap\aviutl\auc\svpwork.avs" & """")
    Call Auc("wait",    CStr(hwnd))
    Call WScript.Sleep(13000)
    ' キャプチャしたファイルを開く
    Call Auc("plugbatch", CStr(hwnd) & " " & CStr(OUTPUT_PLUGIN) & " """ & output & """")
  End if
Next
