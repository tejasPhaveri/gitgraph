; Per-user setup program. It needs no administrator rights, so the app can update itself.
; Built by scripts/build-windows.ps1, which passes AppVersion and Stage.
[Setup]
AppId=DAL-gitgraph
AppName=DAL-gitgraph
AppVersion={#AppVersion}
AppPublisher=DevAccel Labs
DefaultDirName={localappdata}\Programs\DAL-gitgraph
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
DisableDirPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
SetupIconFile={#Stage}\DAL-gitgraph.ico
UninstallDisplayName=DAL-gitgraph
UninstallDisplayIcon={app}\DAL-gitgraph.ico
OutputDir={#Stage}
OutputBaseFilename=DAL-gitgraph-Windows-x64-Setup
CloseApplications=yes

[Files]
Source: "{#Stage}\DAL-gitgraph.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Stage}\DAL-gitgraph.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Stage}\Blood\*"; DestDir: "{app}\Blood"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\DAL-gitgraph"; Filename: "{app}\DAL-gitgraph.exe"; IconFilename: "{app}\DAL-gitgraph.ico"

[Run]
Filename: "{app}\DAL-gitgraph.exe"; Description: "Open DAL-gitgraph"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: files; Name: "{app}\DAL-gitgraph.exe.old"
Type: files; Name: "{app}\DAL-gitgraph.exe.new"
