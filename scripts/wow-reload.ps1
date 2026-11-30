# Reloads the UI of the running WoW: Forever client, then waits until it has reloaded.
#
# This is the only input the agent sends to the game. It brings Wow.exe to the front,
# presses CTRL-SHIFT-F12 (a session-only override binding set by the BetterPlayTimer_Dev
# harness), waits until the keys are processed, and gives focus back to the window that had
# it. Before the harness has loaded, that key does nothing, so after a timeout it falls back
# once to typing /reload into chat.
#
#   -Chat            type /reload into chat right away instead of pressing the key
#   -TimeoutSeconds  how long to wait for the reload, per attempt (default 20)
#
# Exit codes: 0 reloaded, 1 not reloaded, 2 WoW not running, 3 could not focus WoW.

param([switch] $Chat, [int] $TimeoutSeconds = 20)

. (Join-Path $PSScriptRoot 'wow-common.ps1')

Add-Type @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

public static class BptInput {
	[StructLayout(LayoutKind.Sequential)]
	struct KEYBDINPUT { public ushort wVk; public ushort wScan; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
	[StructLayout(LayoutKind.Sequential)]
	struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public IntPtr dwExtraInfo; }
	[StructLayout(LayoutKind.Explicit)]
	struct INPUTUNION { [FieldOffset(0)] public MOUSEINPUT mi; [FieldOffset(0)] public KEYBDINPUT ki; }
	[StructLayout(LayoutKind.Sequential)]
	struct INPUT { public uint type; public INPUTUNION u; }

	[DllImport("user32.dll", SetLastError = true)] static extern uint SendInput(uint count, INPUT[] inputs, int size);
	[DllImport("user32.dll")] static extern uint MapVirtualKey(uint code, uint mapType);
	[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
	[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
	[DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hWnd, IntPtr processId);
	[DllImport("user32.dll")] static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool attach);
	[DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr hWnd);
	[DllImport("user32.dll")] static extern bool BringWindowToTop(IntPtr hWnd);
	[DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();

	const uint INPUT_KEYBOARD = 1, KEYEVENTF_KEYUP = 0x2, KEYEVENTF_UNICODE = 0x4;

	static INPUT Key(ushort vk, ushort scan, uint flags) {
		INPUT input = new INPUT();
		input.type = INPUT_KEYBOARD;
		input.u.ki.wVk = vk;
		input.u.ki.wScan = scan;
		input.u.ki.dwFlags = flags;
		return input;
	}

	static void Send(List<INPUT> inputs) {
		SendInput((uint)inputs.Count, inputs.ToArray(), Marshal.SizeOf(typeof(INPUT)));
	}

	// Presses the keys in order and releases them in reverse order, in one batch, so every
	// press has its release and nothing stays held.
	public static void Chord(params ushort[] keys) {
		List<INPUT> inputs = new List<INPUT>();
		foreach (ushort vk in keys) inputs.Add(Key(vk, (ushort)MapVirtualKey(vk, 0), 0));
		for (int i = keys.Length - 1; i >= 0; i--) inputs.Add(Key(keys[i], (ushort)MapVirtualKey(keys[i], 0), KEYEVENTF_KEYUP));
		Send(inputs);
	}

	// Types text independently of the keyboard layout.
	public static void Text(string text) {
		List<INPUT> inputs = new List<INPUT>();
		foreach (char c in text) {
			inputs.Add(Key(0, c, KEYEVENTF_UNICODE));
			inputs.Add(Key(0, c, KEYEVENTF_UNICODE | KEYEVENTF_KEYUP));
		}
		Send(inputs);
	}

	// Windows only lets the foreground thread hand focus over. Attaching to its input queue
	// for the duration of the call makes our SetForegroundWindow count as theirs.
	public static void Focus(IntPtr hWnd) {
		uint foregroundThread = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero);
		uint ownThread = GetCurrentThreadId();
		bool attached = foregroundThread != ownThread && AttachThreadInput(ownThread, foregroundThread, true);
		BringWindowToTop(hWnd);
		SetForegroundWindow(hWnd);
		if (attached) AttachThreadInput(ownThread, foregroundThread, false);
	}
}
'@

$VK_SHIFT = 0x10
$VK_CONTROL = 0x11
$VK_RETURN = 0x0D
$VK_F12 = 0x7B

function Get-ForegroundProcessId {
	[uint32] $processId = 0
	[void][BptInput]::GetWindowThreadProcessId([BptInput]::GetForegroundWindow(), [ref] $processId)
	$processId
}

# Runs $Send only if WoW really is the foreground window, then restores focus once WoW has
# had time to process the input (giving focus back too early sends the key releases elsewhere).
function Invoke-InWow([System.Diagnostics.Process] $Wow, [scriptblock] $Send) {
	$previous = [BptInput]::GetForegroundWindow()
	[BptInput]::Focus($Wow.MainWindowHandle)
	Start-Sleep -Milliseconds 400
	if ((Get-ForegroundProcessId) -ne $Wow.Id) {
		Write-Host 'Could not bring WoW to the front; no keys were sent.'
		exit 3
	}
	& $Send
	Start-Sleep -Milliseconds 700
	if ($previous -ne [IntPtr]::Zero -and $previous -ne $Wow.MainWindowHandle) {
		[BptInput]::Focus($previous)
	}
}

function Wait-Reload([string] $Folder, [datetime] $Before, [int] $Seconds) {
	$deadline = (Get-Date).AddSeconds($Seconds)
	while ((Get-Date) -lt $deadline) {
		if ((Get-SavedVariablesStamp $Folder) -gt $Before) { return $true }
		Start-Sleep -Milliseconds 500
	}
	$false
}

$paths = Get-WowPaths
if (-not $paths.SavedVariables) {
	throw 'Could not pick a WTF\Account folder. Set WOW_ACCOUNT to the account folder name.'
}
$wow = Get-Process -Name Wow -ErrorAction SilentlyContinue |
	Where-Object { $_.MainWindowHandle -ne 0 -and (-not $_.Path -or $_.Path -like "$($paths.Root)*") } |
	Select-Object -First 1
if (-not $wow) {
	Write-Host 'WoW: Forever is not running. Ask the owner to start it and enter the world.'
	exit 2
}

$attempts = if ($Chat) { @('chat') } else { @('key', 'chat') }
foreach ($attempt in $attempts) {
	$before = Get-SavedVariablesStamp $paths.SavedVariables
	if ($attempt -eq 'key') {
		Invoke-InWow $wow { [BptInput]::Chord($VK_CONTROL, $VK_SHIFT, $VK_F12) }
	} else {
		Invoke-InWow $wow {
			[BptInput]::Chord($VK_RETURN)
			Start-Sleep -Milliseconds 200
			[BptInput]::Text('/reload')
			Start-Sleep -Milliseconds 100
			[BptInput]::Chord($VK_RETURN)
		}
	}
	if (Wait-Reload $paths.SavedVariables $before $TimeoutSeconds) {
		Write-Host "Reloaded ($attempt)."
		exit 0
	}
	Write-Host "No reload after $TimeoutSeconds s ($attempt)."
}
exit 1
