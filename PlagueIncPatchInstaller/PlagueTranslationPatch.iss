#define PatchVersion "1.23.0.12"

[Setup]
AppId={{CBE77F88-A8FA-4C33-8B38-3E4986B7C246}
AppName=Plague Inc. Evolved čeština {#PatchVersion}
AppVerName=Plague Inc. Evolved čeština {#PatchVersion}
AppVersion={#PatchVersion}
AppPublisher=Radim Nyč
AppPublisherURL=https://lokalizace.net/localizations/plague-inc
AppSupportURL=https://discord.com/invite/uPV75J9
AppUpdatesURL=https://lokalizace.net/localizations/plague-inc

DefaultDirName={code:GetDefaultGameDir}
AppendDefaultDirName=no
UsePreviousAppDir=no
DisableProgramGroupPage=yes
DirExistsWarning=no

OutputDir=Output
OutputBaseFilename=Plague Inc. Evolved čeština {#PatchVersion}

Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
Uninstallable=no
WizardStyle=modern
SetupLogging=yes

VersionInfoCompany=Radim Nyč
VersionInfoDescription=Plague Inc. Evolved čeština {#PatchVersion}
VersionInfoProductName=Plague Inc. Evolved čeština {#PatchVersion}
VersionInfoProductVersion={#PatchVersion}

[Languages]
Name: "czech"; MessagesFile: "compiler:Languages\Czech.isl"

[Files]
Source: "sharedassets0.assets"; \
  DestDir: "{app}\PlagueIncEvolved_Data"; \
  DestName: "sharedassets0.assets"; \
  Flags: ignoreversion

[Code]
const
  SteamAppId = '246620';
  AssetRelPath = 'PlagueIncEvolved_Data\sharedassets0.assets';

var
  CachedGameDir: string;

function NormalizePath(Path: string): string;
begin
  Result := Path;
  StringChangeEx(Result, '/', '\', True);
  StringChangeEx(Result, '\\', '\', True);
end;

function VdfLineValue(Line: string): string;
var
  P1, P2, P3, P4: Integer;
  Rest: string;
begin
  Result := '';
  Line := Trim(Line);

  P1 := Pos('"', Line);
  if P1 = 0 then Exit;

  Rest := Copy(Line, P1 + 1, Length(Line));
  P2 := Pos('"', Rest);
  if P2 = 0 then Exit;

  Rest := Copy(Rest, P2 + 1, Length(Rest));
  P3 := Pos('"', Rest);
  if P3 = 0 then Exit;

  Rest := Copy(Rest, P3 + 1, Length(Rest));
  P4 := Pos('"', Rest);
  if P4 = 0 then Exit;

  Result := NormalizePath(Copy(Rest, 1, P4 - 1));
end;

function ReadVdfValueFromFile(FileName: string; Key: string): string;
var
  Lines: TArrayOfString;
  I: Integer;
  Line: string;
begin
  Result := '';

  if not LoadStringsFromFile(FileName, Lines) then Exit;

  for I := 0 to GetArrayLength(Lines) - 1 do
  begin
    Line := Trim(Lines[I]);

    if Pos('"' + Key + '"', Line) = 1 then
    begin
      Result := VdfLineValue(Line);
      Exit;
    end;
  end;
end;

function GetSteamPath(var SteamPath: string): Boolean;
begin
  Result :=
    RegQueryStringValue(HKEY_CURRENT_USER, 'Software\Valve\Steam', 'SteamPath', SteamPath) or
    RegQueryStringValue(HKEY_LOCAL_MACHINE, 'SOFTWARE\Valve\Steam', 'InstallPath', SteamPath) or
    RegQueryStringValue(HKEY_LOCAL_MACHINE, 'SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath', SteamPath);

  if Result then
    SteamPath := NormalizePath(SteamPath);
end;

function TryLibraryForGame(LibraryRoot: string; var GameDir: string): Boolean;
var
  ManifestPath: string;
  InstallDir: string;
begin
  Result := False;
  LibraryRoot := NormalizePath(LibraryRoot);

  ManifestPath := AddBackslash(LibraryRoot) + 'steamapps\appmanifest_' + SteamAppId + '.acf';

  if not FileExists(ManifestPath) then Exit;

  InstallDir := ReadVdfValueFromFile(ManifestPath, 'installdir');
  if InstallDir = '' then Exit;

  GameDir := AddBackslash(LibraryRoot) + 'steamapps\common\' + InstallDir;

  Result :=
    DirExists(GameDir) and
    FileExists(AddBackslash(GameDir) + AssetRelPath);
end;

function FindGameDir: string;
var
  SteamPath: string;
  LibraryFile: string;
  Lines: TArrayOfString;
  I: Integer;
  CandidateRoot: string;
  CandidateGameDir: string;
begin
  Result := '';

  if not GetSteamPath(SteamPath) then Exit;

  if TryLibraryForGame(SteamPath, CandidateGameDir) then
  begin
    Result := CandidateGameDir;
    Exit;
  end;

  LibraryFile := AddBackslash(SteamPath) + 'steamapps\libraryfolders.vdf';

  if not LoadStringsFromFile(LibraryFile, Lines) then Exit;

  for I := 0 to GetArrayLength(Lines) - 1 do
  begin
    CandidateRoot := VdfLineValue(Lines[I]);

    if CandidateRoot <> '' then
    begin
      if DirExists(AddBackslash(CandidateRoot) + 'steamapps') then
      begin
        if TryLibraryForGame(CandidateRoot, CandidateGameDir) then
        begin
          Result := CandidateGameDir;
          Exit;
        end;
      end;
    end;
  end;
end;

function GetDefaultGameDir(Param: string): string;
begin
  if CachedGameDir = '' then
    CachedGameDir := FindGameDir;

  if CachedGameDir <> '' then
    Result := CachedGameDir
  else
    Result := ExpandConstant('{autopf}\Steam\steamapps\common\PlagueIncEvolved');
end;

function GetAssetPathFromDir(GameDir: string): string;
begin
  Result := AddBackslash(GameDir) + AssetRelPath;
end;

function TargetDirLooksValid(GameDir: string): Boolean;
begin
  Result := FileExists(GetAssetPathFromDir(GameDir));
end;

function InvalidTargetMessage(GameDir: string): string;
begin
  Result :=
    'Vybraná složka nevypadá jako instalační složka hry Plague Inc. Evolved.' + #13#10#13#10 +
    'Instalátor očekává tento soubor:' + #13#10 +
    GetAssetPathFromDir(GameDir) + #13#10#13#10 +
    'Vyberte hlavní složku hry (PlagueInc).';
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;

  if CurPageID = wpSelectDir then
  begin
    if not TargetDirLooksValid(WizardDirValue) then
    begin
      MsgBox(InvalidTargetMessage(WizardDirValue), mbError, MB_OK);
      Result := False;
      Exit;
    end;
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): string;
begin
  Result := '';

  if not TargetDirLooksValid(ExpandConstant('{app}')) then
  begin
    Result := InvalidTargetMessage(ExpandConstant('{app}'));
    Exit;
  end;
end;