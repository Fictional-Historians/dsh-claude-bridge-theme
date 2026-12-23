Option Explicit
' Silent launcher for the isolated DSH workbench desktop shortcut.
' WScript.Shell window style 0 hides PowerShell; start-claude.ps1 performs
' in-memory DPAPI key injection and starts the isolated app.
Dim fso, shell, scriptDir, ps1
Set fso = CreateObject("Scripting.FileSystemObject")
scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)
ps1 = fso.BuildPath(scriptDir, "start-claude.ps1")
Set shell = CreateObject("WScript.Shell")
shell.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & ps1 & """", 0, False
