Set fso = CreateObject("Scripting.FileSystemObject")
Set WshShell = CreateObject("WScript.Shell")
scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
batPath = scriptDir & "\sync_obsidian.bat"
If fso.FileExists(batPath) Then
    WshShell.Run chr(34) & batPath & chr(34), 0, False
End If
Set WshShell = Nothing
Set fso = Nothing
