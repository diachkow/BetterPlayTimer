# Captures the WoW: Forever window as it is right now, without touching the game: no
# focus change, no input. PrintWindow with PW_RENDERFULLCONTENT also works while the
# window is behind other windows (verified with D3D12, maximized windowed mode).
#
#   mise run wow:shot              -> .shots/live-<time>.png at half size
#   mise run wow:shot -- -Full     -> full resolution
#
# Use it before every reload to check the owner isn't in combat or a loading screen.

param([switch] $Full)

. (Join-Path $PSScriptRoot 'wow-common.ps1')

Add-Type -AssemblyName System.Drawing
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class BptCapture {
	[StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
	[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
	[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr hWnd, IntPtr hdc, uint flags);
}
'@

$paths = Get-WowPaths
$wow = Get-Process -Name Wow -ErrorAction SilentlyContinue |
	Where-Object { $_.MainWindowHandle -ne 0 -and (-not $_.Path -or $_.Path -like "$($paths.Root)*") } |
	Select-Object -First 1
if (-not $wow) {
	Write-Host 'WoW: Forever is not running.'
	exit 2
}

[void][BptCapture]::SetProcessDPIAware() # real pixel sizes on scaled displays
$rect = New-Object BptCapture+RECT
[void][BptCapture]::GetWindowRect($wow.MainWindowHandle, [ref] $rect)
$width = $rect.Right - $rect.Left
$height = $rect.Bottom - $rect.Top

$bitmap = New-Object System.Drawing.Bitmap $width, $height
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$hdc = $graphics.GetHdc()
$PW_RENDERFULLCONTENT = 2
$captured = [BptCapture]::PrintWindow($wow.MainWindowHandle, $hdc, $PW_RENDERFULLCONTENT)
$graphics.ReleaseHdc($hdc)
if (-not $captured) {
	Write-Host 'PrintWindow failed.'
	exit 1
}

$image = if ($Full) { $bitmap } else { New-Object System.Drawing.Bitmap $bitmap, ([int]($width / 2)), ([int]($height / 2)) }
$dir = Join-Path $RepoRoot '.shots'
New-Item -ItemType Directory -Force $dir | Out-Null
$out = Join-Path $dir ("live-{0}.png" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
$image.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
Write-Host $out
