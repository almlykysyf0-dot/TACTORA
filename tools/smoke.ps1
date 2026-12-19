param([Parameter(Mandatory)][string]$Exe,[int]$Seconds=15)
$ErrorActionPreference='Stop'
$exePath=(Resolve-Path $Exe).Path
if(Get-Process TACTORA -ErrorAction SilentlyContinue){throw 'Quit other instances first'}
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class TactoraCheck {
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string name,string title);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint id,IntPtr a,IntPtr b);
}
"@
$clock=[Diagnostics.Stopwatch]::StartNew()
$process=Start-Process -FilePath $exePath -ArgumentList '--background' -PassThru -WindowStyle Hidden
try {
 do {
   if($process.HasExited){throw "Startup failed $($process.ExitCode)"}
   Start-Sleep -Milliseconds 15
   $window=[TactoraCheck]::FindWindow('TACTORA_EDGE_WINDOW','TACTORA')
 }while($window -eq [IntPtr]::Zero -and $clock.ElapsedMilliseconds -lt 15000)
 [uint32]$owner=0
 [void][TactoraCheck]::GetWindowThreadProcessId($window,[ref]$owner)
 if($window -eq [IntPtr]::Zero -or $owner -ne $process.Id){throw 'Window not found'}
 "Hidden HWND created in $($clock.ElapsedMilliseconds) ms"
 Start-Sleep -Seconds 3
 if([TactoraCheck]::IsWindowVisible($window)){throw 'Background window visible'}
 $second=Start-Process -FilePath $exePath -ArgumentList '--background' -PassThru -WindowStyle Hidden
 if(!$second.WaitForExit(5000) -or $second.ExitCode -ne 0){throw 'Single instance check failed'}
 "Second instance exited. Background instance count $(@(Get-Process TACTORA).Count)"
 $process.Refresh()
 $cpu=$process.TotalProcessorTime.TotalMilliseconds
 $time=$clock.ElapsedMilliseconds
 for($i=0;$i -le $Seconds;$i++){
  if($process.HasExited -or [TactoraCheck]::IsWindowVisible($window)){throw 'Lost hidden state'}
  $process.Refresh()
  if($i%5 -eq 0){"$i sec WS=$([math]::Round($process.WorkingSet64/1MB,2)) MiB Private=$([math]::Round($process.PrivateMemorySize64/1MB,2)) MiB handles=$($process.HandleCount)"}
  if($i -lt $Seconds){Start-Sleep -Seconds 1}
 }
 "CPU processor ms $($process.TotalProcessorTime.TotalMilliseconds-$cpu) per $($clock.ElapsedMilliseconds-$time) ms"
}finally{
 if(!$process.HasExited -and $window -and $owner -eq $process.Id){
 [void][TactoraCheck]::PostMessage($window,0x802C,0,0)
 if(!$process.WaitForExit(8000)){throw 'Shutdown timed out'}
 "Exit $($process.ExitCode)"
 if($process.ExitCode -ne 0){throw 'Abnormal exit'}
 }
}

