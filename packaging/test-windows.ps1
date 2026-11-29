# Destructive lifecycle verification is ONLY for disposable GitHub-hosted Windows runners.
# ProjectDirs uses Windows known folders (not guaranteed to honor APPDATA overrides).
# Therefore environment overrides alone are not a local-profile safety boundary.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Installer,
    [Parameter(Mandatory)][string]$Portable,
    [Parameter(Mandatory)][string]$Version,
    [switch]$AllowCiInstall
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if (-not $AllowCiInstall -or $env:GITHUB_ACTIONS -ne 'true' -or
    $env:RUNNER_ENVIRONMENT -ne 'github-hosted' -or -not $IsWindows) {
    throw 'Install verification requires -AllowCiInstall on disposable GitHub Actions hosted Windows runners.'
}
if ($Version -cnotmatch '^(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})\.(0|[1-9][0-9]{0,4})$' -or
    @($Version.Split('.') | Where-Object { [int]$_ -gt 65535 }).Count) { throw 'Invalid version.' }

function Get-LibraPixRegistration {
    foreach ($hive in @([Microsoft.Win32.RegistryHive]::CurrentUser, [Microsoft.Win32.RegistryHive]::LocalMachine)) {
        foreach ($view in @([Microsoft.Win32.RegistryView]::Registry32, [Microsoft.Win32.RegistryView]::Registry64)) {
            $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, $view)
            try {
                $parent = $base.OpenSubKey('Software\Microsoft\Windows\CurrentVersion\Uninstall')
                if ($null -eq $parent) { continue }
                try {
                    foreach ($name in $parent.GetSubKeyNames()) {
                        $key = $parent.OpenSubKey($name)
                        try {
                            if ($name -eq '{DAE3974F-5274-4FF8-86D2-C4B7BA578E08}_is1' -or
                                [string]$key.GetValue('DisplayName') -match 'LibraPix') {
                                [pscustomobject]@{ Name = $name; Location = $key.GetValue('InstallLocation');
                                    Version = $key.GetValue('DisplayVersion'); Hive = $hive; View = $view }
                            }
                        } finally { $key.Dispose() }
                    }
                } finally { $parent.Dispose() }
            } finally { $base.Dispose() }
        }
    }
}
if (@(Get-LibraPixRegistration).Count) { throw 'Refusing: existing LibraPix installation registration found.' }
if (Get-Process -Name 'librapix-app' -ErrorAction SilentlyContinue) { throw 'Refusing: LibraPix is already running.' }
$setup = (Resolve-Path -LiteralPath $Installer).Path
$portablePath = (Resolve-Path -LiteralPath $Portable).Path
if ([IO.Path]::GetFileName($setup) -cne "librapix-$Version-windows-setup.exe" -or
    [IO.Path]::GetFileName($portablePath) -cne "librapix-$Version-windows.exe") { throw 'Artifact names do not match version.' }
$sandbox = Join-Path ([IO.Path]::GetTempPath()) ("LibraPix packaging " + [guid]::NewGuid())
$diagnostics = Join-Path (Split-Path $PSScriptRoot -Parent) 'artifacts/packaging/windows'
New-Item -ItemType Directory -Path $diagnostics -Force | Out-Null
trap {
    if ((Get-Variable sandbox -ErrorAction SilentlyContinue) -and
        (Get-Variable diagnostics -ErrorAction SilentlyContinue) -and
        (Test-Path -LiteralPath $sandbox)) {
        Get-ChildItem -LiteralPath $sandbox -Filter '*.log' -File -Recurse |
            Copy-Item -Destination $diagnostics -Force
    }
    throw $_
}
$installDir = Join-Path $sandbox 'Installed App'
$startShortcut = Join-Path ([Environment]::GetFolderPath('Programs')) 'LibraPix/LibraPix.lnk'
$desktopShortcut = Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'LibraPix.lnk'
foreach ($path in @($startShortcut, $desktopShortcut)) {
    if (Test-Path -LiteralPath $path) { throw "Refusing: existing shortcut $path" }
}
New-Item -ItemType Directory -Path $sandbox | Out-Null
Write-Host "Verification sandbox (retained for logs): $sandbox"
$sentinels = @()
# The app's known-folder paths and child-only overrides are both covered.
$dataDirectories = @([Environment]::GetFolderPath('ApplicationData'), [Environment]::GetFolderPath('LocalApplicationData')) |
    ForEach-Object { Join-Path $_ 'Librapix/Librapix' }
foreach ($data in $dataDirectories) {
    if (Test-Path -LiteralPath $data) { throw "Refusing: existing app data $data" }
}
foreach ($data in $dataDirectories) {
    New-Item -ItemType Directory -Path $data -Force | Out-Null
    $sentinel = Join-Path $data 'packaging-preserve.txt'
    'preserve' | Set-Content -LiteralPath $sentinel
    $sentinels += $sentinel
}
$source = Join-Path $sandbox 'source media sentinel.txt'
'preserve' | Set-Content -LiteralPath $source
$sentinels += $source

function Assert-Sentinels {
    foreach ($path in $sentinels) {
        if (-not (Test-Path -LiteralPath $path) -or (Get-Content -LiteralPath $path -Raw).Trim() -ne 'preserve') {
            throw "Data preservation failed: $path"
        }
    }
}
function Invoke-Checked([string]$File, [string[]]$Arguments) {
    $info = [Diagnostics.ProcessStartInfo]::new($File)
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    foreach ($argument in $Arguments) { $info.ArgumentList.Add($argument) }
    $process = [Diagnostics.Process]::Start($info)
    try {
        if (-not $process.WaitForExit(120000)) {
            $process.Kill(); $process.WaitForExit()
            throw "Timed out: $File"
        }
        if ($process.ExitCode -ne 0) { throw "$File exited $($process.ExitCode)" }
    } finally { $process.Dispose() }
}
function Assert-Shortcut([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { throw "Missing shortcut: $Path" }
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut($Path)
    if ($link.TargetPath -ine (Join-Path $installDir 'librapix-app.exe')) { throw "Incorrect shortcut target: $Path" }
}
$uninstaller = Join-Path $installDir 'unins000.exe'
try {
    foreach ($pass in @(1, 2)) {
        Invoke-Checked $setup @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-',
            '/NOCLOSEAPPLICATIONS', '/NORESTARTAPPLICATIONS', "/DIR=$installDir", '/TASKS=desktopicon', "/LOG=$sandbox/install-$pass.log")
        $registrations = @(Get-LibraPixRegistration)
        if (-not $registrations.Count) { throw 'Missing uninstall registration.' }
        foreach ($registration in $registrations) {
            if ($registration.Name -ne '{DAE3974F-5274-4FF8-86D2-C4B7BA578E08}_is1' -or
                $registration.Hive -ne [Microsoft.Win32.RegistryHive]::CurrentUser -or
                $registration.Location.TrimEnd('\') -ine $installDir -or $registration.Version -cne $Version) {
                throw 'Unexpected uninstall registration or upgrade identity.'
            }
        }
        if ((Get-FileHash -LiteralPath (Join-Path $installDir 'librapix-app.exe')).Hash -ne
            (Get-FileHash -LiteralPath $portablePath).Hash) { throw 'Installed/portable payload mismatch.' }
        if ((Get-FileHash -LiteralPath (Join-Path $installDir 'LICENSE')).Hash -ne
            (Get-FileHash -LiteralPath (Join-Path (Split-Path $PSScriptRoot -Parent) 'LICENSE')).Hash) { throw 'License mismatch.' }
        Assert-Shortcut $startShortcut
        Assert-Shortcut $desktopShortcut
        if ($pass -eq 1) {
            # Uninstall must not remove unowned files even inside the install directory.
            $unowned = Join-Path $installDir 'user-preserve.txt'
            'preserve' | Set-Content -LiteralPath $unowned
            $sentinels += $unowned
        }
        Assert-Sentinels
    }
    $info = [Diagnostics.ProcessStartInfo]::new((Join-Path $installDir 'librapix-app.exe'))
    $info.UseShellExecute = $false
    $info.WorkingDirectory = $sandbox
    foreach ($name in @('APPDATA', 'LOCALAPPDATA')) {
        $dir = Join-Path $sandbox $name
        New-Item -ItemType Directory -Path $dir | Out-Null
        $info.Environment[$name] = $dir
    }
    $info.Environment['LIBRAPIX_LOG_DIR'] = Join-Path $sandbox 'logs'
    $info.Environment.Remove('LIBRAPIX_AUTOMATION_SCRIPT') | Out-Null
    $child = [Diagnostics.Process]::Start($info)
    try {
        if ($child.WaitForExit(10000)) { throw "Installed app exited early ($($child.ExitCode))." }
        Write-Host "Installed app alive (PID $($child.Id))."
    } finally {
        if (-not $child.HasExited) { $child.Kill(); $child.WaitForExit() }
        $child.Dispose()
    }
} finally {
    # Only our explicit sandbox executable may be uninstalled. Never query/run an arbitrary registered command.
    if (Test-Path -LiteralPath $uninstaller) {
        $resolved = (Resolve-Path -LiteralPath $uninstaller).Path
        if (-not $resolved.StartsWith($sandbox + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Unsafe uninstaller path.'
        }
        Invoke-Checked $resolved @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=$sandbox/uninstall.log")
    }
}
# Inno's uninstaller self-deletion may complete after its launcher exits.
for ($attempt = 0; $attempt -lt 50 -and (Test-Path -LiteralPath $uninstaller); $attempt++) { Start-Sleep -Milliseconds 200 }
foreach ($path in @((Join-Path $installDir 'librapix-app.exe'), (Join-Path $installDir 'LICENSE'),
    $uninstaller, (Join-Path $installDir 'unins000.dat'), $startShortcut, $desktopShortcut)) {
    if (Test-Path -LiteralPath $path) { throw "Uninstall left owned file: $path" }
}
if (@(Get-LibraPixRegistration).Count) { throw 'Uninstall registration remains.' }
Assert-Sentinels
Get-ChildItem -LiteralPath $sandbox -Filter '*.log' -File -Recurse |
    Copy-Item -Destination $diagnostics -Force
Write-Host 'Windows install, reinstall, launch, uninstall and preservation checks passed.'
