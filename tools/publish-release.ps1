<#
.SYNOPSIS
Gera o pacote portatil e publica uma GitHub Release para uma versao do Praxis.

Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^\d+\.\d+\.\d+([-.+][A-Za-z0-9.-]+)?$')]
    [string]$Version,
    [string]$AssetPath,
    [string]$TagName,
    [string]$ReleaseName,
    [string]$Ahk2ExePath,
    [string]$AutoHotkeyBasePath,
    [string]$SignToolPath,
    [string]$CertificateThumbprint,
    [ValidateSet('CurrentUser', 'LocalMachine')]
    [string]$CertificateStoreLocation = 'CurrentUser',
    [string]$CertificateStoreName = 'My',
    [switch]$SkipBuild,
    [switch]$Draft,
    [switch]$Prerelease,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$BuildScript = Join-Path $ProjectRoot 'tools\build-praxis.ps1'

if ([string]::IsNullOrWhiteSpace($TagName)) {
    $TagName = "v$Version"
}
if ([string]::IsNullOrWhiteSpace($ReleaseName)) {
    $ReleaseName = "Praxis v$Version"
}

if (-not $SkipBuild) {
    $buildArguments = @('-Version', $Version, '-Release')
    $forwardedArguments = [ordered]@{
        Ahk2ExePath = $Ahk2ExePath
        AutoHotkeyBasePath = $AutoHotkeyBasePath
        SignToolPath = $SignToolPath
        CertificateThumbprint = $CertificateThumbprint
        CertificateStoreLocation = $CertificateStoreLocation
        CertificateStoreName = $CertificateStoreName
    }
    foreach ($entry in $forwardedArguments.GetEnumerator()) {
        if (-not [string]::IsNullOrWhiteSpace($entry.Value)) {
            $buildArguments += @("-$($entry.Key)", $entry.Value)
        }
    }

    Write-Host "==> Gerando build de release v$Version" -ForegroundColor Cyan
    & $BuildScript @buildArguments
}
elseif ([string]::IsNullOrWhiteSpace($AssetPath)) {
    throw 'Com -SkipBuild, informe -AssetPath com o ZIP já gerado.'
}

if ([string]::IsNullOrWhiteSpace($AssetPath)) {
    $AssetPath = Join-Path (Join-Path $ProjectRoot "dist\Praxis-$Version") "Praxis-Portable-$Version.zip"
}
if (-not (Test-Path -LiteralPath $AssetPath -PathType Leaf)) {
    throw "Pacote portátil não encontrado: $AssetPath"
}
$AssetPath = (Resolve-Path -LiteralPath $AssetPath).Path

$git = Get-Command 'git.exe' -ErrorAction SilentlyContinue
if (-not $git) {
    $git = Get-Command 'git' -ErrorAction SilentlyContinue
}
if (-not $git) {
    throw 'Git não está instalado ou não está no PATH; não é possível validar a origem da release.'
}

$previousPreference = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
try {
    $gitStatus = & $git.Source -C $ProjectRoot status --porcelain --untracked-files=all 2>&1
    $gitExitCode = $LASTEXITCODE
    if ($gitExitCode -eq 0) {
        $sourceCommit = (& $git.Source -C $ProjectRoot rev-parse HEAD 2>&1 | Out-String).Trim()
        $gitExitCode = $LASTEXITCODE
    }
}
finally {
    $ErrorActionPreference = $previousPreference
}
if ($gitExitCode -ne 0) {
    throw "Não foi possível verificar o repositório Git: $($gitStatus -join [Environment]::NewLine)"
}
if (-not [string]::IsNullOrWhiteSpace(($gitStatus -join '').Trim())) {
    throw 'A publicação exige uma árvore Git limpa. Faça commit ou descarte as alterações antes de continuar.'
}
if ([string]::IsNullOrWhiteSpace($sourceCommit)) {
    throw 'Não foi possível determinar o commit que será associado à release.'
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$archive = [System.IO.Compression.ZipFile]::OpenRead($AssetPath)
try {
    $manifestEntries = @(
        $archive.Entries | Where-Object {
            [string]::Equals(
                $_.FullName,
                'Praxis-build-manifest.json',
                [StringComparison]::Ordinal
            )
        }
    )
    if ($manifestEntries.Count -ne 1) {
        throw 'O ZIP deve conter exatamente um Praxis-build-manifest.json na raiz.'
    }

    $manifestStream = $manifestEntries[0].Open()
    try {
        $manifestReader = New-Object System.IO.StreamReader(
            $manifestStream,
            [System.Text.Encoding]::UTF8,
            $true
        )
        try {
            $manifestJson = $manifestReader.ReadToEnd()
        }
        finally {
            $manifestReader.Dispose()
        }
    }
    finally {
        $manifestStream.Dispose()
    }

    try {
        $manifest = ConvertFrom-Json -InputObject $manifestJson -ErrorAction Stop
    }
    catch [System.ArgumentException] {
        throw "O manifesto do ZIP contém JSON inválido: $($_.Exception.Message)"
    }

    if ($manifest -isnot [System.Management.Automation.PSCustomObject]) {
        throw 'O manifesto do ZIP deve ser um objeto JSON.'
    }
    foreach ($propertyName in @('version', 'sourceCommit', 'sourceDirty')) {
        if (-not $manifest.PSObject.Properties[$propertyName]) {
            throw "O manifesto do ZIP não contém a propriedade obrigatória '$propertyName'."
        }
    }
    if ($manifest.version -isnot [string] -or $manifest.version -cne $Version) {
        throw "A versão do manifesto do ZIP não corresponde à versão solicitada ($Version)."
    }
    if (
        $manifest.sourceCommit -isnot [string] -or
        -not [string]::Equals(
            $manifest.sourceCommit,
            $sourceCommit,
            [StringComparison]::OrdinalIgnoreCase
        )
    ) {
        throw 'O commit de origem do manifesto do ZIP não corresponde ao HEAD atual.'
    }
    if ($manifest.sourceDirty -isnot [bool] -or $manifest.sourceDirty) {
        throw 'A publicação exige um ZIP cujo manifesto registre sourceDirty=false.'
    }
}
finally {
    $archive.Dispose()
}

$gh = Get-Command 'gh.exe' -ErrorAction SilentlyContinue
if (-not $gh) {
    $gh = Get-Command 'gh' -ErrorAction SilentlyContinue
}
if (-not $gh -and -not $DryRun) {
    throw 'GitHub CLI (gh) não está instalado ou não está no PATH.'
}

$arguments = @(
    'release', 'create', $TagName,
    '--title', $ReleaseName,
    '--target', $sourceCommit
)
if ($Draft) {
    $arguments += '--draft'
}
if ($Prerelease) {
    $arguments += '--prerelease'
}
$arguments += $AssetPath

if ($DryRun) {
    Write-Host "==> Dry run: gh $($arguments -join ' ')" -ForegroundColor Yellow
    return
}

Write-Host "==> Publicando release $TagName" -ForegroundColor Cyan
$previousPreference = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
try {
    $output = & $gh.Source @arguments 2>&1
    $exitCode = $LASTEXITCODE
}
finally {
    $ErrorActionPreference = $previousPreference
}
if ($exitCode -ne 0) {
    throw "gh release create falhou com exit code $exitCode`: $($output -join [Environment]::NewLine)"
}

Write-Host "==> Release publicada com sucesso." -ForegroundColor Green
