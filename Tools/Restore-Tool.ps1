param(
    [Parameter(Mandatory)]
    [ValidateSet('UABEA', 'InnoSetup')]
    [string] $Name
)

$ErrorActionPreference = 'Stop'
$innoVersion = '6.7.1'
$uabeaVersion = '1.0.0+f116da191a0bc703f8b5dbbf2546813d8b29af6f'

function Get-UabeaExecutable([string] $Directory) {
    $exe = Get-Item -LiteralPath (Join-Path $Directory 'UABEAvalonia.exe')
    if ($exe.VersionInfo.ProductVersion -ne $uabeaVersion) {
        throw "Expected UABEA v8 at $Directory. Found $($exe.VersionInfo.ProductVersion)."
    }
    $assembly = Join-Path $Directory 'UABEAvalonia.dll'
    $expectedHash = 'c90120725049bee0f1d58123d22b8fc991c86a43f31b15c8fc77ea3d97dafa67'
    if ((Get-FileHash -LiteralPath $assembly -Algorithm SHA256).Hash -ne $expectedHash) {
        throw "UABEA v8 assembly SHA-256 mismatch in $Directory."
    }
    $patcherFiles = @{
        'AssetsTools.NET.dll' = 'e169c2c66ea2d948b42311bab6c171a1bac012595cec9fcc2aef0c92d06e9d27'
        'AssetsTools.NET.MonoCecil.dll' = '6304f4ddee5437213b531acc28963117644480f32a2ac59963cb547f61d491aa'
        'Mono.Cecil.dll' = '769a59793d4b8885bbbfbc5aee8f57a0d4e34d275c56c60c03994309b87f67e9'
        'Mono.Cecil.Rocks.dll' = '273292babd45f9f34de5054bd9cdfe1d859a7dbf6f4ad5974fe4ead70698ed5b'
        'classdata.tpk' = '129e1f80f930415db6779fe6089afa75280cb51462bcee812beab6cd81a764c6'
    }
    foreach ($file in $patcherFiles.Keys) {
        if ((Get-FileHash -LiteralPath (Join-Path $Directory $file) -Algorithm SHA256).Hash -ne $patcherFiles[$file]) {
            throw "UABEA v8 SHA-256 mismatch for $file."
        }
    }
    return $exe.FullName
}

if ($Name -eq 'UABEA') {
    $destination = Join-Path $PSScriptRoot 'UABEA'
    if (Test-Path -LiteralPath $destination) {
        return (Get-UabeaExecutable $destination)
    }
} else {
    $destination = Join-Path $PSScriptRoot "InnoSetup/$innoVersion"
    $compiler = Join-Path $destination 'ISCC.exe'
    if (Test-Path -LiteralPath $compiler -PathType Leaf) {
        return $compiler
    }
    $uninstallKey = 'Microsoft/Windows/CurrentVersion/Uninstall/Inno Setup 6_is1'
    foreach ($root in 'HKCU:/Software', 'HKLM:/Software/WOW6432Node', 'HKLM:/Software') {
        $installation = Get-ItemProperty -LiteralPath "$root/$uninstallKey" -ErrorAction SilentlyContinue
        if ($installation.DisplayVersion -eq $innoVersion -and $installation.InstallLocation) {
            $installedCompiler = Join-Path $installation.InstallLocation 'ISCC.exe'
            if (Test-Path -LiteralPath $installedCompiler -PathType Leaf) {
                return $installedCompiler
            }
        }
    }
}

# Stage on the same volume so the final directory appears only after a successful restore.
$staging = Join-Path $PSScriptRoot ('.restore-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $staging
try {
    $payload = Join-Path $staging 'payload'
    if ($Name -eq 'UABEA') {
        $archive = Join-Path $staging 'uabea-windows.zip'
        Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/nesrak1/UABEA/releases/download/v8/uabea-windows.zip' -OutFile $archive
        Expand-Archive -LiteralPath $archive -DestinationPath $payload
        $executables = @(Get-ChildItem -LiteralPath $payload -Recurse -File -Filter 'UABEAvalonia.exe')
        if ($executables.Count -ne 1) { throw 'Expected one UABEA executable in the v8 archive.' }
        $payload = $executables[0].DirectoryName
        $null = Get-UabeaExecutable $payload
        $executableName = 'UABEAvalonia.exe'
    } else {
        $installer = Join-Path $staging 'innosetup.exe'
        Invoke-WebRequest -UseBasicParsing -Uri "https://files.jrsoftware.org/is/6/innosetup-$innoVersion.exe" -OutFile $installer
        $expectedHash = '4d11e8050b6185e0d49bd9e8cc661a7a59f44959a621d31d11033124c4e8a7b0'
        if ((Get-FileHash -LiteralPath $installer -Algorithm SHA256).Hash -ne $expectedHash) {
            throw 'Inno Setup installer SHA-256 mismatch.'
        }
        $arguments = @('/PORTABLE=1', '/CURRENTUSER', '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-', '/NOICONS', '/TASKS=""', "/DIR=`"$payload`"")
        $process = Start-Process -FilePath $installer -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
        if ($process.ExitCode -ne 0) { throw "Inno Setup restore failed (exit $($process.ExitCode))." }
        $executableName = 'ISCC.exe'
        if (!(Test-Path -LiteralPath (Join-Path $payload $executableName) -PathType Leaf)) {
            throw 'The Inno Setup installer did not produce ISCC.exe.'
        }
    }
    $null = [IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
    [IO.Directory]::Move($payload, $destination)
    return (Join-Path $destination $executableName)
} finally {
    if ((Split-Path -Parent ([IO.Path]::GetFullPath($staging))) -eq $PSScriptRoot) {
        Remove-Item -LiteralPath $staging -Recurse -Force
    }
}
