param([string] $OutputDirectory)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
function Read-VersionFile([string] $FileName, [int] $MinParts) {
    $text = [IO.File]::ReadAllText((Join-Path $root $FileName)).Trim()
    $version = $null
    if (![version]::TryParse($text, [ref]$version) -or $version.ToString() -cne $text -or
        $text.Split('.').Count -lt $MinParts -or
        ($version.Major, $version.Minor, $version.Build, $version.Revision -gt 65535)) {
        throw "Invalid version in ${FileName}. Expected $MinParts to 4 numeric components between 0 and 65535."
    }
    return $text
}

$gameVersion = Read-VersionFile 'game-version.txt' 4
$translationVersion = Read-VersionFile 'translation-version.txt' 2
$translation = Join-Path $root 'en-sharedassets0.assets-1857.txt'
$uabea = Split-Path -Parent (& "$PSScriptRoot/../Tools/Restore-Tool.ps1" -Name UABEA)
$compiler = & "$PSScriptRoot/../Tools/Restore-Tool.ps1" -Name InnoSetup
$framework = Join-Path $env:WINDIR 'Microsoft.NET/Framework64/v4.0.30319'
$stage = [IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N')))).FullName
try {
    $arguments = @('/nologo', '/codepage:65001', '/optimize+', '/platform:x64', "/out:$stage\LanguagePatcher.exe",
        "/reference:$framework\netstandard.dll", "/reference:$uabea\AssetsTools.NET.dll", "/reference:$uabea\AssetsTools.NET.MonoCecil.dll",
        "/resource:$translation,cs",
        "$PSScriptRoot\LanguagePatcher.cs")
    & "$framework/csc.exe" @arguments
    if ($LASTEXITCODE -ne 0) { throw "C# compilation failed (exit $LASTEXITCODE)." }
    $options = @('/Qp', "/DTranslationVersion=$translationVersion", "/DGameVersion=$gameVersion", "/DPatcherDir=$stage", "/DUabeaDir=$uabea")
    if ($OutputDirectory) {
        $options += '/O' + $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
    }
    & $compiler @options (Join-Path $PSScriptRoot 'PlagueTranslationPatch.iss')
    if ($LASTEXITCODE -ne 0) { throw "ISCC failed (exit $LASTEXITCODE)." }
} finally {
    Remove-Item -LiteralPath (Join-Path $stage 'LanguagePatcher.exe') -Force -ErrorAction SilentlyContinue
    [IO.Directory]::Delete($stage)
}
