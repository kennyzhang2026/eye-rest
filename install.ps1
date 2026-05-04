# Install Eye Rest: create startup shortcut and launch
param([switch]$Uninstall)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$startupFolder = [System.Environment]::GetFolderPath('Startup')
$shortcutPath = Join-Path $startupFolder "Eye Rest.lnk"

if ($Uninstall) {
    # Remove startup shortcut
    if (Test-Path $shortcutPath) {
        Remove-Item $shortcutPath -Force
        Write-Host "Startup shortcut removed."
    }
    # Stop running instance
    Get-Process powershell -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -like '*eye-rest*' } |
        Stop-Process -Force -ErrorAction SilentlyContinue
    Write-Host "Eye Rest uninstalled."
    exit
}

# Create startup shortcut
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($shortcutPath)
$Shortcut.TargetPath = "wscript.exe"
$Shortcut.Arguments = """$scriptDir\eye-rest.vbs"""
$Shortcut.WindowStyle = 7
$Shortcut.Description = "Eye Rest - Forced screen break"
$Shortcut.Save()
Write-Host "Startup shortcut created: $shortcutPath"

# Launch now
$wscript = Join-Path $scriptDir "eye-rest.vbs"
cscript //nologo $wscript
Write-Host "Eye Rest started. Look for the tray icon."
