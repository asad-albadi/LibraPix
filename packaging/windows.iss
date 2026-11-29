; Build with build-windows.ps1. No new Rust dependencies.
; https://jrsoftware.org/ishelp/topic_setup_privilegesrequired.htm
#if VER < EncodeVer(6,0,0,0) || VER >= EncodeVer(8,0,0,0)
  #error Inno Setup 6 or 7 is required
#endif
#ifndef AppVersion
  #error AppVersion is required
#endif
#ifndef AppBinary
  #error AppBinary is required
#endif
#ifndef PackageOutput
  #error PackageOutput is required
#endif

[Setup]
AppId={{DAE3974F-5274-4FF8-86D2-C4B7BA578E08}
AppName=LibraPix
AppVersion={#AppVersion}
AppPublisher=Asad Al Badi
AppPublisherURL=https://github.com/asad-albadi/LibraPix
DefaultDirName={localappdata}\Programs\LibraPix
DefaultGroupName=LibraPix
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#PackageOutput}
OutputBaseFilename=librapix-{#AppVersion}-windows-setup
SetupIconFile=..\assets\logo\index\icon.ico
UninstallDisplayIcon={app}\librapix-app.exe
LicenseFile=..\LICENSE
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=no
RestartApplications=no
DisableProgramGroupPage=yes

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#AppBinary}"; DestDir: "{app}"; DestName: "librapix-app.exe"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\LibraPix\LibraPix"; Filename: "{app}\librapix-app.exe"; WorkingDir: "{app}"
Name: "{userdesktop}\LibraPix"; Filename: "{app}\librapix-app.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\librapix-app.exe"; Description: "{cm:LaunchProgram,LibraPix}"; Flags: nowait postinstall skipifsilent
