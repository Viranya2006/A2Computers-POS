[Setup]
AppName=A2 Computer Systems
AppVersion=1.0.0
AppPublisher=A2 Computer Solutions
AppPublisherURL=
AppSupportURL=
AppUpdatesURL=
DefaultDirName={autopf}\A2 Computer Systems
DefaultGroupName=A2 Computer Systems
AllowNoIcons=yes
LicenseFile=
OutputDir=installer
OutputBaseFilename=A2ComputerSystems_Setup
SetupIconFile=
Compression=lzma
SolidCompression=yes
WizardStyle=modern
PrivilegesRequired=admin

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "quicklaunchicon"; Description: "{cm:CreateQuickLaunchIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked; OnlyBelowVersion: 6.1; Check: not IsAdminInstallMode

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\A2 Computer Systems"; Filename: "{app}\a2_computer_systems.exe"
Name: "{group}\{cm:UninstallProgram,A2 Computer Systems}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\A2 Computer Systems"; Filename: "{app}\a2_computer_systems.exe"; Tasks: desktopicon
Name: "{userappdata}\Microsoft\Internet Explorer\Quick Launch\A2 Computer Systems"; Filename: "{app}\a2_computer_systems.exe"; Tasks: quicklaunchicon

[Run]
Filename: "{app}\a2_computer_systems.exe"; Description: "{cm:LaunchProgram,A2 Computer Systems}"; Flags: nowait postinstall skipifsilent

