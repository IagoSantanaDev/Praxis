[CmdletBinding()]
param(
    [string]$PfxPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$PublicKeyPath = Join-Path $ProjectRoot 'lib\infra\partida.ahk'
if ([string]::IsNullOrWhiteSpace($PfxPath)) {
    $PfxPath = Join-Path $env:USERPROFILE 'Downloads\Praxis-policy-signing.pfx'
}
$PfxPath = [System.IO.Path]::GetFullPath($PfxPath)
$PfxDirectory = Split-Path -Parent $PfxPath

if (Test-Path -LiteralPath $PfxPath) {
    throw "PFX já existe; escolha outro caminho para evitar substituir a chave: $PfxPath"
}
if (-not (Test-Path -LiteralPath $PublicKeyPath -PathType Leaf)) {
    throw "Arquivo da chave pública não encontrado: $PublicKeyPath"
}
$publicKeyBytes = [System.IO.File]::ReadAllBytes($PublicKeyPath)
$publicKeyHasBom = (
    $publicKeyBytes.Length -ge 3 -and
    $publicKeyBytes[0] -eq 0xEF -and
    $publicKeyBytes[1] -eq 0xBB -and
    $publicKeyBytes[2] -eq 0xBF
)
$publicKeyEncoding = [System.Text.UTF8Encoding]::new($publicKeyHasBom)
$publicKeyContent = [System.IO.File]::ReadAllText($PublicKeyPath)
$exponentPattern = '(?m)^global praxis_politica_expoente_publico := "[A-Fa-f0-9]+"(?=\r?$)'
$modulusPattern = '(?m)^global praxis_politica_modulo_publico := "[A-Fa-f0-9]+"(?=\r?$)'
if (
    [regex]::Matches($publicKeyContent, $exponentPattern).Count -ne 1 -or
    [regex]::Matches($publicKeyContent, $modulusPattern).Count -ne 1
) {
    throw "As constantes da chave pública não são únicas em $PublicKeyPath"
}

$password = Read-Host 'Defina a senha do PFX (mínimo 16 caracteres)' -AsSecureString
if ($password.Length -lt 16) {
    throw 'A senha do PFX deve ter pelo menos 16 caracteres.'
}

New-Item -ItemType Directory -Path $PfxDirectory -Force | Out-Null
$suffix = [System.Guid]::NewGuid().ToString('N')
$temporaryPfxPath = Join-Path $PfxDirectory "Praxis-policy-signing-$suffix.tmp.pfx"
$temporaryKeyPath = "$PublicKeyPath.$suffix.tmp"
$backupKeyPath = "$PublicKeyPath.$suffix.bak"
$certificate = $null
$thumbprint = $null
$pfxFinalizado = $false
$chaveAtualizada = $false

try {
    $certificate = New-SelfSignedCertificate `
        -Subject 'CN=Praxis Manifest Signing' `
        -KeyAlgorithm RSA `
        -KeyLength 2048 `
        -HashAlgorithm SHA256 `
        -KeyExportPolicy Exportable `
        -KeyUsage DigitalSignature `
        -CertStoreLocation 'Cert:\CurrentUser\My' `
        -NotAfter (Get-Date).AddYears(20)
    $thumbprint = $certificate.Thumbprint

    Export-PfxCertificate `
        -Cert $certificate `
        -FilePath $temporaryPfxPath `
        -Password $password `
        -CryptoAlgorithmOption AES256_SHA256 `
        -NoProperties `
        -Force | Out-Null

    $temporaryCertificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new(
        $temporaryPfxPath,
        $password,
        [System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]::EphemeralKeySet
    )
    try {
        if (-not $temporaryCertificate.HasPrivateKey) {
            throw 'O PFX gerado não contém a chave privada.'
        }
        $privateKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey(
            $temporaryCertificate
        )
        try {
            if ($null -eq $privateKey -or $privateKey.KeySize -ne 2048) {
                throw 'O PFX gerado não contém uma chave privada RSA-2048.'
            }
            $parameters = $privateKey.ExportParameters($false)
        }
        finally {
            if ($privateKey) {
                $privateKey.Dispose()
            }
        }
    }
    finally {
        $temporaryCertificate.Dispose()
    }

    $exponentHex = [System.BitConverter]::ToString($parameters.Exponent).Replace('-', '')
    $modulusHex = [System.BitConverter]::ToString($parameters.Modulus).Replace('-', '')
    if ($exponentHex -ne '010001' -or $modulusHex.Length -ne 512) {
        throw 'A chave gerada deve ser RSA-2048 com expoente público 65537.'
    }
    $updatedKeyContent = [regex]::Replace(
        $publicKeyContent,
        $exponentPattern,
        "global praxis_politica_expoente_publico := `"$exponentHex`""
    )
    $updatedKeyContent = [regex]::Replace(
        $updatedKeyContent,
        $modulusPattern,
        "global praxis_politica_modulo_publico := `"$modulusHex`""
    )
    [System.IO.File]::WriteAllText($temporaryKeyPath, $updatedKeyContent, $publicKeyEncoding)

    [System.IO.File]::Move($temporaryPfxPath, $PfxPath)
    $pfxFinalizado = $true
    [System.IO.File]::Replace($temporaryKeyPath, $PublicKeyPath, $backupKeyPath)
    $chaveAtualizada = $true
}
catch {
    if ($pfxFinalizado -and -not $chaveAtualizada -and [System.IO.File]::Exists($PfxPath)) {
        [System.IO.File]::Delete($PfxPath)
    }
    throw
}
finally {
    foreach ($temporaryPath in @($temporaryPfxPath, $temporaryKeyPath, $backupKeyPath)) {
        if ([System.IO.File]::Exists($temporaryPath)) {
            [System.IO.File]::Delete($temporaryPath)
        }
    }

    if ($thumbprint) {
        $certificatePath = "Cert:\CurrentUser\My\$thumbprint"
        $storedCertificate = Get-Item -LiteralPath $certificatePath -ErrorAction SilentlyContinue
        if ($storedCertificate) {
            $storedKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey(
                $storedCertificate
            )
            try {
                if ($storedKey -is [System.Security.Cryptography.RSACng]) {
                    $storedKey.Key.Delete()
                }
                elseif ($storedKey -is [System.Security.Cryptography.RSACryptoServiceProvider]) {
                    $storedKey.PersistKeyInCsp = $false
                }
                else {
                    throw 'Não foi possível remover com segurança a chave temporária do repositório Windows.'
                }
            }
            finally {
                if ($storedKey) {
                    $storedKey.Dispose()
                }
            }
            Remove-Item -LiteralPath $certificatePath -Force
        }
    }
}

Write-Host "PFX RSA-2048 protegido por AES-256 gerado: $PfxPath" -ForegroundColor Green
Write-Host "Chave pública atualizada: $PublicKeyPath" -ForegroundColor Green
