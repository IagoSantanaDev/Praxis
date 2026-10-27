[CmdletBinding()]
param(
    [string]$PolicyPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Thumbprint = 'BA08C9977ECD0DF9FD29A6631F2AE87B010AD0B0'
if ([string]::IsNullOrWhiteSpace($PolicyPath)) {
    $PolicyPath = Join-Path $PSScriptRoot '..\praxis.runtime.json'
}
$PolicyItem = Get-Item -LiteralPath $PolicyPath
if ($PolicyItem.PSIsContainer) {
    throw "A política de acesso deve ser um arquivo: $PolicyPath"
}
$PolicyPath = $PolicyItem.FullName
$SignaturePath = [System.IO.Path]::ChangeExtension($PolicyPath, '.sig')
$Bytes = [System.IO.File]::ReadAllBytes($PolicyPath)

if ($Bytes.Length -eq 0) {
    throw "A política de acesso está vazia: $PolicyPath"
}
if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) {
    throw 'A política deve usar UTF-8 sem BOM.'
}

$Utf8Strict = [System.Text.UTF8Encoding]::new($false, $true)
$PolicyText = $Utf8Strict.GetString($Bytes)
$PolicyText = $PolicyText.Replace("`r`n", "`n").Replace("`r", "`n").Replace("`n", "`r`n")
$Bytes = $Utf8Strict.GetBytes($PolicyText)
[System.IO.File]::WriteAllBytes($PolicyPath, $Bytes)
$Policy = $PolicyText | ConvertFrom-Json
$Properties = @($Policy.PSObject.Properties.Name)
if ($Properties.Count -ne 1 -or $Properties[0] -cne 'usuarios_bloqueados') {
    throw 'A política deve conter somente a propriedade usuarios_bloqueados.'
}
if ($Policy.usuarios_bloqueados -isnot [System.Array]) {
    throw 'usuarios_bloqueados deve ser um array.'
}

$Names = [System.Collections.Generic.HashSet[string]]::new(
    [System.StringComparer]::OrdinalIgnoreCase
)
foreach ($Name in $Policy.usuarios_bloqueados) {
    if ($Name -isnot [string] -or [string]::IsNullOrWhiteSpace($Name) -or $Name -ne $Name.Trim()) {
        throw 'Cada usuário bloqueado deve ser um nome não vazio, sem espaços nas extremidades.'
    }
    if (-not $Names.Add($Name)) {
        throw "Usuário duplicado na política: $Name"
    }
}

$CertificatePath = "Cert:\CurrentUser\My\$Thumbprint"
if (-not (Test-Path -LiteralPath $CertificatePath)) {
    throw "Certificado de assinatura não encontrado no repositório CurrentUser\My: $Thumbprint"
}

$Certificate = Get-Item -LiteralPath $CertificatePath
if (-not $Certificate.HasPrivateKey) {
    throw "O certificado de assinatura não tem chave privada: $Thumbprint"
}

$Rsa = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey($Certificate)
if ($null -eq $Rsa -or $Rsa.KeySize -ne 2048) {
    throw 'A chave privada da política deve ser RSA de 2048 bits.'
}

$Signature = $Rsa.SignData(
    $Bytes,
    [System.Security.Cryptography.HashAlgorithmName]::SHA256,
    [System.Security.Cryptography.RSASignaturePadding]::Pkcs1
)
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

Write-Host "Assinatura RSA-SHA256 gravada: $SignaturePath" -ForegroundColor Green
