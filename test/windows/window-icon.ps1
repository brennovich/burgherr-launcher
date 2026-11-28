param([int]$ProcessId, [int]$Kind, [string]$Expected)
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class BurgherrIcon {
  [DllImport("user32.dll")]
  public static extern IntPtr SendMessage(IntPtr window, int message, IntPtr wParam, IntPtr lParam);
}
'@
$WM_GETICON = 0x7F
$window = (Get-Process -Id $ProcessId).MainWindowHandle
$handle = [BurgherrIcon]::SendMessage($window, $WM_GETICON, [IntPtr]$Kind, [IntPtr]::Zero)
if ($handle -eq [IntPtr]::Zero) { 'none'; exit }
$size = 16
$actual = New-Object System.Drawing.Bitmap ([System.Drawing.Icon]::FromHandle($handle).ToBitmap()), $size, $size
$reference = New-Object System.Drawing.Bitmap ([System.Drawing.Image]::FromFile($Expected)), $size, $size
$difference = 0
for ($x = 0; $x -lt $size; $x++) {
  for ($y = 0; $y -lt $size; $y++) {
    $a = $actual.GetPixel($x, $y)
    $e = $reference.GetPixel($x, $y)
    $difference += [Math]::Abs($a.R * $a.A - $e.R * $e.A) + [Math]::Abs($a.G * $a.A - $e.G * $e.A) + [Math]::Abs($a.B * $a.A - $e.B * $e.A)
  }
}
[int]($difference / ($size * $size * 3 * 255))
