param([int]$ProcessId)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class BurgherrWindow {
  [StructLayout(LayoutKind.Sequential)]
  public struct Rect { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")]
  public static extern bool GetWindowRect(IntPtr window, out Rect rect);
}
'@
$window = (Get-Process -Id $ProcessId).MainWindowHandle
$rect = New-Object BurgherrWindow+Rect
[BurgherrWindow]::GetWindowRect($window, [ref]$rect) | Out-Null
$screen = [System.Windows.Forms.Screen]::FromHandle($window).Bounds
$fullscreen = $rect.Left -eq $screen.Left -and $rect.Top -eq $screen.Top -and $rect.Right -eq $screen.Right -and $rect.Bottom -eq $screen.Bottom
$fullscreen.ToString().ToLower()
