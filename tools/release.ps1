# PowerShell 7. Run from an x64 Developer PowerShell with a Windows SDK.
param(
 [Parameter(Mandatory)][string]$CrtDirectory,
 [string]$Compiler='ISCC.exe',
 [switch]$Ninja, [switch]$Offline,
 [string]$SigningThumbprint,
 [string]$TimestampUrl='https://timestamp.digicert.com'
)
$ErrorActionPreference='Stop'
$root=(Resolve-Path "$PSScriptRoot\..").Path
$crt=(Resolve-Path $CrtDirectory).Path
if(!(Test-Path "$crt\msvcp140.dll") -or !(Test-Path "$crt\vcruntime140_1.dll")){throw 'Specify the Microsoft.VC143.CRT x64 redistributable directory.'}
function Assert-TactoraSuccess([string]$name){
 if($LASTEXITCODE -ne 0){throw "$name failed ($LASTEXITCODE)"}
}
Push-Location $root
try {
 $pubOptions=if($Offline){@("--offline")}else{@()}
 flutter pub get --enforce-lockfile @pubOptions
 Assert-TactoraSuccess 'Dependency resolution'
 flutter analyze --no-pub
 Assert-TactoraSuccess 'Analysis'
 flutter test --no-pub
 Assert-TactoraSuccess 'Tests'
 flutter build windows --release --no-pub
 if($LASTEXITCODE -ne 0 -and $Ninja){
   $cfg='windows\flutter\ephemeral\generated_config.cmake'
   if(!(Test-Path $cfg) -or !(Select-String -Path $cfg -Pattern 'FLUTTER_TARGET=lib[\\/]+main\.dart')){
     throw 'Flutter did not generate the Windows configuration for lib/main.dart'
   }
   $bundle="$root\build\standalone"
   cmake.exe -S windows -B build\windows-ninja -G Ninja -DCMAKE_BUILD_TYPE=Release "-DCMAKE_INSTALL_PREFIX=$bundle" "-DCMAKE_CXX_COMPILER=cl.exe"
   Assert-TactoraSuccess 'Configure'
   cmake.exe --build build\windows-ninja --target flutter_assemble
   Assert-TactoraSuccess 'Flutter release assembly'
   cmake.exe --build build\windows-ninja --target install
   Assert-TactoraSuccess 'Windows release runner'
 }else{
   Assert-TactoraSuccess 'Windows release'
   $bundle="$root\build\windows\x64\runner\Release"
 }
 if(!(Test-Path "$bundle\data\app.so")){throw 'Missing AOT application'}
 Copy-Item "$crt\*.dll" -Destination $bundle
 $dest=New-Item -ItemType Directory -Force "$root\dist"
 $sign=@()
 if($SigningThumbprint){
   if($SigningThumbprint -notmatch '^[a-fA-F0-9]{40}$' -or $TimestampUrl -notmatch '^https://[A-Za-z0-9./_-]+$'){throw 'Invalid timestamp URL or certificate thumbprint'}
   signtool.exe sign /sha1 $SigningThumbprint /fd SHA256 /tr $TimestampUrl /td SHA256 "$bundle\TACTORA.exe"
   Assert-TactoraSuccess 'Application signature'
   $sign=@('/DSignedBuild',("/Sreleasecert=signtool.exe sign /sha1 $SigningThumbprint /fd SHA256 /tr $TimestampUrl /td SHA256 "+'$f'))
 }
 & $Compiler "/DBundle=$bundle" "/DDest=$dest" @sign installer\TACTORA.iss
 Assert-TactoraSuccess 'Inno Setup'
 if($SigningThumbprint){
   foreach($file in @("$bundle\TACTORA.exe","$dest\TACTORA_Setup_x64.exe")){
     signtool.exe verify /pa /all $file
     Assert-TactoraSuccess 'Authenticode verification'
   }
 }
 $portable=New-Item -ItemType Directory -Path "$root\build\portable-$([guid]::NewGuid())"
 Copy-Item "$bundle\TACTORA.exe","$bundle\*.dll","$bundle\data",licenses,LICENSE,DEPENDENCIES.md,PRIVACY_POLICY.md,README_AR.md,README_EN.md -Destination $portable -Recurse
 if(Test-Path "$bundle\native_assets.json"){Copy-Item "$bundle\native_assets.json" $portable}
 New-Item -ItemType File "$portable\portable.flag" | Out-Null
 [IO.Compression.ZipFile]::CreateFromDirectory($portable.FullName,"$portable.zip")
 Copy-Item "$portable.zip" "$dest\TACTORA_Portable_x64.zip" -Force
 python tools\package_source.py "$dest"
 Assert-TactoraSuccess 'Source packaging'
 Get-ChildItem $dest -File | Where-Object Name -ne 'SHA256SUMS.txt' | Sort-Object Name | ForEach-Object {
  (Get-FileHash -LiteralPath $_.FullName).Hash.ToLowerInvariant()+'  '+$_.Name
 } | Set-Content "$dest\SHA256SUMS.txt" -Encoding ascii
} finally { Pop-Location }


