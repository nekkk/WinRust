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
[DllImport("user32.dll")] public static extern int GetWindowLongW(IntPtr h,int i);
[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfoW(uint a,uint b,string c,uint d);
[DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr h,uint c);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h,System.Text.StringBuilder s,int n);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out R r); public struct R { public int l,t,r,b; } }
"@
[void][U]::SetProcessDPIAware()
New-Item -ItemType Directory -Force out | Out-Null
function Shot($n) { $b = [Windows.Forms.SystemInformation]::VirtualScreen; $i = New-Object Drawing.Bitmap $b.Width, $b.Height; [Drawing.Graphics]::FromImage($i).CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size); $i.Save("$pwd\out\$n.png") }
function Click($x, $y) { [void][U]::SetCursorPos($x, $y); Start-Sleep -m 300; [U]::mouse_event(2,0,0,0,[UIntPtr]::Zero); [U]::mouse_event(4,0,0,0,[UIntPtr]::Zero); Start-Sleep 2 }
function Layered { $p = [U]::FindWindowW('Progman','rs-desktop'); $o = @(); $c = [U]::GetWindow($p, 5); while ($c -ne [IntPtr]::Zero) { $b = New-Object Text.StringBuilder 64; [void][U]::GetClassNameW($c, $b, 64); $r = New-Object U+R; [void][U]::GetWindowRect($c, [ref]$r); $o += "   $b vis=$([U]::IsWindowVisible($c)) ex=$('{0:x}' -f [U]::GetWindowLongW($c,-20)) $($r.l),$($r.t),$($r.r),$($r.b)"; $c = [U]::GetWindow($c, 2) }; "`n" + ($o -join "`n") }
New-Item -ItemType Directory -Force "$env:ProgramData\WinRust" | Out-Null; Set-Content "$env:ProgramData\WinRust\lang.txt" 'en' -NoNewline
foreach ($d in 'Projects\WinRust\common\src','Projects\WinRust\plugins\rust-explorer\src\ui','Projects\WinRust\plugins\rust-explorer\src\listing','Projects\WinRust\plugins\topbar','Projects\WinRust\docs','Projects\frame-rust\crates\ui','Projects\Notes') { New-Item -ItemType Directory -Force "C:\$d" | Out-Null }
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' AutoRestartShell 0
Start-Transcript out\t.txt | Out-Null; Get-Process WindowsTerminal -ErrorAction SilentlyContinue | % { $_.MainWindowHandle } | % { [void][U]::MoveWindow($_, 1000, 700, 300, 200, $true) }; Shot 'runner'
(Get-CimInstance Win32_OperatingSystem).Caption | Tee-Object out\log.txt
$cfg = "$env:APPDATA\rust-explorer"; New-Item -ItemType Directory -Force $cfg | Out-Null

$bmp = New-Object Drawing.Bitmap 1024, 768; $g = [Drawing.Graphics]::FromImage($bmp); $g.Clear([Drawing.Color]::FromArgb(130, 60, 90)); $g.DrawString('STATIC WALLPAPER', (New-Object Drawing.Font 'Segoe UI', 40), [Drawing.Brushes]::White, 250, 350); $bmp.Save('C:\wall.bmp', [Drawing.Imaging.ImageFormat]::Bmp)
Set-ItemProperty 'HKCU:\Control Panel\Desktop' WallpaperStyle 2; "spi $([U]::SystemParametersInfoW(20, 0, 'C:\wall.bmp', 3))" | Add-Content out\log.txt
taskkill /f /im explorer.exe; Start-Sleep 2
foreach ($v in 'main','fix','final') {
  Start-Process "bin\$v.exe" '--desktop --desktop-session-user'; Start-Sleep 55
  Shot "desk-$v-before"; "$v before: $(Layered)" | Add-Content out\log.txt
  $q = Start-Process bin\probe.exe -PassThru -NoNewWindow -RedirectStandardOutput "out\probe-$v.txt" -RedirectStandardError "out\probe-$v.err"; Start-Sleep 2; Shot "desk-$v-live2s"; Start-Sleep 10
  Shot "desk-$v-live"; "$v live: $(Layered)" | Add-Content out\log.txt
  foreach ($n in 1..2) { [void][U]::SetCursorPos(500, 300) }
  $q.WaitForExit(); Start-Sleep 6; Shot "desk-$v-after"; "$v after: $(Layered)" | Add-Content out\log.txt
  Get-Process $v -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2
}
