Option Explicit        

    'ドラッグアンドドロップで取得したファイルパスを変数に入れる
    Dim GetPathArray
    Set GetPathArray = WScript.Arguments     
    
    Dim objFSO      
    Set objFSO = CreateObject("Scripting.FileSystemObject")              
    
    Dim pt

    '配列の内容を出力
    For Each pt in GetPathArray      
                        
        '取得したファイル名
        Dim FileName
        FileName = objFSO.GetFileName(pt)
        
        '取得したフォルダパス
        Dim FolderPath      
        FolderPath = objFSO.GetParentFolderName(pt)
       
        'カンマで連結させてテキストファイルに出力
        OutputText pt & "," & FolderPath & "," & FileName             
    Next    
    
    Set objFSO = Nothing
    
    MsgBox "CSVファイルの書き出しが終わりました"

'テキストファイルへ出力
Function OutputText(ByVal strMsg)

    Dim objFSO
    Dim objText
    
    Set objFSO = WScript.CreateObject("Scripting.FileSystemObject")
    Set objText = objFSO.OpenTextFile("c:\ap\aviutl\auc\ファイルパス.csv", 8, True)

    objText.write strMsg    
    objText.write vbCrLf

    objText.close
    
    Set objFSO = Nothing
    Set objText = Nothing 

End Function