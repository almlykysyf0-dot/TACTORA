#ifndef Bundle
#define Bundle "..\build\windows\x64\runner\Release"
#endif
#ifndef Dest
#define Dest "..\dist"
#endif
[Setup]
AppId={{E550BF3E-AFC6-42B3-BD60-B1326043F65A}
AppName=TACTORA
AppVersion=0.9.3
VersionInfoVersion=0.9.3.4
AppPublisher=TACTORA
AppCopyright=Copyright (C) 2026 TACTORA. All rights reserved.
VersionInfoCompany=TACTORA
VersionInfoCopyright=Copyright (C) 2026 TACTORA. All rights reserved.
DefaultDirName={localappdata}\Programs\TACTORA
DefaultGroupName=TACTORA
DisableProgramGroupPage=yes
DisableDirPage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.19045
AppMutex=Local\TACTORA.Edge.Control.v1
UninstallDisplayIcon={app}\TACTORA.exe
SetupIconFile=..\assets\tactora.ico
OutputDir={#Dest}
OutputBaseFilename=TACTORA_Setup_x64
Compression=lzma2/normal
SolidCompression=yes
WizardStyle=modern
CloseApplications=no
SetupLogging=no
UsePreviousTasks=yes
#ifdef SignedBuild
SignTool=releasecert
SignedUninstaller=yes
#endif
[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"
[CustomMessages]
english.StartHidden=Start TACTORA in the background when I sign in
arabic.StartHidden=تشغيل تاكتورا في الخلفية عند تسجيل الدخول
english.RemoveSettings=Delete TACTORA settings and profiles on this PC?
arabic.RemoveSettings=هل تريد حذف إعدادات تاكتورا والملفات الشخصية على هذا الجهاز؟
[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked
Name: "startup"; Description: "{cm:StartHidden}"; Flags: unchecked
[Files]
Source: "{#Bundle}\\native_assets.json"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "{#Bundle}\TACTORA.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Bundle}\*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Bundle}\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\PRIVACY_POLICY.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\DEPENDENCIES.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\licenses\*.txt"; DestDir: "{app}\licenses"; Flags: ignoreversion
[Icons]
Name: "{autoprograms}\TACTORA"; Filename: "{app}\TACTORA.exe"; WorkingDir: "{app}"
Name: "{autodesktop}\TACTORA"; Filename: "{app}\TACTORA.exe"; WorkingDir: "{app}"; Tasks: desktopicon
[Run]
Filename: "{app}\TACTORA.exe"; Description: "{cm:LaunchProgram,TACTORA}"; Flags: nowait postinstall skipifsilent
[Code]
const
  RunPath = 'Software\Microsoft\Windows\CurrentVersion\Run';

function StartupValue(): String;
begin
  Result := '"' + ExpandConstant('{app}\TACTORA.exe') + '" --background';
end;

procedure RemoveOwnedStartup();
var S: String;
begin
  if RegQueryStringValue(HKCU, RunPath, 'TACTORA', S) and
     (CompareText(S, StartupValue()) = 0) then
    RegDeleteValue(HKCU, RunPath, 'TACTORA');
end;

procedure InitializeWizard();
var S: String;
begin
  if RegQueryStringValue(HKCU, RunPath, 'TACTORA', S) and
     (CompareText(S, '"' + WizardDirValue() + '\TACTORA.exe" --background') = 0) then
    WizardSelectTasks('startup')
  else if not WizardSilent then
    WizardSelectTasks('!startup');
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then begin
    if WizardIsTaskSelected('startup') then
      RegWriteStringValue(HKCU, RunPath, 'TACTORA', StartupValue())
    else
      RemoveOwnedStartup();
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var Dir: String;
begin
  if CurUninstallStep = usUninstall then begin
    RemoveOwnedStartup();
    Dir := ExpandConstant('{localappdata}\TACTORA');
    if DirExists(Dir) and not UninstallSilent then
      if MsgBox(ExpandConstant('{cm:RemoveSettings}'), mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES then begin
        DeleteFile(Dir + '\settings.json');
        DeleteFile(Dir + '\settings.json.new');
        DeleteFile(Dir + '\settings.json.bak');
        RemoveDir(Dir);
      end;
  end;
end;


