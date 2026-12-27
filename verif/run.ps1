$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class U { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int t,bool r);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x,int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint f,uint x,uint y,uint d,UIntPtr e);
[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowW(string c,string t);
[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowExW(IntPtr p,IntPtr a,string c,string t);
[DllImport("user32.dll")] public static extern int GetWindowLongW(IntPtr h,int i); }
"@
[void][U]::SetProcessDPIAware()
New-Item -ItemType Directory -Force out | Out-Null
function Shot($n) { $b = [Windows.Forms.SystemInformation]::VirtualScreen; $i = New-Object Drawing.Bitmap $b.Width, $b.Height; [Drawing.Graphics]::FromImage($i).CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size); $i.Save("$pwd\out\$n.png") }
function Click($x, $y) { [void][U]::SetCursorPos($x, $y); Start-Sleep -m 300; [U]::mouse_event(2,0,0,0,[UIntPtr]::Zero); [U]::mouse_event(4,0,0,0,[UIntPtr]::Zero); Start-Sleep 2 }
function Layered { $p = [U]::FindWindowW('Progman','rs-desktop'); $l = [U]::FindWindowExW($p,[IntPtr]::Zero,'SysListView32',$null); "progman=$p list=$l layered=$(([U]::GetWindowLongW($l,-20) -band 0x80000) -ne 0)" }
New-Item -ItemType Directory -Force "$env:ProgramData\WinRust" | Out-Null; Set-Content "$env:ProgramData\WinRust\lang.txt" 'en' -NoNewline
foreach ($d in 'Projects\WinRust\common\src','Projects\WinRust\plugins\rust-explorer\src\ui','Projects\WinRust\plugins\rust-explorer\src\listing','Projects\WinRust\plugins\topbar','Projects\WinRust\docs','Projects\frame-rust\crates\ui','Projects\Notes') { New-Item -ItemType Directory -Force "C:\$d" | Out-Null }
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' AutoRestartShell 0
Start-Transcript out\t.txt | Out-Null; Get-Process WindowsTerminal -ErrorAction SilentlyContinue | % { $_.MainWindowHandle } | % { [void][U]::MoveWindow($_, 1000, 700, 300, 200, $true) }; Shot 'runner'
(Get-CimInstance Win32_OperatingSystem).Caption | Tee-Object out\log.txt
$cfg = "$env:APPDATA\rust-explorer"; New-Item -ItemType Directory -Force $cfg | Out-Null
foreach ($v in 'tree','final') {
  Set-Content "$cfg\nav-tree-follow" 1
  Start-Process "bin\$v.exe" 'C:\Projects\WinRust\plugins\rust-explorer'; Start-Sleep 8; $w = @(Get-Process $v | ? MainWindowTitle)[0].MainWindowHandle
  Get-Process | ? MainWindowTitle | % { "$($_.Name) $($_.MainWindowTitle)" } | Add-Content out\log.txt
  [void][U]::MoveWindow($w, 10, 10, 1000, 720, $true); [void][U]::SetForegroundWindow($w); Start-Sleep 3; Shot "tree-$v"
  Get-Process $v -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1; Remove-Item "$cfg\nav-tree-follow"
}
taskkill /f /im explorer.exe; Start-Sleep 2
foreach ($v in 'main','fix','final') {
  Start-Process "bin\$v.exe" '--desktop --desktop-session-user'; Start-Sleep 55
  Shot "desk-$v-before"; "$v before: $(Layered)" | Add-Content out\log.txt
  $q = Start-Process bin\probe.exe -PassThru -NoNewWindow -RedirectStandardOutput "out\probe-$v.txt" -RedirectStandardError "out\probe-$v.err"; Start-Sleep 12
  Shot "desk-$v-live"; "$v live: $(Layered)" | Add-Content out\log.txt
  $q.WaitForExit(); Start-Sleep 5; Shot "desk-$v-after"; "$v after: $(Layered)" | Add-Content out\log.txt
  Get-Process $v -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
}
