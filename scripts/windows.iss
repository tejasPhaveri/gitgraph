; Per-user setup program. It needs no administrator rights, so the app can update itself.
; Built by scripts/build-windows.ps1, which passes AppVersion and Stage.
[Setup]
AppId=gitgraph
AppName=gitgraph
AppVersion={#AppVersion}
AppPublisher=Tejas Haveri
DefaultDirName={localappdata}\Programs\gitgraph
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
DisableDirPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupIconFile={#Stage}\gitgraph.ico
UninstallDisplayName=gitgraph
UninstallDisplayIcon={app}\gitgraph.ico
OutputDir={#Stage}
OutputBaseFilename=gitgraph-Windows-x64-Setup
CloseApplications=yes

[Files]
Source: "{#Stage}\gitgraph.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Stage}\gitgraph.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Stage}\Blood\*"; DestDir: "{app}\Blood"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\gitgraph"; Filename: "{app}\gitgraph.exe"; IconFilename: "{app}\gitgraph.ico"

[Run]
Filename: "{app}\gitgraph.exe"; Description: "Open gitgraph"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: files; Name: "{app}\gitgraph.exe.old"
Type: files; Name: "{app}\gitgraph.exe.new"
