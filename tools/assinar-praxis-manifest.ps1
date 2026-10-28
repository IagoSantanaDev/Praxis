[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ManifestPath,
    [string]$PfxPath,
    [System.Security.SecureString]$Password,
    [string]$PublicKeyPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$SigningHelpersPath = Join-Path $PSScriptRoot 'praxis-manifest-signing.ps1'
if ([string]::IsNullOrWhiteSpace($PfxPath)) {
    $PfxPath = Join-Path $env:USERPROFILE 'Downloads\Praxis-policy-signing.pfx'
}
if ([string]::IsNullOrWhiteSpace($PublicKeyPath)) {
    $PublicKeyPath = Join-Path $ProjectRoot 'lib\infra\partida.ahk'
}
. $SigningHelpersPath

$ManifestItem = Get-Item -LiteralPath $ManifestPath
if ($ManifestItem.PSIsContainer) {
    throw "O manifesto de build deve ser um arquivo: $ManifestPath"
}
$ManifestPath = $ManifestItem.FullName
$SignaturePath = [System.IO.Path]::ChangeExtension($ManifestPath, '.sig')
$Bytes = [System.IO.File]::ReadAllBytes($ManifestPath)

if ($Bytes.Length -eq 0) {
    throw "O manifesto de build está vazio: $ManifestPath"
}
if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) {
    throw 'O manifesto deve usar UTF-8 sem BOM.'
}

$Utf8Strict = [System.Text.UTF8Encoding]::new($false, $true)
$ManifestText = $Utf8Strict.GetString($Bytes)
try {
    $Manifest = $ManifestText | ConvertFrom-Json -ErrorAction Stop
}
catch {
    throw "JSON inválido no manifesto de build: $($_.Exception.Message)"
}
if ($Manifest -isnot [System.Management.Automation.PSCustomObject] -or $Manifest.product -cne 'Praxis') {
    throw 'O manifesto deve ser um objeto de build do Praxis.'
}
if ($Manifest.accessPolicy -isnot [System.Management.Automation.PSCustomObject]) {
    throw 'O manifesto não contém o objeto accessPolicy.'
}
$AccessProperties = @($Manifest.accessPolicy.PSObject.Properties.Name)
if ($AccessProperties.Count -ne 2 -or 'blockedWindowsUsers' -cnotin $AccessProperties -or 'validUntil' -cnotin $AccessProperties) {
    throw 'accessPolicy deve conter somente blockedWindowsUsers e validUntil.'
}
if ($Manifest.accessPolicy.blockedWindowsUsers -isnot [System.Array]) {
    throw 'accessPolicy.blockedWindowsUsers deve ser um array.'
}
try {
    [void][datetime]::ParseExact(
        $Manifest.accessPolicy.validUntil,
        'yyyy-MM-dd',
        [System.Globalization.CultureInfo]::InvariantCulture
    )
}
catch {
    throw 'accessPolicy.validUntil deve ser uma data real no formato yyyy-MM-dd.'
}

$Names = [System.Collections.Generic.HashSet[string]]::new(
    [System.StringComparer]::OrdinalIgnoreCase
)
foreach ($Name in $Manifest.accessPolicy.blockedWindowsUsers) {
    if ($Name -isnot [string] -or [string]::IsNullOrWhiteSpace($Name) -or $Name -ne $Name.Trim()) {
        throw 'Cada usuário bloqueado deve ser um nome não vazio, sem espaços nas extremidades.'
    }
    if (-not $Names.Add($Name)) {
        throw "Usuário duplicado na política: $Name"
    }
}

$Password = Read-PraxisManifestPfxPassword -Password $Password
$Certificate = Import-PraxisManifestSigningCertificate -PfxPath $PfxPath -Password $Password
try {
    Assert-PraxisManifestSigningCertificate -Certificate $Certificate -PublicKeyPath $PublicKeyPath
    $Rsa = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey(
        $Certificate
    )
    try {
        $Signature = $Rsa.SignData(
            $Bytes,
            [System.Security.Cryptography.HashAlgorithmName]::SHA256,
            [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
        )
    }
    finally {
        $Rsa.Dispose()
    }
}
finally {
    $Certificate.Dispose()
}
$TemporaryPath = "$SignaturePath.tmp"
$BackupPath = "$SignaturePath.$([System.Guid]::NewGuid().ToString('N')).bak"
try {
    [System.IO.File]::WriteAllBytes($TemporaryPath, $Signature)
    if ([System.IO.File]::Exists($SignaturePath)) {
        [System.IO.File]::Replace($TemporaryPath, $SignaturePath, $BackupPath)
    } else {
        [System.IO.File]::Move($TemporaryPath, $SignaturePath)
    }
} finally {
    if ([System.IO.File]::Exists($TemporaryPath)) {
        [System.IO.File]::Delete($TemporaryPath)
    }
    if ([System.IO.File]::Exists($BackupPath)) {
        [System.IO.File]::Delete($BackupPath)
    }
}

Write-Host "Manifesto assinado com RSA-SHA256: $SignaturePath" -ForegroundColor Green
