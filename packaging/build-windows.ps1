# Requires PowerShell 7 and a preinstalled Inno Setup 6/7 compiler; adds no Rust dependencies.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Binary,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [Parameter(Mandatory)][string]$Version,
    [string]$Compiler
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($Version -cnotmatch '^(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})$' -or
    @($Version.Split('.') | Where-Object { [int]$_ -gt 65535 }).Count) {
    throw 'Invalid version: expected numeric X.Y.Z with components <= 65535.'
}
if (-not $IsWindows) { throw 'Windows packaging requires Windows and PowerShell 7.' }
$root = Split-Path $PSScriptRoot -Parent
$workspace = Get-Content -LiteralPath (Join-Path $root 'Cargo.toml') -Raw
$section = [regex]::Match($workspace, '(?ms)^\[workspace\.package\]\s*(.*?)(?=^\[|\z)').Groups[1].Value
$cargoVersion = [regex]::Match($section, '(?m)^version\s*=\s*"([^"]+)"').Groups[1].Value
if ($cargoVersion -cne $Version) { throw "Version $Version differs from workspace $cargoVersion." }
$binaryPath = (Resolve-Path -LiteralPath $Binary).Path
if (-not (Test-Path -LiteralPath $binaryPath -PathType Leaf)) { throw 'Binary must be a file.' }
if (-not $Compiler) {
    $candidates = foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles)) {
        if ($base) { foreach ($major in @(6, 7)) { Join-Path $base "Inno Setup $major/ISCC.exe" } }
    }
    $Compiler = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if (-not $Compiler) { throw 'Preinstalled Inno Setup 6/7 not found; specify -Compiler with the full ISCC.exe path.' }
$compilerPath = (Resolve-Path -LiteralPath $Compiler).Path
$compilerMajor = (Get-Item -LiteralPath $compilerPath).VersionInfo.FileMajorPart
if ($compilerMajor -notin @(6, 7)) { throw "Unsupported Inno Setup compiler major $compilerMajor; expected 6 or 7." }
Write-Host "Using $compilerPath (major $compilerMajor)"
$output = [IO.Path]::GetFullPath($OutputDirectory)
New-Item -ItemType Directory -Force -Path $output | Out-Null
$portable = Join-Path $output "librapix-$Version-windows.exe"
$installer = Join-Path $output "librapix-$Version-windows-setup.exe"
Copy-Item -LiteralPath $binaryPath -Destination $portable -Force
# Argument arrays preserve spaces without shell evaluation. /D is supported by Inno 6 and 7.
& $compilerPath "/DAppVersion=$Version" "/DAppBinary=$binaryPath" "/DPackageOutput=$output" (Join-Path $PSScriptRoot 'windows.iss')
if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed ($LASTEXITCODE)." }
if (-not (Test-Path -LiteralPath $installer -PathType Leaf)) { throw "Missing installer: $installer" }
$lines = foreach ($file in @($installer, $portable)) {
    $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    "$hash  $([IO.Path]::GetFileName($file))"
}
$lines | Set-Content -LiteralPath (Join-Path $output 'SHA256SUMS-windows.txt') -Encoding ascii
Write-Host "Built $installer and $portable"
