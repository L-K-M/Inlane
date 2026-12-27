# Tests InlaneRunner.exe on Windows with stand-ins for games. No screen is needed, and nothing real is started or
# stopped: every stand-in has a name of its own. The folder of this script needs InlaneRunner.exe and fake_game.exe.
# -Screen runs the tests of the Start button instead. They send real keys to a window over the whole playfield, so
# they need the desktop of a cabinet that nobody uses for ten seconds.
param([string]$Dir,[switch]$Screen)
$cases=@{
 takeover={ param($r) Start-Sleep 2; Say $r 'takeover'; Hear $r 'took' 5; Same "$($r.Heard)" 'ready took' 'the menu that is replaced is not reported'; Gone $r.Menu; Start-Process $r.Menu 'window 20'; Hear $r "pinballx`there" 4 }
 ends={ param($r) Play $r "exe=$($r.Game)" 'args=window 3'; Hear $r 'starting' 2; Hear $r 'playing' 3; Hear $r "ended`t[23]`tended" 8 }
 closes={ param($r) Play $r "exe=$($r.Game)" 'args=window 50'; Hear $r 'playing' 5; Start-Sleep 1; Say $r 'close'; Hear $r 'closing' 1; Hear $r "ended`t\d`tleft" 4 }
 stubborn={ param($r) Play $r "exe=$($r.Game)" 'args=stubborn 50' 'polite=1500'; Hear $r 'playing' 5; $wait=[Diagnostics.Stopwatch]::StartNew(); Say $r 'close'; Hear $r "ended`t[01]`tleft" 7; Gone $r.Game ; if ($wait.Elapsed.TotalSeconds -lt 1) { throw 'runner did not wait for the game to close' } }
 patient={ param($r) Play $r "exe=$($r.Game)" 'args=window 5' 'own_exit=20000'; Hear $r 'playing' 5; $wait=[Diagnostics.Stopwatch]::StartNew(); Say $r 'close'; Hear $r "ended`t[01]`tleft" 8 ; if ($wait.Elapsed.TotalSeconds -lt 3) { throw 'runner did not wait for the game to close' } }
 other={ param($r) Play $r "exe=$($r.Game)" "args=start 2 `"$($r.Second)`"" "process=$(Split-Path -Leaf $r.Second)"; Hear $r 'playing' 8; Say $r 'close'; Hear $r "ended`t\d`tleft" 5; Gone $r.Second }
 cancel={ param($r) Play $r "exe=$($r.Game)" "args=start 30 `"$($r.Second)`"" "process=$(Split-Path -Leaf $r.Second)"; Hear $r 'starting' 3; Start-Sleep 1; Say $r 'close'; Hear $r 'closing' 1; Hear $r "ended`t0`tleft" 25; Gone $r.Game; Gone $r.Second }
 late={ param($r) Play $r "exe=$($r.Game)" "args=start 3 `"$($r.Second)`"" "process=$(Split-Path -Leaf $r.Second)"; Start-Sleep 5; Say $r 'close'; Hear $r "ended`t\d`tleft" 6; Gone $r.Second }
 missing={ param($r) Play $r 'exe=C:\none\none.exe'; Hear $r "ended`t0`tmissing \d" 5; Play $r "exe=$($r.Game)" 'args=window 1'; Hear $r "ended`t[01]`tended" 8 }
 early={ param($r) Play $r "exe=$($r.Game)" 'args=exit 1'; Hear $r "ended`t0`tearly" 6 }
 startup_timeout={ param($r) Play $r "exe=$($r.Game)" 'args=exit 30' 'startup=1000' 'own_exit=100' 'polite=500'; Hear $r 'starting' 2; Hear $r 'closing' 4; Hear $r "ended`t0`tnever" 5; Gone $r.Game }
 leftover={ param($r) Play $r "exe=$($r.Game)" "args=leave 1 `"$($r.Second)`""; Hear $r "ended`t[01]`tended" 9; Gone $r.Second }
 around={ param($r) $a="$($r.Dir)\before.txt"; $b="$($r.Dir)\after.txt"; Remove-Item $a,$b -EA SilentlyContinue
   Play $r "exe=$($r.Game)" 'args=window 2' "before_exe=$($r.Second)" "before_args=write 1 `"$a`"" 'before_wait=1' 'before_hide=1' "after_exe=$($r.Second)" "after_args=write 1 `"$b`"" 'after_wait=1'
   Hear $r 'playing' 6; Same (Test-Path $a) $true 'the command before is done'; Same (Test-Path $b) $false 'the command after is not'; Hear $r "ended`t\d`tended" 8; Same (Test-Path $b) $true 'and now it is' }
 crash={ param($r) $r.P.StandardInput.Close(); Same $r.P.WaitForExit(8000) $true 'the runner ends'; Same @(Get-Process -Name $r.MenuName -EA SilentlyContinue).Count 1 'the other menu opens' }
 crash_in_game={ param($r) Play $r "exe=$($r.Game)" 'args=window 3'; Hear $r 'playing' 5; $r.P.StandardInput.Close(); Same @(Get-Process -Name $r.MenuName -EA SilentlyContinue).Count 0 'not under a game'; Same $r.P.WaitForExit(15000) $true 'the runner ends'; Same @(Get-Process -Name $r.MenuName -EA SilentlyContinue).Count 1 'the other menu opens after the game' }
 bye={ param($r) Say $r 'bye'; Same $r.P.WaitForExit(6000) $true 'the runner ends'; Same @(Get-Process -Name $r.MenuName -EA SilentlyContinue).Count 1 'the other menu is open' }
 leave={ param($r) Say $r 'pinballx'; Hear $r "pinballx`tready" 8; Say $r 'bye'; Same $r.P.WaitForExit(6000) $true 'the runner ends'; Same @(Get-Process -Name $r.MenuName -EA SilentlyContinue).Count 1 'one other menu' }
 starter={ param($r) Play $r "exe=$($r.Game)" "args=start 0 `"$($r.Second)`""; Hear $r 'playing' 5; Start-Sleep 2; Say $r 'close'; Hear $r "ended`t[23]`tleft" 5; Gone $r.Second }
 again={ param($r) $n=Split-Path -Leaf $r.Second; Start-Process $r.Second 'exit 2'; Play $r "exe=$($r.Game)" "args=start 4 `"$($r.Second)`"" "process=$n"; Hear $r 'playing' 10; Say $r 'close'; Hear $r "ended`t\d`tleft" 5 }
 restart={ param($r) Play $r "exe=$($r.Game)" 'args=window 40'; Hear $r 'playing' 5; Start-Process $r.Menu 'window 20'; Hear $r 'closing' 4; Hear $r "ended`t\d`tleft" 5; Hear $r "pinballx`there" 3; Say $r 'bye'; Same $r.P.WaitForExit(6000) $true 'the runner ends' }
 walk={ param($r) Play $r "exe=$($r.Game)" 'args=window 5' 'keys=1500 0 1000 0'; Hear $r 'starting' 3; $t=Get-Date; Hear $r 'playing' 8; Same (((Get-Date)-$t).TotalSeconds -gt 2) $true 'playing starts after the walk'; Hear $r "ended`t\d`tended" 8 }
 arrives={ param($r) $n=Split-Path -Leaf $r.Second; Play $r "exe=$($r.Game)" 'args=exit 0' "process=$n"; Hear $r 'starting' 3; Say $r 'close'; Hear $r "ended`t0`tleft" 24; Start-Process $r.Second 'window 30'; Start-Sleep 3; Gone $r.Second }
 slow={ param($r) Play $r "exe=$($r.Game)" "args=slow 3 `"$($r.Second)`""; Hear $r 'playing' 8; Say $r 'close'; Hear $r "ended`t\d`tleft" 5; Gone $r.Second }
 queue={ param($r) Play $r "exe=$($r.Game)" 'args=window 3'; Hear $r 'playing' 5; Say $r 'bye'; Hear $r "ended`t[23]`tended" 6; Same $r.P.WaitForExit(6000) $true 'a word said during a game is heard after it' }
 here={ param($r) Start-Process $r.Menu 'window 20'; Hear $r "pinballx`there" 4 }
}
# Like Inlane, these tests name the window in front, so that the runner puts the game before it.
if($Screen){ Add-Type 'using System;using System.Runtime.InteropServices;public class Front{[DllImport("user32.dll")]public static extern IntPtr GetForegroundWindow();[DllImport("user32.dll")]static extern uint GetWindowThreadProcessId(IntPtr h,out uint p);public static string Name(){uint p;GetWindowThreadProcessId(GetForegroundWindow(),out p);return System.Diagnostics.Process.GetProcessById((int)p).ProcessName;}}' }
$on_screen=[ordered]@{
 start={ param($r) Say $r "windows`t$([Front]::GetForegroundWindow())`t0"; $k="$($r.Dir)\keys.txt"; Play $r "exe=$($r.Game)" "args=keys 30 `"$k`""; Hear $r 'playing' 5; Start-Sleep 1; Same $([Front]::Name()) ([IO.Path]::GetFileNameWithoutExtension($r.Game)) 'the game is in front'; foreach($i in 1,2){ Say $r 'start'; Start-Sleep -Milliseconds 400 }; Same (Get-Content $k) '+49-49+49-49' 'two presses'; Say $r 'close'; Hear $r "ended`t\d`tleft" 4 }
 start_enter={ param($r) Say $r "windows`t$([Front]::GetForegroundWindow())`t0"; $k="$($r.Dir)\keys.txt"; Play $r "exe=$($r.Game)" "args=keys 30 `"$k`"" 'start=13'; Hear $r 'playing' 5; Start-Sleep 1; Same $([Front]::Name()) ([IO.Path]::GetFileNameWithoutExtension($r.Game)) 'the game is in front'; Say $r 'start'; Start-Sleep -Milliseconds 400; Same (Get-Content $k) '+13-13' 'another key'; Say $r 'close'; Hear $r "ended`t\d`tleft" 4 }
 start_known={ param($r) Say $r "windows`t$([Front]::GetForegroundWindow())`t0"; $k="$($r.Dir)\keys.txt"; [IO.File]::AppendAllText($r.Game,'VirtuaPin Controller'); Play $r "exe=$($r.Game)" "args=keys 30 `"$k`""; Hear $r 'playing' 5; Start-Sleep 1; Same $([Front]::Name()) ([IO.Path]::GetFileNameWithoutExtension($r.Game)) 'the game is in front'; Say $r 'start'; Start-Sleep -Milliseconds 400; Same "$(Get-Content $k)" '' 'no key for a program that knows the controller'; Say $r 'close'; Hear $r "ended`t\d`tleft" 4 }
}
if($Screen){ $cases=$on_screen }
$tools={
 function Say($r,$line){ $r.P.StandardInput.Write($line+"`n"); $r.P.StandardInput.Flush() }
 function Play($r){ Say $r ("play`t"+($args -join "`t")) }
 function Same($got,$wanted,$what){ if("$got" -ne "$wanted"){ "FAIL ${name}: $what (got $got, wanted $wanted)" } }
 function Gone($path){ Same @(Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($path)) -EA SilentlyContinue).Count 0 "$(Split-Path -Leaf $path) is gone" }
 function Hear($r,$wanted,$seconds){
  $end=(Get-Date).AddSeconds($seconds)
  while((Get-Date) -lt $end){
   if(-not $r.Next){ $r.Next=$r.P.StandardOutput.ReadLineAsync() }
   if($r.Next.Wait(100)){ $line=$r.Next.Result; $r.Next=$null; if($null -eq $line){ break }; [void]$r.Heard.Add($line); if($line -match "^$wanted`$"){ return } } }
  "FAIL ${name}: no '$wanted' in $seconds s, heard: $($r.Heard -join ' | ')" }
}
$jobs=foreach($name in $cases.Keys){
 $d="$Dir\$name"; New-Item -ItemType Directory -Force $d | Out-Null
 Copy-Item "$Dir\InlaneRunner.exe" "$d\Runner.exe"
 foreach($n in 'menu','game','second'){ Copy-Item "$Dir\fake_game.exe" "$d\il_${name}_$n.exe" }
 $ps=[PowerShell]::Create(); [void]$ps.AddScript({ param($name,$d,$tools,$case)
  . ([scriptblock]::Create($tools))
  if($name -eq 'takeover'){ Start-Process "$d\il_${name}_menu.exe" 'window 60'; Start-Sleep 1 }
  $i=New-Object Diagnostics.ProcessStartInfo "$d\Runner.exe","`"$d\il_${name}_menu.exe`""
  $i.UseShellExecute=$false; $i.RedirectStandardInput=$true; $i.RedirectStandardOutput=$true; $i.CreateNoWindow=$true
  $r=@{P=[Diagnostics.Process]::Start($i);Menu="$d\il_${name}_menu.exe";MenuName="il_${name}_menu";Game="$d\il_${name}_game.exe";Second="$d\il_${name}_second.exe";Dir=$d;Next=$null;Heard=New-Object Collections.ArrayList}
  $r.P.StandardInput.AutoFlush=$true
  Hear $r 'ready' 8
  . ([scriptblock]::Create($case)) $r
  if(-not $r.P.HasExited){ $r.P.Kill() }
  Get-Process -Name "il_${name}_*" -EA SilentlyContinue | Stop-Process -Force
  "done $name"
 }).AddArgument($name).AddArgument($d).AddArgument($tools.ToString()).AddArgument($cases[$name].ToString())
 $job=@{Name=$name;Ps=$ps;Wait=$ps.BeginInvoke()}
 if($Screen){ [void]$job.Wait.AsyncWaitHandle.WaitOne(20000) }  # only one window can have the keys
 $job
}
foreach($j in $jobs){ if($j.Wait.AsyncWaitHandle.WaitOne(60000)){ $j.Ps.EndInvoke($j.Wait); $j.Ps.Streams.Error | % { "FAIL $($j.Name): $_" } }else{ "FAIL $($j.Name): too slow" } }
