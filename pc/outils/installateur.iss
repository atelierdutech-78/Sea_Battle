; Installateur Windows : un seul fichier pour Intel, AMD (x64) et ARM (arm64). Compilé par paquet.py, avec Inno Setup 6.3 ou plus.
; ISCC reçoit : /DVERSION, /DX64 et /DARM64 (programmes), /DSORTIE (nom sans .exe), /O (dossier).

[Setup]
AppId={{6B0F6E0B-5D0C-4C1B-9B6E-5EABA771E064}
AppName=Sea Battle
AppVersion={#VERSION}
AppPublisher=Sea Battle
DefaultDirName={autopf}\Sea Battle
DisableProgramGroupPage=yes
; Pour l'utilisateur seulement, sans mot de passe ; il peut choisir « pour tous ».
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible or arm64
ArchitecturesInstallIn64BitMode=x64compatible or arm64
MinVersion=10.0
OutputBaseFilename={#SORTIE}
SetupIconFile=..\..\icons\windows\SeaBattle.ico
UninstallDisplayIcon={app}\Sea-Battle.exe
UninstallDisplayName=Sea Battle
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "pt"; MessagesFile: "compiler:Languages\Portuguese.isl"
Name: "it"; MessagesFile: "compiler:Languages\Italian.isl"

[Tasks]
Name: "bureau"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#ARM64}"; DestDir: "{app}"; DestName: "Sea-Battle.exe"; Check: IsArm64; Flags: ignoreversion
Source: "{#X64}"; DestDir: "{app}"; DestName: "Sea-Battle.exe"; Check: not IsArm64; Flags: ignoreversion
Source: "..\LISEZMOI.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Sea Battle"; Filename: "{app}\Sea-Battle.exe"
Name: "{autodesktop}\Sea Battle"; Filename: "{app}\Sea-Battle.exe"; Tasks: bureau

[Run]
Filename: "{app}\Sea-Battle.exe"; Description: "{cm:LaunchProgram,Sea Battle}"; Flags: nowait postinstall skipifsilent
