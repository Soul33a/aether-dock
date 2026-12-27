# Aether Dock — shapes the Windows taskbar with a rounded, inset region.
# Close this window to restore the normal taskbar.
$ErrorActionPreference = "Stop"

Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;

public static class AetherDockNative {
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern bool SetProcessDpiAwarenessContext(IntPtr value);

    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern int GetClassName(IntPtr hWnd, StringBuilder lpClassName, int nMaxCount);

    [DllImport("user32.dll")]
    public static extern bool GetWindowRect(IntPtr hWnd, out RECT lpRect);

    [DllImport("user32.dll")]
    public static extern bool IsWindow(IntPtr hWnd);

    [DllImport("gdi32.dll")]
    public static extern IntPtr CreateRoundRectRgn(int left, int top, int right, int bottom, int ellipseWidth, int ellipseHeight);

    [DllImport("user32.dll")]
    public static extern int SetWindowRgn(IntPtr hWnd, IntPtr hRgn, bool redraw);

    [StructLayout(LayoutKind.Sequential)]
    public struct RECT {
        public int Left;
        public int Top;
        public int Right;
        public int Bottom;
    }

    static readonly List<IntPtr> Bars = new List<IntPtr>();

    public static void EnableDpi() {
        try { SetProcessDpiAwarenessContext(new IntPtr(-4)); } catch { }
    }

    public static int Apply(int margin, int radius) {
        Bars.Clear();
        EnumWindows((h, l) => {
            var sb = new StringBuilder(256);
            GetClassName(h, sb, sb.Capacity);
            var name = sb.ToString();
            if (name == "Shell_TrayWnd" || name == "Shell_SecondaryTrayWnd") Bars.Add(h);
            return true;
        }, IntPtr.Zero);

        int applied = 0;
        foreach (var hwnd in Bars) {
            if (!IsWindow(hwnd)) continue;
            RECT rect;
            if (!GetWindowRect(hwnd, out rect)) continue;
            int width = rect.Right - rect.Left;
            int height = rect.Bottom - rect.Top;
            if (width < 40 || height < 20) continue;
            int m = Math.Max(0, Math.Min(margin, Math.Min(width, height) / 2 - 4));
            int rad = Math.Max(0, radius) * 2;
            IntPtr region = CreateRoundRectRgn(m, m, width - m + 1, height - m + 1, rad, rad);
            if (region == IntPtr.Zero) continue;
            SetWindowRgn(hwnd, region, true);
            applied++;
        }
        return applied;
    }

    public static void Clear() {
        Bars.Clear();
        EnumWindows((h, l) => {
            var sb = new StringBuilder(256);
            GetClassName(h, sb, sb.Capacity);
            var name = sb.ToString();
            if (name == "Shell_TrayWnd" || name == "Shell_SecondaryTrayWnd") Bars.Add(h);
            return true;
        }, IntPtr.Zero);
        foreach (var hwnd in Bars) {
            if (IsWindow(hwnd)) SetWindowRgn(hwnd, IntPtr.Zero, true);
        }
    }
}
"@

[AetherDockNative]::EnableDpi()

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$script:cleared = $false

function Set-RunKey([bool]$enabled) {
    $run = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
    $name = "AetherDock"
    if ($enabled -and $PSCommandPath) {
        $cmd = "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        Set-ItemProperty -Path $run -Name $name -Value $cmd
    } else {
        Remove-ItemProperty -Path $run -Name $name -ErrorAction SilentlyContinue
    }
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "Aether Dock"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.MinimizeBox = $true
$form.StartPosition = "CenterScreen"
$form.ClientSize = New-Object System.Drawing.Size(400, 280)
$form.BackColor = [System.Drawing.Color]::White
$form.Font = New-Object System.Drawing.Font("Segoe UI", 10)

$hint = New-Object System.Windows.Forms.Label
$hint.SetBounds(16, 12, 348, 36)
$hint.Text = "Shapes the real Windows taskbar. Close this window to put it back."

$marginLabel = New-Object System.Windows.Forms.Label
$marginLabel.SetBounds(16, 56, 348, 18)
$marginLabel.Text = "Margin  8"

$margin = New-Object System.Windows.Forms.TrackBar
$margin.SetBounds(16, 74, 348, 32)
$margin.Minimum = 0
$margin.Maximum = 20
$margin.Value = 8
$margin.TickFrequency = 2

$radiusLabel = New-Object System.Windows.Forms.Label
$radiusLabel.SetBounds(16, 112, 348, 18)
$radiusLabel.Text = "Corner radius  20"

$radius = New-Object System.Windows.Forms.TrackBar
$radius.SetBounds(16, 130, 348, 32)
$radius.Minimum = 0
$radius.Maximum = 40
$radius.Value = 20
$radius.TickFrequency = 4

$startup = New-Object System.Windows.Forms.CheckBox
$startup.SetBounds(16, 174, 200, 24)
$startup.Text = "Start with Windows"
$existing = Get-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "AetherDock" -ErrorAction SilentlyContinue
if ($existing) { $startup.Checked = $true }

$pill = New-Object System.Windows.Forms.Button
$pill.SetBounds(16, 206, 110, 28)
$pill.Text = "Floating pill"

$reset = New-Object System.Windows.Forms.Button
$reset.SetBounds(136, 206, 110, 28)
$reset.Text = "Restore"

$status = New-Object System.Windows.Forms.Label
$status.SetBounds(254, 210, 130, 22)
$status.Text = "Starting"

$form.Controls.AddRange(@(
    $hint, $marginLabel, $margin, $radiusLabel, $radius, $startup, $pill, $reset, $status
))

function Update-Bar {
    $marginLabel.Text = "Margin  $($margin.Value)"
    $radiusLabel.Text = "Corner radius  $($radius.Value)"
    if ($script:cleared) {
        $status.Text = "Restored"
        return
    }
    $count = [AetherDockNative]::Apply([int]$margin.Value, [int]$radius.Value)
    if ($count -eq 0) { $status.Text = "No taskbar" } else { $status.Text = "Applied" }
}

$margin.Add_ValueChanged({ $script:cleared = $false; Update-Bar })
$radius.Add_ValueChanged({ $script:cleared = $false; Update-Bar })
$startup.Add_CheckedChanged({ Set-RunKey $startup.Checked })

$pill.Add_Click({
    $margin.Value = 10
    $radius.Value = 32
    Update-Bar
})

$reset.Add_Click({
    $script:cleared = $true
    [AetherDockNative]::Clear()
    $status.Text = "Restored"
})

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 700
$timer.Add_Tick({ Update-Bar })

$form.Add_Shown({
    Update-Bar
    $timer.Start()
})

$form.Add_FormClosing({
    $timer.Stop()
    [AetherDockNative]::Clear()
})

[void]$form.ShowDialog()
