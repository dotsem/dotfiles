<#
.SYNOPSIS
    Installs the fonts the dotfiles ask for, for the current user only (no admin needed).

.DESCRIPTION
    - JetBrainsMono Nerd Font (+ Propo): Alacritty, Yasb
    - FiraCode Nerd Font, MesloLGS NF:   Zed

    Downloads are pinned to a release or commit and checked against SHA-256 hashes.
    Fonts already installed (per user or system-wide) are skipped, so rerunning is cheap.
    Called by install.ps1; can also run on its own.

.EXAMPLE
    .\install-fonts.ps1 -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param()

$ErrorActionPreference = 'Stop'

$nerdFonts = 'https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1'
$meslo = 'https://raw.githubusercontent.com/romkatv/powerlevel10k-media/145eb9fbc2f42ee408dacd9b22d8e6e0e553f83d'

# Url: a .zip (only Files are extracted) or a single .ttf (Files holds its name)
$fontSources = @(
    @{
        Url    = "$nerdFonts/JetBrainsMono.zip"
        Sha256 = 'fab782a66f7d3019da64f6572db9fc5d3a4bcb19f9fa13e2d8a62e3693d6396e'
        Files  = @(
            'JetBrainsMonoNerdFont-Regular.ttf', 'JetBrainsMonoNerdFont-Italic.ttf',
            'JetBrainsMonoNerdFont-Bold.ttf', 'JetBrainsMonoNerdFont-BoldItalic.ttf',
            'JetBrainsMonoNerdFont-Medium.ttf', 'JetBrainsMonoNerdFont-MediumItalic.ttf',
            'JetBrainsMonoNerdFont-SemiBold.ttf', 'JetBrainsMonoNerdFont-SemiBoldItalic.ttf',
            'JetBrainsMonoNerdFontPropo-Regular.ttf', 'JetBrainsMonoNerdFontPropo-Medium.ttf',
            'JetBrainsMonoNerdFontPropo-SemiBold.ttf', 'JetBrainsMonoNerdFontPropo-Bold.ttf'
        )
    },
    @{
        Url    = "$nerdFonts/FiraCode.zip"
        Sha256 = '239395baf60c89b2eaf4862b6b09db0ef95605cd3e8eef51c00345822a81a665'
        Files  = @(
            'FiraCodeNerdFont-Light.ttf', 'FiraCodeNerdFont-Regular.ttf', 'FiraCodeNerdFont-Retina.ttf',
            'FiraCodeNerdFont-Medium.ttf', 'FiraCodeNerdFont-SemiBold.ttf', 'FiraCodeNerdFont-Bold.ttf'
        )
    },
    @{ Url = "$meslo/MesloLGS%20NF%20Regular.ttf"; Sha256 = 'd97946186e97f8d7c0139e8983abf40a1d2d086924f2c5dbf1c29bd8f2c6e57d'; Files = @('MesloLGS NF Regular.ttf') },
    @{ Url = "$meslo/MesloLGS%20NF%20Bold.ttf"; Sha256 = 'b6c0199cf7c7483c8343ea020658925e6de0aeb318b89908152fcb4d19226003'; Files = @('MesloLGS NF Bold.ttf') },
    @{ Url = "$meslo/MesloLGS%20NF%20Italic.ttf"; Sha256 = '6f357bcbe2597704e157a915625928bca38364a89c22a4ac36e7a116dcd392ef'; Files = @('MesloLGS NF Italic.ttf') },
    @{ Url = "$meslo/MesloLGS%20NF%20Bold%20Italic.ttf"; Sha256 = '56b4131adecec052c4b324efb818dd326d586dbc316fc68f98f1cae2eb8d1220'; Files = @('MesloLGS NF Bold Italic.ttf') }
)

$userFontDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$userFontKey = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'

function Test-FontInstalled([string]$file) {
    (Test-Path -LiteralPath (Join-Path $userFontDir $file)) -or
    (Test-Path -LiteralPath (Join-Path "$env:WINDIR\Fonts" $file))
}

function Install-UserFont([string]$source) {
    $name = Split-Path $source -Leaf
    $dest = Join-Path $userFontDir $name
    Copy-Item -LiteralPath $source -Destination $dest -Force
    # per-user fonts (Windows 10 1809+): the registry value points at the file
    $value = [IO.Path]::GetFileNameWithoutExtension($name) + ' (TrueType)'
    $null = New-ItemProperty -Path $userFontKey -Name $value -Value $dest -PropertyType String -Force
}

$pending = @($fontSources | Where-Object { @($_.Files | Where-Object { -not (Test-FontInstalled $_) }).Count -gt 0 })
if ($pending.Count -eq 0) {
    Write-Host "fonts: all installed"
    return
}

[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'   # the progress bar makes Invoke-WebRequest many times slower
Add-Type -AssemblyName System.IO.Compression.FileSystem

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("dotfiles-fonts-" + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $tmp
$null = New-Item -ItemType Directory -Force -Path $userFontDir
if (-not (Test-Path $userFontKey)) { $null = New-Item -Path $userFontKey -Force }
$installed = 0

try {
    foreach ($src in $pending) {
        $missing = @($src.Files | Where-Object { -not (Test-FontInstalled $_) })
        $label = [Uri]::UnescapeDataString(($src.Url -split '/')[-1])
        if (-not $PSCmdlet.ShouldProcess($label, "install $($missing.Count) font file(s)")) { continue }

        Write-Host "fonts: downloading $label"
        $download = Join-Path $tmp $label
        Invoke-WebRequest -Uri $src.Url -OutFile $download -UseBasicParsing
        $hash = (Get-FileHash -LiteralPath $download -Algorithm SHA256).Hash
        if ($hash -ne $src.Sha256.ToUpper()) {
            throw "fonts: checksum mismatch for $label (got $hash), not installing it"
        }

        if ($label -like '*.zip') {
            $zip = [IO.Compression.ZipFile]::OpenRead($download)
            try {
                foreach ($file in $missing) {
                    $entry = $zip.Entries | Where-Object { $_.Name -eq $file } | Select-Object -First 1
                    if (-not $entry) { throw "fonts: $file not found in $label" }
                    $out = Join-Path $tmp $file
                    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $out, $true)
                    Install-UserFont $out
                    $installed++
                }
            } finally { $zip.Dispose() }
        } else {
            Install-UserFont $download
            $installed++
        }
    }
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}

if ($installed -gt 0) {
    # tell running apps the font list changed; already-open apps may still need a restart
    Add-Type -Namespace DotfilesFonts -Name Native -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true)]
public static extern System.IntPtr SendMessageTimeout(System.IntPtr hWnd, uint Msg, System.UIntPtr wParam,
    System.IntPtr lParam, uint fuFlags, uint uTimeout, out System.UIntPtr lpdwResult);
'@
    $result = [UIntPtr]::Zero
    $null = [DotfilesFonts.Native]::SendMessageTimeout([IntPtr]0xffff, 0x001D, [UIntPtr]::Zero, [IntPtr]::Zero, 0x0002, 1000, [ref]$result)
    Write-Host "fonts: installed $installed file(s); restart open apps to pick them up"
}
