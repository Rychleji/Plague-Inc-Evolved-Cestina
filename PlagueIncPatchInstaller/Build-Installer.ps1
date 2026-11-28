param([string] $OutputDirectory)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$versionText = [IO.File]::ReadAllText((Join-Path $root 'game-version.txt')).Trim()
$gameVersion = $null
if ($versionText -cnotmatch '^[0-9]+(?:\.[0-9]+){3}$' -or
    ![version]::TryParse($versionText, [ref]$gameVersion) -or
    $gameVersion.ToString() -cne $versionText -or
    ($gameVersion.Major, $gameVersion.Minor, $gameVersion.Build, $gameVersion.Revision -gt 65535)) {
    throw 'game-version.txt must contain a four-part game version, with each number between 0 and 65535.'
}

$en = 'en-sharedassets0.assets-1857.txt'
# A version-only release can reuse the most recent English export for that game version or earlier.
$original = Get-ChildItem -LiteralPath (Join-Path $root 'Original lang') -Directory | ForEach-Object {
    $exportVersion = $null
    if ([version]::TryParse($_.Name, [ref]$exportVersion) -and $exportVersion.Revision -ge 0 -and
        $exportVersion -le $gameVersion -and (Test-Path -LiteralPath (Join-Path $_.FullName $en) -PathType Leaf)) {
        Get-Item -LiteralPath (Join-Path $_.FullName $en)
    }
} | Sort-Object { [version]$_.Directory.Name } -Descending | Select-Object -First 1
if (!$original) { throw "Missing English export in 'Original lang' for game version $gameVersion or earlier." }

$uabea = Split-Path -Parent (& "$PSScriptRoot/../Tools/Restore-Tool.ps1" -Name UABEA)
$compiler = & "$PSScriptRoot/../Tools/Restore-Tool.ps1" -Name InnoSetup
$framework = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319'
$stage = [IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N')))).FullName
try {
    $arguments = @('/nologo', '/codepage:65001', '/optimize+', '/platform:x64', "/out:$stage\LanguagePatcher.exe",
        "/reference:$framework\netstandard.dll", "/reference:$uabea\AssetsTools.NET.dll", "/reference:$uabea\AssetsTools.NET.MonoCecil.dll",
        "/resource:$($original.FullName),en", "/resource:$root\$en,cs",
        "$PSScriptRoot\LanguagePatcher.cs")
    & "$framework/csc.exe" @arguments
    if ($LASTEXITCODE -ne 0) { throw "C# compilation failed (exit $LASTEXITCODE)." }
    $options = @('/Qp', "/DPatchVersion=$versionText", "/DPatcherDir=$stage", "/DUabeaDir=$uabea")
    if ($OutputDirectory) {
        $options += '/O' + $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
    }
    & $compiler @options (Join-Path $PSScriptRoot 'PlagueTranslationPatch.iss')
    if ($LASTEXITCODE -ne 0) { throw "ISCC failed (exit $LASTEXITCODE)." }
} finally {
    Remove-Item -LiteralPath (Join-Path $stage 'LanguagePatcher.exe') -Force -ErrorAction SilentlyContinue
    [IO.Directory]::Delete($stage)
}
