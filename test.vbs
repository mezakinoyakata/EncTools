'''
''' AviUtlエンコード＆ファイル移動
'''
' あるフォルダの中のサブディレクトリ下も含めたすべてのファイルについて、
' プロファイル＆出力プラグイン指定でエンコードし、
' エンコードが終わったら指定のフォルダに移動する
 
' 元のサンプルスクリプトのtypo修正およびウインドウが消滅したとき
' スクリプトを停止するようにした
 
' VBScript 参考
' http://vbscript.g.hatena.ne.jp/cx20/20100131/1264906231
' http://www.vacant-eyes.jp/Tips/twsh/170.aspx
 
Option Explicit
'On Error Resume Next
 
' キャプチャしたファイルがあるフォルダ(最後の文字は"\")
Const SOURCE_FOLDER = "D:\work\test\"
 
' エンコードが終わったファイルを移すフォルダ(最後の文字は"\") ※必ず SOURCE_FOLDER と違う場所にする
Const MOVE_FOLDER = "D:\work\back\"
 
' エンコードしたデータを出力するフォルダ(最後の文字は"\")
Const OUTPUT_FOLDER = "D:\work\out\"
 
' プロファイル番号(メニューの一番上が0)
Const OUTPUT_PROFILE = 1
 
' 出力プラグイン番号(メニューの一番上が0)
Const OUTPUT_PLUGIN = 1
 
' 出力ファイルの拡張子
Const OUTPUT_EXT = ".mp4"
 
' AviUtlのフルパス
Const AVIUTL_PATH = "C:\ap\aviutl\aviutl.exe"
 
' スクリプトから見てAviUtl Controlを置いてあるフォルダ(最後の文字は"\")
Const AUC_FOLDER = ".\auc\"
 
' !!! 以下、編集の必要なし !!!
 
Dim WSHShell, Fs
Set WSHShell = WScript.CreateObject("WScript.Shell")
Set Fs = CreateObject("Scripting.FileSystemObject")
 
Function Hash()
    Set Hash = CreateObject("Scripting.Dictionary")
End Function
 
Function Auc(command, arg)
    Auc = WSHShell.Run("""" & AUC_FOLDER & "auc_" & command & ".exe"" " & arg, 2, True)
End Function
 
Function WindowExists()
    WindowExists = (Auc("findwnd", "") <> 0) ' != 0
End function
 
' フォルダに含まれるファイルをすべて取得する（サブディレクトリ考慮）
Function GetFiles(objFolder)
    Dim files, objSubFolder, objSubFolders, tmpFiles, tmpFile
    Set files = Hash()
    For Each tmpFile In objFolder.Files
        If Fs.GetExtensionName(tmpFile.Name) <> "db" Then ' サムネイルファイルは除外
            files.Add files.Count, tmpFile
        End If
    Next
    Set objSubFolders = objFolder.SubFolders
    For Each objSubFolder In objSubFolders
        Set tmpFiles = GetFiles(objSubFolder)
        For Each tmpFile In tmpFiles.Items
            files.Add files.Count, tmpFile
        Next
    Next
    Set GetFiles = files
End Function
 
' 再帰的ディレクトリ作成
Sub CreateFolder(folder)
    Call WSHShell.Run("cmd /c mkdir " & """" & folder & """", 2, True)
End Sub
 
Dim hwnd, open
 
' AviUtlのウィンドウ番号を取得
hwnd = Auc("findwnd", "")
open = False
If hwnd = 0 Then
    hwnd = Auc("exec", """" & AVIUTL_PATH & """")
    If hwnd = 0 Then
        Call WScript.Quit(-1)
    End if
    open = True
End if
 
' キャプチャしたファイルがあるフォルダが空になるまで繰り返す
Dim srcFiles, srcFile, date, input, inputDir, subDir, output, outputDir, isFirst
Do While True
    Set srcFiles = GetFiles(Fs.GetFolder(SOURCE_FOLDER))
 
    If srcFiles.Count = 0 Then
        Exit Do
    End If
 
    ' SOURCE_FOLDER で一番古いファイルを探す
    isFirst = True
    For Each srcFile In srcFiles.Items
        If isFirst Then
            date = srcFile.DateLastModified
            input = srcFile.Path
            isFirst = False
        Elseif date > srcFile.DateLastModified then
            date = srcFile.DateLastModified
            input = srcFile.Path
        End if
    Next
 
    ' サブディレクトリを相対パスで得る
    inputDir = Fs.GetParentFolderName(input)
    If InStr(inputDir, SOURCE_FOLDER) = 1 Then ' SOURCE_FOLDER末尾の\まで含まれているならサブディレクトリ
        subDir = Mid(inputDir, Len(SOURCE_FOLDER) + 1, Len(inputDir) - Len(SOURCE_FOLDER)) & "\"
    Else
        subDir = ""
    End If
 
    ' 出力先ディレクトリがなければ作成
    outputDir = OUTPUT_FOLDER & subDir
    If Not Fs.FolderExists(outputDir) Then
        'Fs.CreateFolder(outputDir)
        CreateFolder outputDir
    End If
    output = outputDir & Fs.GetBaseName(input) & OUTPUT_EXT
    'MsgBox(input & vbCrLf & output)
 
    'Exit Do
 
    ' キャプチャしたファイルを開く
    If Not WindowExists() Then
        Exit Do
    End If
    Call Auc("open",    CStr(hwnd) & " """ & input & """")
    Call WScript.Sleep(3000)
 
    ' プロファイルを設定する
    If Not WindowExists() Then
        Exit Do
    End If
    Call Auc("setprof", CStr(hwnd) & " " & CStr(OUTPUT_PROFILE))
    Call WScript.Sleep(1000)
 
    ' 出力プラグインから出力する
    If Not WindowExists() Then
        Exit Do
    End If
    Call Auc("plugout", CStr(hwnd) & " " & CStr(OUTPUT_PLUGIN) & " """ & output & """")
 
    ' 出力が終わるまで待つ
    If Not WindowExists() Then
        Exit Do
    End If
    Call Auc("wait",    CStr(hwnd))
 
    ' 出力ファイルの存在確認
    If Not Not Fs.FileExists(outputDir) Then
        Exit Do
    End If
 
    ' ファイルを閉じる
    If Not WindowExists() Then
        Exit Do
    End If
    Call Auc("close",    CStr(hwnd))
    Call WScript.Sleep(3000)
 
    ' エンコードが終わったファイルを移動する（出力先ディレクトリがなければ作成）
    outputDir = MOVE_FOLDER & subDir
    If Not Fs.FolderExists(outputDir) Then
        'Fs.CreateFolder(outputDir)
        CreateFolder outputDir
    End If
    Call Fs.MoveFile(input, outputDir)
 
Loop
 
' スクリプトで起動したAviUtlを終了する
If open Then
    If WindowExists() Then
        Call Auc("exit", CStr(hwnd))
    End If
End if
