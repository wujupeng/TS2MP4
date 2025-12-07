#define MyAppName "TS2MP4"
#define MyAppVersion "1.1.1"
[Setup]
AppId={{4D8B4E0B-6B6A-4CF4-A6C8-TS2MP4-1.1.1}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
DefaultDirName={pf}\{#MyAppName}
DefaultGroupName={#MyAppName}
OutputDir=C:\Users\Hunter\Desktop\DEV\TS2MP4\dist
OutputBaseFilename=TS2MP4-Setup-v1.1.1
Compression=lzma
SolidCompression=yes
SetupIconFile=C:\Users\Hunter\Desktop\DEV\TS2MP4\ts2mp4-setup.ico
DisableWelcomePage=no
DisableDirPage=no
DisableProgramGroupPage=no
UninstallDisplayIcon=C:\Users\Hunter\Desktop\DEV\TS2MP4\ts2mp4-setup.ico

[Files]
Source: "C:\Users\Hunter\Desktop\DEV\TS2MP4\dist\TS2MP4-v1.1.1.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\TS2MP4"; Filename: "{app}\TS2MP4-v1.1.1.exe"; WorkingDir: "{app}"; IconFilename: "C:\Users\Hunter\Desktop\DEV\TS2MP4\ts2mp4.ico"
Name: "{group}\鍗歌浇 TS2MP4"; Filename: "{uninstallexe}"
Name: "{userdesktop}\TS2MP4"; Filename: "{app}\TS2MP4-v1.1.1.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "鍦ㄦ闈㈠垱寤哄揩鎹锋柟寮?; Flags: unchecked