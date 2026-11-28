param([int]$ProcessId, [int]$Kind, [string]$Expected, [string]$Save)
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
$source = [System.Drawing.Icon]::FromHandle($handle).ToBitmap()
$actual = New-Object System.Drawing.Bitmap $source, $size, $size
$reference = New-Object System.Drawing.Bitmap ([System.Drawing.Image]::FromFile($Expected)), $size, $size
if ($Save) {
  $source.Save("$Save-source.png")
  $actual.Save("$Save-actual.png")
  $reference.Save("$Save-reference.png")
}
$difference = 0
for ($x = 0; $x -lt $size; $x++) {
  for ($y = 0; $y -lt $size; $y++) {
    $a = $actual.GetPixel($x, $y)
    $e = $reference.GetPixel($x, $y)
    $difference += [Math]::Abs($a.R * $a.A - $e.R * $e.A) + [Math]::Abs($a.G * $a.A - $e.G * $e.A) + [Math]::Abs($a.B * $a.A - $e.B * $e.A)
  }
}
[int]($difference / ($size * $size * 3 * 255))
