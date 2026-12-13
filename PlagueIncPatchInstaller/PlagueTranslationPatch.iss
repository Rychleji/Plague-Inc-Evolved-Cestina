#define EnableLanguageSwitch

[Setup]
AppId={{CBE77F88-A8FA-4C33-8B38-3E4986B7C246}
AppName=Čeština pro Plague Inc: Evolved
AppVerName=Čeština {#TranslationVersion} pro Plague Inc: Evolved
AppVersion={#TranslationVersion}
AppPublisher=Radim Nyč
AppPublisherURL=https://lokalizace.net/localizations/plague-inc-evolved
AppSupportURL=https://discord.com/invite/uPV75J9
AppUpdatesURL=https://lokalizace.net/localizations/plague-inc-evolved

DefaultDirName={code:GetDefaultGameDir}
AppendDefaultDirName=no
UsePreviousAppDir=no
DisableProgramGroupPage=yes
DirExistsWarning=no

OutputDir=Output
OutputBaseFilename=Čeština Plague Inc Evolved {#TranslationVersion}

Compression=lzma2
SolidCompression=yes
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=commandline
Uninstallable=no
WizardStyle=modern
SetupLogging=yes
SetupMutex=PlagueIncEvolvedCzechInstaller
ArchitecturesAllowed=x64compatible
DisableDirPage=no
DisableWelcomePage=no

VersionInfoCompany=Radim Nyč
VersionInfoVersion={#TranslationVersion}
VersionInfoTextVersion={#TranslationVersion}
VersionInfoDescription=Instalátor češtiny {#TranslationVersion} pro Plague Inc: Evolved
VersionInfoProductName=Čeština pro Plague Inc: Evolved
VersionInfoProductVersion={#TranslationVersion}
VersionInfoProductTextVersion={#TranslationVersion}

[Languages]
Name: "czech"; MessagesFile: "compiler:Languages\Czech.isl"

[Messages]
WelcomeLabel1=Čeština {#TranslationVersion} pro Plague Inc: Evolved
WelcomeLabel2=Překlad vychází z verze hry {#GameVersion}. Před instalací hru ukončete.%n%nInstalátor zapíše české texty přímo do souboru sharedassets0.assets ve vaší instalaci hry. Texty páruje podle klíčů, takže by měl fungovat i s novějšími verzemi hry. Nové texty bez překladu zůstanou v angličtině.
FinishedLabelNoIcons=Čeština {#TranslationVersion} je nainstalovaná.%n%nPo aktualizaci hry spusťte instalátor znovu a vyberte stejný jazyk jako při první instalaci. Steam může upravený soubor při aktualizaci přepsat.
#ifdef EnableLanguageSwitch
WizardSelectTasks=Čeština při spuštění hry
SelectTasksDesc=Chcete, aby se hra po instalaci spouštěla v češtině?
SelectTasksLabel2=
ReadyMemoTasks=Jazyk při spuštění hry:
#endif

[Files]
Source: "{#PatcherDir}\LanguagePatcher.exe"; Flags: dontcopy
Source: "LanguagePatcher.exe.config"; Flags: dontcopy
Source: "{#UabeaDir}\AssetsTools.NET.dll"; Flags: dontcopy
Source: "{#UabeaDir}\AssetsTools.NET.MonoCecil.dll"; Flags: dontcopy
Source: "{#UabeaDir}\Mono.Cecil.dll"; Flags: dontcopy
Source: "{#UabeaDir}\Mono.Cecil.Rocks.dll"; Flags: dontcopy
Source: "{#UabeaDir}\classdata.tpk"; Flags: dontcopy
Source: "AssetsTools-LICENSE.txt"; Flags: dontcopy

#ifdef EnableLanguageSwitch
[Tasks]
Name: "activate"; Description: "Automaticky přepnout hru do češtiny"
#endif

[Code]
const
  SteamAppId = '246620';
  AssetRelPath = 'PlagueIncEvolved_Data\sharedassets0.assets';

var
  CachedGameDir: string;
  LanguagePage: TInputOptionWizardPage;
  MenuLabelUpdated: Boolean;

procedure InitializeWizard;
begin
  LanguagePage := CreateInputOptionPage(wpSelectDir, 'Který jazyk chcete nahradit češtinou?',
    'Čeština {#TranslationVersion} vychází z verze hry {#GameVersion}.',
    'Pokud si chcete ponechat angličtinu, vyberte polštinu.',
    True, False);
  LanguagePage.Add('Angličtinu (English)');
  LanguagePage.Add('Polštinu (Polski)');
  if Lowercase(ExpandConstant('{param:SLOT|en}')) = 'pl' then
    LanguagePage.SelectedValueIndex := 1
  else
    LanguagePage.SelectedValueIndex := 0;
end;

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
    Result := ExpandConstant('{commonpf32}\Steam\steamapps\common\PlagueInc');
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
    'Vybraná složka nevypadá jako instalační složka hry Plague Inc: Evolved.' + #13#10#13#10 +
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
var
  Slot: string;
  ExitCode: Integer;
  Output: TExecOutput;
begin
  Result := '';

  if not TargetDirLooksValid(ExpandConstant('{app}')) then
  begin
    Result := InvalidTargetMessage(ExpandConstant('{app}'));
    Exit;
  end;
  if not IsDotNetInstalled(net472, 0) then begin
    Result := 'Pro instalaci je potřeba Microsoft .NET Framework 4.7.2 nebo novější.';
    Exit;
  end;
  if LanguagePage.SelectedValueIndex = 1 then Slot := 'pl' else Slot := 'en';
  ExtractTemporaryFile('LanguagePatcher.exe');
  ExtractTemporaryFile('AssetsTools.NET.dll');
  ExtractTemporaryFile('Mono.Cecil.dll');
  ExtractTemporaryFile('LanguagePatcher.exe.config');
  ExtractTemporaryFile('AssetsTools.NET.MonoCecil.dll');
  ExtractTemporaryFile('Mono.Cecil.Rocks.dll');
  ExtractTemporaryFile('classdata.tpk');
  if not ExecAndCaptureOutput(ExpandConstant('{tmp}\LanguagePatcher.exe'),
    '"' + GetAssetPathFromDir(ExpandConstant('{app}')) + '" ' + Slot,
    ExpandConstant('{tmp}'), SW_HIDE, ewWaitUntilTerminated, ExitCode, Output) then
    Result := 'Překladač se nepodařilo spustit. ' + SysErrorMessage(ExitCode)
  else if ExitCode = 2 then begin
    MenuLabelUpdated := False;
    if GetArrayLength(Output.StdErr) > 0 then Log(Output.StdErr[0]);
  end else if ExitCode <> 0 then begin
    Result := 'Češtinu se nepodařilo nainstalovat. Ukončete hru i případnou aktualizaci ve Steamu a zkuste to znovu.';
    if GetArrayLength(Output.StdErr) > 0 then Result := Result + #13#10 + Output.StdErr[0];
  end else begin
    MenuLabelUpdated := True;
    if GetArrayLength(Output.StdOut) > 0 then Log(Output.StdOut[0]);
  end;
end;

#ifdef EnableLanguageSwitch
function WritePlayerPref(const Name, ValueType, Data: string): Boolean;
var
  ExitCode: Integer;
begin
  Result := ExecAsOriginalUser(ExpandConstant('{sys}\reg.exe'),
    'ADD "HKCU\Software\Ndemic Creations\Plague Inc Evolved" /v "' + Name +
    '" /t ' + ValueType + ' /d ' + Data + ' /f /reg:64', '', SW_HIDE, ewWaitUntilTerminated, ExitCode);
  if Result then Result := ExitCode = 0;
end;
#endif

procedure CurStepChanged(CurStep: TSetupStep);
var
  LanguageName, Notice: string;
#ifdef EnableLanguageSwitch
  Encoded: string;
#endif
begin
  if CurStep <> ssPostInstall then Exit;
  if LanguagePage.SelectedValueIndex = 1 then
    LanguageName := 'Polski'
  else
    LanguageName := 'English';
  if MenuLabelUpdated then LanguageName := 'Čeština'
  else Notice := 'Čeština je nainstalovaná. Položku v nabídce jazyků se nepodařilo přejmenovat.';
#ifdef EnableLanguageSwitch
  if WizardIsTaskSelected('activate') then begin
    { Unity stores PlayerPrefs strings as UTF-8 binary, with a terminating zero. }
    if LanguagePage.SelectedValueIndex = 1 then Encoded := '506F6C69736800'
    else Encoded := '456E676C69736800';
    if not WritePlayerPref('Pref_Accessability_Language_h688129488', 'REG_BINARY', Encoded) or
       not WritePlayerPref('Pref_Accessability_Language_Initialise_h2846896046', 'REG_DWORD', '1') then
      Notice := Notice + ' Jazyk se nepodařilo nastavit automaticky.';
  end;
#endif
  if Notice <> '' then
    SuppressibleMsgBox(Trim(Notice) + ' V nastavení hry vyberte ' + LanguageName + '.', mbInformation, MB_OK, IDOK);
end;
