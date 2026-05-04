Set WshShell = CreateObject("WScript.Shell")
Dim fso, scriptPath
Set fso = CreateObject("Scripting.FileSystemObject")
scriptPath = fso.GetParentFolderName(WScript.ScriptFullName)
WshShell.Run "powershell -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & scriptPath & "\eye-rest.ps1""", 0, False
