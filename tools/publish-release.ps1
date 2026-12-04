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
    [string]$AccessPolicyPfxPath,
    [switch]$SkipBuild,
    [switch]$Draft,
    [switch]$Prerelease,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$BuildScript = Join-Path $ProjectRoot 'tools\build-praxis.ps1'
$SigningHelpersPath = Join-Path $PSScriptRoot 'praxis-manifest-signing.ps1'
$AccessPolicyPublicKeyPath = Join-Path $ProjectRoot 'lib\infra\partida.ahk'
. $SigningHelpersPath

if ([string]::IsNullOrWhiteSpace($TagName)) {
    $TagName = 'portable'
}
if ([string]::IsNullOrWhiteSpace($ReleaseName)) {
    $ReleaseName = 'Praxis Portátil'
}
$ReleaseAssetName = 'Praxis-Portable.zip'
$ReleaseNotes = 'Pacote portátil do Praxis. O mesmo release é atualizado a cada versão: baixe sempre o arquivo Praxis-Portable.zip.'

if (-not $SkipBuild) {
    # Splat de array entrega os itens por posicao; '-Version' e '-Release'
    # chegariam como valores. O splat de hashtable liga cada nome ao parametro.
    $buildArguments = [ordered]@{
        Version = $Version
        Release = $true
    }
    $forwardedArguments = [ordered]@{
        Ahk2ExePath = $Ahk2ExePath
        AutoHotkeyBasePath = $AutoHotkeyBasePath
        SignToolPath = $SignToolPath
        CertificateThumbprint = $CertificateThumbprint
        CertificateStoreLocation = $CertificateStoreLocation
        CertificateStoreName = $CertificateStoreName
        AccessPolicyPfxPath = $AccessPolicyPfxPath
    }
    foreach ($entry in $forwardedArguments.GetEnumerator()) {
        if (-not [string]::IsNullOrWhiteSpace($entry.Value)) {
            $buildArguments[$entry.Key] = $entry.Value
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
    $signatureEntries = @(
        $archive.Entries | Where-Object {
            [string]::Equals(
                $_.FullName,
                'Praxis-build-manifest.sig',
                [StringComparison]::Ordinal
            )
        }
    )
    if ($signatureEntries.Count -ne 1) {
        throw 'O ZIP deve conter uma assinatura RSA-2048 (Praxis-build-manifest.sig) na raiz.'
    }
    if ($signatureEntries[0].Length -ne 256) {
        throw 'A assinatura do manifesto no ZIP deve ter 256 bytes (RSA-2048).'
    }

    $manifestBytesStream = New-Object System.IO.MemoryStream
    $manifestStream = $manifestEntries[0].Open()
    try {
        $manifestStream.CopyTo($manifestBytesStream)
        $manifestBytes = $manifestBytesStream.ToArray()
    }
    finally {
        $manifestStream.Dispose()
        $manifestBytesStream.Dispose()
    }
    $manifestJson = [System.Text.Encoding]::UTF8.GetString($manifestBytes)

    $signatureBytes = New-Object byte[] 256
    $signatureStream = $signatureEntries[0].Open()
    try {
        $signatureBytesRead = 0
        while ($signatureBytesRead -lt $signatureBytes.Length) {
            $read = $signatureStream.Read(
                $signatureBytes,
                $signatureBytesRead,
                $signatureBytes.Length - $signatureBytesRead
            )
            if ($read -eq 0) {
                break
            }
            $signatureBytesRead += $read
        }
    }
    finally {
        $signatureStream.Dispose()
    }
    if ($signatureBytesRead -ne $signatureBytes.Length) {
        throw 'A assinatura do manifesto no ZIP está truncada.'
    }

    $policyPublicKey = New-PraxisManifestPublicRsa -PublicKeyPath $AccessPolicyPublicKeyPath
    try {
        $signatureValid = $policyPublicKey.VerifyData(
            $manifestBytes,
            $signatureBytes,
            [System.Security.Cryptography.HashAlgorithmName]::SHA256,
            [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
        )
    }
    finally {
        $policyPublicKey.Dispose()
    }
    if (-not $signatureValid) {
        throw 'A assinatura RSA-SHA256 do manifesto no ZIP é inválida.'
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
    foreach ($propertyName in @('version', 'sourceCommit', 'sourceDirty', 'accessPolicy')) {
        if (-not $manifest.PSObject.Properties[$propertyName]) {
            throw "O manifesto do ZIP não contém a propriedade obrigatória '$propertyName'."
        }
    }
    if (
        $manifest.accessPolicy -isnot [System.Management.Automation.PSCustomObject] -or
        $manifest.accessPolicy.blockedWindowsUsers -isnot [System.Array] -or
        $manifest.accessPolicy.validUntil -isnot [string] -or
        $manifest.accessPolicy.validUntil -notmatch '^\d{4}-\d{2}-\d{2}$'
    ) {
        throw 'A política de acesso do manifesto do ZIP está ausente ou inválida.'
    }
    try {
        [void][datetime]::ParseExact(
            $manifest.accessPolicy.validUntil,
            'yyyy-MM-dd',
            [System.Globalization.CultureInfo]::InvariantCulture
        )
    }
    catch {
        throw 'A data de validade do manifesto do ZIP não existe no calendário.'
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

$UploadPath = Join-Path (Join-Path $ProjectRoot 'dist') $ReleaseAssetName
if (-not [string]::Equals($AssetPath, $UploadPath, [StringComparison]::OrdinalIgnoreCase)) {
    Copy-Item -LiteralPath $AssetPath -Destination $UploadPath -Force
    $UploadPath = (Resolve-Path -LiteralPath $UploadPath).Path
}

$releaseExists = $false
if ($gh) {
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & $gh.Source release view $TagName --json tagName *> $null
        $releaseExists = ($LASTEXITCODE -eq 0)
    }
    finally {
        $ErrorActionPreference = $previousPreference
    }
}

if ($releaseExists) {
    $arguments = @('release', 'upload', $TagName, $UploadPath, '--clobber')
}
else {
    $arguments = @(
        'release', 'create', $TagName,
        '--title', $ReleaseName,
        '--target', $sourceCommit,
        '--notes', $ReleaseNotes
    )
    if ($Draft) {
        $arguments += '--draft'
    }
    if ($Prerelease) {
        $arguments += '--prerelease'
    }
    $arguments += $UploadPath
}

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
    throw "gh $($arguments[1]) falhou com exit code $exitCode`: $($output -join [Environment]::NewLine)"
}

Write-Host "==> Release publicada com sucesso." -ForegroundColor Green
