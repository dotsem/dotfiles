<#
.SYNOPSIS
    Stow for Windows: links the windows/ profile and some shared/ packages into your user folder.

.DESCRIPTION
    Every file in a package is linked to the same relative path under $HOME, like
    `stow --no-folding`. Files already in the way are renamed to <name>.bak-<timestamp>,
    never deleted.

    Symlinks need Developer Mode (Settings > System > For developers) or an admin shell.
    When neither is available, which is common on company laptops, files are copied
    instead. Copies don't follow the repo, so rerun this script after pulling.

.PARAMETER Packages
    Only deploy these packages (names from windows/ or shared/).

.PARAMETER Copy
    Always copy files instead of trying to symlink them.

.PARAMETER NoAutostart
    Don't create the Startup shortcut for the AutoHotkey binds.

.PARAMETER NoFonts
    Skip install-fonts.ps1 (JetBrainsMono, FiraCode and MesloLGS NF for the current user).

.EXAMPLE
    .\install.ps1 -WhatIf
    .\install.ps1
    .\install.ps1 -Packages leopardwm,autohotkey -Copy
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [string[]]$Packages,
    [switch]$Copy,
    [switch]$NoAutostart,
    [switch]$NoFonts
)

$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot

# shared packages that work on native Windows; the rest only make sense in WSL/Linux.
# codex is left out: its AGENTS.md is a git symlink, which a Windows checkout turns into a text file.
$sharedForWindows = @('alacritty', 'claude', 'fastfetch', 'zed')

# apps that read the same config from a different folder on Windows
$windowsPaths = @{
    'zed' = @{ From = '.config\zed'; To = 'AppData\Roaming\Zed' }
}

# files whose reader ignores symlinks, so they are always copied (rerun after pulling)
$copyOnly = @('.wslconfig')

function Get-PackageDirs {
    $dirs = @()
    $dirs += Get-ChildItem -Directory (Join-Path $repo 'windows')
    $dirs += $sharedForWindows | ForEach-Object { Get-Item (Join-Path $repo "shared\$_") }
    if ($Packages) { $dirs = $dirs | Where-Object { $Packages -contains $_.Name } }
    return $dirs
}

function Test-LinkedTo([string]$target, [string]$source) {
    $item = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
    if (-not $item -or $item.LinkType -ne 'SymbolicLink') { return $false }
    return (@($item.Target)[0] -eq $source)
}

function New-FileLink([string]$target, [string]$source) {
    # mklink honours Developer Mode; New-Item -ItemType SymbolicLink in PowerShell 5.1 does not
    $null = cmd /c mklink "$target" "$source" 2>&1
    return ($LASTEXITCODE -eq 0)
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$copied = 0; $linked = 0; $skipped = 0

foreach ($pkg in Get-PackageDirs) {
    Write-Host "== $($pkg.Parent.Name)/$($pkg.Name)" -ForegroundColor Cyan
    foreach ($file in Get-ChildItem -LiteralPath $pkg.FullName -Recurse -File -Force) {
        if ($file.Name -eq '.gitignore') { continue }
        $rel = $file.FullName.Substring($pkg.FullName.Length + 1)
        $remap = $windowsPaths[$pkg.Name]
        if ($remap -and $rel.StartsWith($remap.From + '\')) {
            $rel = $remap.To + $rel.Substring($remap.From.Length)
        }
        $target = Join-Path $HOME $rel

        if (Test-LinkedTo $target $file.FullName) { $skipped++; continue }
        $existing = Get-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
        if ($existing -and -not $existing.LinkType -and
            (Get-FileHash -LiteralPath $target).Hash -eq (Get-FileHash -LiteralPath $file.FullName).Hash) {
            # an up-to-date copy from an earlier run
            $skipped++; continue
        }

        if (-not $PSCmdlet.ShouldProcess($target, "deploy $rel")) { continue }

        $null = New-Item -ItemType Directory -Force -Path (Split-Path $target)
        if (Test-Path -LiteralPath $target) {
            $backup = "$target.bak-$stamp"
            Move-Item -LiteralPath $target -Destination $backup
            Write-Host "   backed up $rel -> $(Split-Path $backup -Leaf)" -ForegroundColor Yellow
        }

        if (-not $Copy -and $copyOnly -notcontains $rel -and (New-FileLink $target $file.FullName)) {
            $linked++
        } else {
            Copy-Item -LiteralPath $file.FullName -Destination $target
            $copied++
        }
        Write-Host "   $rel"
    }
}

Write-Host ""
Write-Host "linked $linked, copied $copied, already up to date $skipped"
if ($copied -gt 0 -and -not $Copy) {
    Write-Host "Symlinks weren't allowed, so files were copied. Enable Developer Mode to link instead." -ForegroundColor Yellow
}

if (-not $NoFonts) {
    Write-Host ""
    & (Join-Path $repo 'install-fonts.ps1') -WhatIf:$WhatIfPreference
}

$ahkScript = Join-Path $HOME '.config\autohotkey\niri-binds.ahk'
$wantsAhk = (-not $Packages) -or ($Packages -contains 'autohotkey')
$wantsLwm = (-not $Packages) -or ($Packages -contains 'leopardwm')
if (-not $NoAutostart -and $wantsAhk -and (Test-Path $ahkScript)) {
    $startup = [Environment]::GetFolderPath('Startup')
    $lnk = Join-Path $startup 'niri-binds.lnk'
    if ($PSCmdlet.ShouldProcess($lnk, 'create AutoHotkey startup shortcut')) {
        $shell = New-Object -ComObject WScript.Shell
        $shortcut = $shell.CreateShortcut($lnk)
        $shortcut.TargetPath = $ahkScript
        $shortcut.Save()
        Write-Host "AutoHotkey binds start at login ($lnk)"
    }
}

$lwm = (Get-Command leopardwm-cli -ErrorAction SilentlyContinue).Source
if (-not $lwm -and (Test-Path "$env:ProgramFiles\LeopardWM\bin\leopardwm-cli.exe")) {
    $lwm = "$env:ProgramFiles\LeopardWM\bin\leopardwm-cli.exe"
}
if ($lwm -and $wantsLwm -and $PSCmdlet.ShouldProcess('LeopardWM', 'reload config')) {
    & $lwm reload 2>$null
    if ($LASTEXITCODE -eq 0) { Write-Host "LeopardWM config reloaded" }
}
