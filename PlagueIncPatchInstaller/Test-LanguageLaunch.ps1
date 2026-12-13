param(
    [string] $GameDirectory = "${env:ProgramFiles(x86)}\Steam\steamapps\common\PlagueInc",
    [ValidateSet('pl', 'en')] [string] $Slot = 'pl',
    [string] $Installer,
    [switch] $ExpectAutomaticSwitch = $true
)

$ErrorActionPreference = 'Stop'
if (!$Installer) {
    $version = (Get-Content -LiteralPath "$PSScriptRoot/../translation-version.txt" -Raw).Trim()
    $Installer = Join-Path $PSScriptRoot "Output/Čeština Plague Inc Evolved $version.exe"
}
$Installer = (Get-Item -LiteralPath $Installer).FullName
$null = Get-Item -LiteralPath (Join-Path $GameDirectory 'PlagueIncEvolved.exe')
if (Get-Process -Name PlagueIncEvolved -ErrorAction SilentlyContinue) { throw 'Close the running game before testing.' }

$userHive = [Microsoft.Win32.RegistryKey]::OpenBaseKey('CurrentUser', 'Registry64')
$keyPath = 'Software\Ndemic Creations\Plague Inc Evolved'
$language = 'Pref_Accessability_Language_h688129488'
$initialized = 'Pref_Accessability_Language_Initialise_h2846896046'
$expected = if ($Slot -eq 'pl') { 'Polish' } else { 'English' }
$control = if ($Slot -eq 'pl') { 'English' } else { 'Polish' }

# Read before creating or changing anything. Preserve absent values and their original types.
$prefs = $userHive.OpenSubKey($keyPath, $true)
$saved = @{}
if ($prefs) {
    foreach ($name in $language, $initialized) {
        if ($prefs.GetValueNames() -contains $name) {
            $saved[$name] = @{ Data = $prefs.GetValue($name); Kind = $prefs.GetValueKind($name) }
        }
    }
}
if (!(Get-Process -Name steam -ErrorAction SilentlyContinue)) { throw 'Start Steam and sign in before testing.' }

$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
$work = Join-Path $tempRoot ('plague-language-' + [guid]::NewGuid().ToString('N'))
$copy = Join-Path $work 'PlagueInc'
$prefChanged = $false
$game = $null
try {
    $null = New-Item -ItemType Directory -Path $copy -Force
    & robocopy.exe $GameDirectory $copy /E /XJ /R:1 /W:1 /XD ScenarioCreator /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw "Could not copy the game (robocopy exit $LASTEXITCODE)." }

    if (!$prefs) { $prefs = $userHive.CreateSubKey($keyPath) }
    $prefChanged = $true
    $prefs.SetValue($language, [Text.Encoding]::UTF8.GetBytes($control + [char]0), 'Binary')
    $prefs.SetValue($initialized, 1, 'DWord')
    $options = '/CURRENTUSER /VERYSILENT /SUPPRESSMSGBOXES /SP- /NORESTART /SLOT=' + $Slot + ' /DIR="' + $copy + '"'
    $setup = Start-Process -FilePath $Installer -ArgumentList $options -WindowStyle Hidden -Wait -PassThru
    if ($setup.ExitCode -ne 0) { throw "Installer exit code $($setup.ExitCode)." }
    $actual = [Text.Encoding]::UTF8.GetString($prefs.GetValue($language)).TrimEnd([char]0)
    $expectedPreference = if ($ExpectAutomaticSwitch) { $expected } else { $control }
    if ($actual -cne $expectedPreference -or $prefs.GetValue($initialized) -ne 1) {
        throw "Expected $expectedPreference after installation (stored language: $actual)."
    }
    Write-Host "Language preference after installation: $actual."

    $log = Join-Path $work 'unity.log'
    $game = Start-Process -FilePath (Join-Path $copy 'PlagueIncEvolved.exe') -WorkingDirectory $copy -PassThru -ArgumentList ('-screen-fullscreen 0 -screen-width 1024 -screen-height 640 -logFile "' + $log + '"')
    $menuName = 'Čeština'
    if (!$ExpectAutomaticSwitch) { Write-Host "In Settings, select $menuName manually." }
    Write-Host "Check that the main menu is Czech and Settings shows $menuName. Then exit the game."
    $game.WaitForExit()
    if ($game.ExitCode -ne 0) { throw "Game exit code $($game.ExitCode)." }
    if (!(Test-Path -LiteralPath $log) -or (Get-Item -LiteralPath $log).Length -eq 0) {
        throw 'The copied game produced no Unity log. Its launch could not be verified.'
    }
    $observed = @(Select-String -LiteralPath $log -Pattern 'SET ACTIVE LANGUAGE:\s*(.+?)\s*$')
    if ($observed.Count) {
        $active = $observed[-1].Matches[0].Groups[1].Value
        if ($active -cne $expected) { throw "The last language reported by Unity was $active. Expected $expected." }
        Write-Host "Unity reported active language $active."
    }
    if ((Read-Host "Was the menu in Czech with $menuName selected? [y/N]") -ne 'y') {
        throw 'Czech menu was not confirmed.'
    }
    Write-Host "PASS: Czech menu verified using the $expected slot."
} finally {
    if ($game -and !$game.HasExited) {
        $null = $game.CloseMainWindow()
        $game.WaitForExit()
    }
    if ($prefChanged) {
        foreach ($name in $language, $initialized) {
            if ($saved.ContainsKey($name)) { $prefs.SetValue($name, $saved[$name].Data, $saved[$name].Kind) }
            else { $prefs.DeleteValue($name, $false) }
        }
        Write-Host 'Restored the original language preferences.'
    }
    if ($prefs) { $prefs.Dispose() }
    $userHive.Dispose()
    if ((Split-Path -Parent ([IO.Path]::GetFullPath($work))) -eq $tempRoot -and
        (Split-Path -Leaf $work) -match '^plague-language-[a-f0-9]{32}$' -and (Test-Path -LiteralPath $work)) {
        Remove-Item -LiteralPath $work -Recurse -Force
    }
}
