param([Parameter(Mandatory)][string]$Setup,[Parameter(Mandatory)][string]$Scratch)
$ErrorActionPreference='Stop'
$setupPath=(Resolve-Path $Setup).Path
$work=(Resolve-Path $Scratch).Path
$dir=Join-Path $work 'fresh install'
$runPath='HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$removeKey='HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{E550BF3E-AFC6-42B3-BD60-B1326043F65A}_is1'
$shortcut=Join-Path ([Environment]::GetFolderPath('Programs')) 'TACTORA.lnk'
function Get-TactoraRunValue { (Get-ItemProperty -Path $runPath -ErrorAction SilentlyContinue).TACTORA }
if((Test-Path -LiteralPath $dir) -or (Test-Path $removeKey) -or (Test-Path $shortcut) -or (Get-TactoraRunValue) -or (Get-Process TACTORA -ErrorAction SilentlyContinue)){throw 'An existing install, process or shortcut must be isolated from the test.'}
function Invoke-TactoraSetup([string]$File,[string]$Options){
 $process=Start-Process -FilePath $File -ArgumentList "/VERYSILENT /SUPPRESSMSGBOXES /NORESTART $Options" -PassThru -Wait -WindowStyle Hidden
 if($process.ExitCode -ne 0){throw "Installer returned $($process.ExitCode)"}
}
$uninstaller=Join-Path $dir 'unins000.exe'
$expected='"'+$dir+'\TACTORA.exe" --background'
try {
 Invoke-TactoraSetup $setupPath "/DIR=""$dir"" /TASKS=startup /LOG=""$work\install.log"""
 "Startup registered $((Get-TactoraRunValue) -eq $expected)   Shortcut $(Test-Path $shortcut)   ARP $(Test-Path $removeKey)"
 if((Get-TactoraRunValue) -ne $expected -or !(Test-Path $shortcut) -or !(Test-Path $removeKey)){throw 'Registration failure'}
 $exe=Join-Path $dir 'TACTORA.exe'
 $hash=(Get-FileHash $exe).Hash
 Invoke-TactoraSetup $setupPath "/DIR=""$dir"" /TASKS=startup /LOG=""$work\upgrade.log"""
 if($hash -ne (Get-FileHash $exe).Hash){throw 'Reinstall mismatch'}
 "Same-version reinstall hash verified"
 & "$PSScriptRoot\smoke.ps1" -Exe $exe -Seconds 10
}finally{
 if(Test-Path -LiteralPath $uninstaller){
  Invoke-TactoraSetup $uninstaller "/LOG=""$work\uninstall.log"""
  Start-Sleep -Seconds 2
 }
 "After removal: Run=$([bool](Get-TactoraRunValue)) Start=$(Test-Path $shortcut) ARP=$(Test-Path $removeKey) Directory=$(Test-Path -LiteralPath $dir)"
 if((Get-TactoraRunValue) -eq $expected -or (Test-Path $shortcut) -or (Test-Path $removeKey) -or (Test-Path -LiteralPath $dir)){throw 'Cleanup failed'}
}
