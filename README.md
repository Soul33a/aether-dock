Aether Dock
==========

This changes the real Windows taskbar, the same way RoundedTB does:
it clips the taskbar window into a rounded shape with a margin, so the
desktop shows around it.

It does not replace Windows. Your own Start menu, icons, and apps stay.

How to run
----------
1. Download the repo as a zip (Code, then Download ZIP) and unzip it.
2. If Windows blocked the download: right-click the zip, open Properties,
   tick Unblock, then unzip again.
3. Double-click "Start Aether Dock.bat".
4. Move Margin and Corner radius. Floating pill is the Aether look.
5. Close the Aether Dock window to restore the normal taskbar.

Start with Windows keeps the shape after you sign in. Turn it off to stop that.

If the taskbar looks stuck
--------------------------
Press Ctrl+Shift+Esc, find Windows Explorer, and choose Restart.
That puts the taskbar back even if Aether Dock was closed the wrong way.

Windows updates sometimes ignore this shape. It works on the classic
taskbar window (Shell_TrayWnd). If nothing changes, your Windows build
is drawing the taskbar in a way this method cannot clip.
