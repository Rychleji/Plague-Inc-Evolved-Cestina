param([string] $OutputDirectory)

$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath (Join-Path $PSScriptRoot 'sharedassets0.assets') -PathType Leaf)) {
    throw 'Place the translated sharedassets0.assets in PlagueIncPatchInstaller before building.'
}
$compiler = & "$PSScriptRoot/../Tools/Restore-Tool.ps1" -Name InnoSetup
$options = @('/Qp')
if ($OutputDirectory) {
    $options += '/O' + $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory)
}
& $compiler @options (Join-Path $PSScriptRoot 'PlagueTranslationPatch.iss')
if ($LASTEXITCODE -ne 0) { throw "ISCC failed (exit $LASTEXITCODE)." }
