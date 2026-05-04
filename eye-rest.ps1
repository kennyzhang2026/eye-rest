# Eye Rest - Forced screen break with idle detection
# Forces a black screen every N *active* minutes for M seconds (cannot be skipped)
# Only counts time when user is actively using the computer (keyboard/mouse input)
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File eye-rest.ps1
#   powershell -ExecutionPolicy Bypass -File eye-rest.ps1 -Interval 25 -Duration 20
#
# Parameters:
#   -Interval       Active minutes before break (default: 20)
#   -Duration       Break duration in seconds (default: 30)
#   -IdleThreshold  Seconds of inactivity before pausing timer (default: 120)

param(
    [int]$Interval = 20,
    [int]$Duration = 30,
    [int]$IdleThreshold = 120
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$log = Join-Path $scriptDir "eye-rest.log"

function Write-Log($msg) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $msg" | Out-File $log -Append -Encoding utf8
}

# --- P/Invoke: idle detection via GetLastInputInfo ---
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class IdleDetect {
    [StructLayout(LayoutKind.Sequential)]
    public struct LASTINPUTINFO {
        public uint cbSize;
        public uint dwTime;
    }
    [DllImport("user32.dll")]
    public static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);
    public static uint GetIdleSeconds() {
        var lii = new LASTINPUTINFO();
        lii.cbSize = (uint)Marshal.SizeOf(typeof(LASTINPUTINFO));
        GetLastInputInfo(ref lii);
        return ((uint)Environment.TickCount - lii.dwTime) / 1000;
    }
}
"@

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Get-IdleSeconds { [IdleDetect]::GetIdleSeconds() }

# --- Forced break: fullscreen black overlay on all monitors ---
function Start-ForcedBreak {
    Write-Log "Break starting"
    $script:isBreaking = $true

    $screens = [System.Windows.Forms.Screen]::AllScreens
    $script:breakForms = @()

    foreach ($screen in $screens) {
        $f = New-Object System.Windows.Forms.Form
        $f.FormBorderStyle = 'None'
        $f.StartPosition = 'Manual'
        $b = $screen.Bounds
        $f.Location = New-Object System.Drawing.Point($b.X, $b.Y)
        $f.Size = New-Object System.Drawing.Size($b.Width, $b.Height)
        $f.TopMost = $true
        $f.BackColor = [System.Drawing.Color]::Black
        $f.ShowInTaskbar = $false
        $f.Cursor = [System.Windows.Forms.Cursors]::No

        $lbl = New-Object System.Windows.Forms.Label
        $lbl.Text = "Rest your eyes... $Duration s"
        $lbl.ForeColor = [System.Drawing.Color]::FromArgb(100, 100, 100)
        $lbl.Font = New-Object System.Drawing.Font("Segoe UI", 36)
        $lbl.AutoSize = $false
        $lbl.Dock = 'Fill'
        $lbl.TextAlign = 'MiddleCenter'
        $f.Controls.Add($lbl)

        # Block Alt+F4
        $f.Add_FormClosing({
            param($s, $e)
            if ($script:breakDone -ne $true) { $e.Cancel = $true }
        })
        # Block keyboard
        $f.Add_KeyDown({ $_.SuppressKeyPress = $true })
        # Prevent losing focus
        $f.Add_Deactivate({ $_.Activate() })

        $script:breakForms += @{ F = $f; L = $lbl }
    }

    foreach ($bf in $script:breakForms) { $bf.F.Show() }
    foreach ($bf in $script:breakForms) { $bf.F.Activate() }

    # Countdown timer
    $script:breakDone = $false
    $script:breakCount = $Duration
    $script:breakTimer = New-Object System.Windows.Forms.Timer
    $script:breakTimer.Interval = 1000
    $script:breakTimer.Add_Tick({
        $script:breakCount--
        if ($script:breakCount -le 0) {
            $script:breakDone = $true
            $script:breakTimer.Stop()
            foreach ($bf in $script:breakForms) { $bf.F.Close() }
            $script:isBreaking = $false
            Write-Log "Break ended"
        } else {
            foreach ($bf in $script:breakForms) {
                $bf.L.Text = "Rest your eyes... $($script:breakCount) s"
            }
        }
    })
    $script:breakTimer.Start()
}

# ===== Main =====
try {
    Write-Log "Starting. Interval=$Interval min, Duration=$Duration sec, IdleThreshold=$IdleThreshold sec"

    $script:shouldExit = $false
    $script:activeSeconds = 0
    $script:paused = $false
    $script:isBreaking = $false

    # System tray icon
    $notifyIcon = New-Object System.Windows.Forms.NotifyIcon
    $notifyIcon.Icon = [System.Drawing.SystemIcons]::Information
    $notifyIcon.Text = "Eye Rest (${Interval}m)"
    $notifyIcon.Visible = $true

    $menu = New-Object System.Windows.Forms.ContextMenuStrip
    [void]$menu.Items.Add("Rest Now")
    [void]$menu.Items.Add("Pause")
    [void]$menu.Items.Add("Exit")
    $notifyIcon.ContextMenuStrip = $menu

    $menu.Add_ItemClicked({
        param($s, $e)
        switch ($e.ClickedItem.Text) {
            "Exit" {
                $script:shouldExit = $true
                $tickTimer.Stop()
                $notifyIcon.Visible = $false
                [System.Windows.Forms.Application]::Exit()
            }
            "Rest Now" {
                Start-ForcedBreak
                $script:activeSeconds = 0
            }
            "Pause" {
                $script:paused = $true
                $e.ClickedItem.Text = "Resume"
                $notifyIcon.Text = "Eye Rest (Paused)"
            }
            "Resume" {
                $script:paused = $false
                $e.ClickedItem.Text = "Pause"
                $notifyIcon.Text = "Eye Rest (${Interval}m)"
            }
        }
    })

    # Main tick timer: count active seconds only
    $tickTimer = New-Object System.Windows.Forms.Timer
    $tickTimer.Interval = 1000
    $tickTimer.Add_Tick({
        if ($script:paused -or $script:shouldExit -or $script:isBreaking) { return }

        $idle = Get-IdleSeconds
        if ($idle -lt $IdleThreshold) {
            $script:activeSeconds++
            $remain = [math]::Max(0, $Interval * 60 - $script:activeSeconds)
            $m = [math]::Floor($remain / 60)
            $s = $remain % 60
            $notifyIcon.Text = "Eye Rest (${m}m${s}s)"
        } else {
            $notifyIcon.Text = "Eye Rest (idle)"
        }

        if ($script:activeSeconds -ge $Interval * 60) {
            Start-ForcedBreak
            $script:activeSeconds = 0
        }
    })

    $notifyIcon.BalloonTipTitle = "Eye Rest"
    $notifyIcon.BalloonTipText = "Forced break every ${Interval} active min for ${Duration}s`nTimer pauses when you step away"
    $notifyIcon.ShowBalloonTip(3000)

    $tickTimer.Start()
    Write-Log "Running"
    [System.Windows.Forms.Application]::Run()
    Write-Log "Exited"
} catch {
    Write-Log "ERROR: $($_.Exception.Message)`n$($_.ScriptStackTrace)"
}
