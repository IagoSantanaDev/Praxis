function Get-PraxisManifestPublicKey {
    param([Parameter(Mandatory = $true)][string]$Path)

    $content = [System.IO.File]::ReadAllText($Path)
    $exponentMatches = [regex]::Matches(
        $content,
        '(?m)^global praxis_politica_expoente_publico := "([A-Fa-f0-9]+)"\r?$'
    )
    $modulusMatches = [regex]::Matches(
        $content,
        '(?m)^global praxis_politica_modulo_publico := "([A-Fa-f0-9]+)"\r?$'
    )
    if ($exponentMatches.Count -ne 1 -or $modulusMatches.Count -ne 1) {
        throw "Arquivo da chave pública da política inválido: $Path"
    }

    $exponent = $exponentMatches[0].Groups[1].Value.ToUpperInvariant()
    $modulus = $modulusMatches[0].Groups[1].Value.ToUpperInvariant()
    if (
        $exponent.Length -lt 2 -or $exponent.Length -gt 8 -or
        $exponent.Length % 2 -ne 0 -or $modulus.Length -ne 512
    ) {
        throw "A chave pública da política deve conter expoente válido e módulo RSA-2048: $Path"
    }

    return [pscustomobject]@{
        Exponent = $exponent
        Modulus = $modulus
    }
}

function ConvertTo-PraxisManifestHex {
    param([Parameter(Mandatory = $true)][byte[]]$Bytes)

    return [System.BitConverter]::ToString($Bytes).Replace('-', '')
}

function ConvertFrom-PraxisManifestHex {
    param([Parameter(Mandatory = $true)][string]$Hex)

    $bytes = New-Object byte[] ($Hex.Length / 2)
    for ($index = 0; $index -lt $bytes.Length; $index++) {
        $bytes[$index] = [Convert]::ToByte($Hex.Substring($index * 2, 2), 16)
    }
    return $bytes
}

function Read-PraxisManifestPfxPassword {
    param([System.Security.SecureString]$Password)

    if ($null -eq $Password) {
        $Password = Read-Host 'Senha do PFX de assinatura do Praxis' -AsSecureString
    }
    if ($Password.Length -eq 0) {
        throw 'A senha do PFX não pode estar vazia.'
    }
    return $Password
}

function Import-PraxisManifestSigningCertificate {
    param(
        [Parameter(Mandatory = $true)][string]$PfxPath,
        [Parameter(Mandatory = $true)][System.Security.SecureString]$Password
    )

    if (-not (Test-Path -LiteralPath $PfxPath -PathType Leaf)) {
        throw "PFX de assinatura não encontrado: $PfxPath"
    }
    $resolvedPath = (Resolve-Path -LiteralPath $PfxPath).Path
    try {
        $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new(
            $resolvedPath,
            $Password,
            [System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]::EphemeralKeySet
        )
    }
    catch [System.Security.Cryptography.CryptographicException] {
        throw "Não foi possível abrir o PFX. Confira arquivo e senha: $resolvedPath"
    }

    if (-not $certificate.HasPrivateKey) {
        $certificate.Dispose()
        throw "O PFX não contém chave privada: $resolvedPath"
    }

    $privateKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPrivateKey(
        $certificate
    )
    if ($null -eq $privateKey -or $privateKey.KeySize -ne 2048) {
        if ($privateKey) {
            $privateKey.Dispose()
        }
        $certificate.Dispose()
        throw 'A chave privada do PFX deve ser RSA de 2048 bits.'
    }
    $privateKey.Dispose()
    return $certificate
}

function Assert-PraxisManifestSigningCertificate {
    param(
        [Parameter(Mandatory = $true)]
        [System.Security.Cryptography.X509Certificates.X509Certificate2]$Certificate,
        [Parameter(Mandatory = $true)][string]$PublicKeyPath
    )

    $expectedKey = Get-PraxisManifestPublicKey -Path $PublicKeyPath
    $publicKey = [System.Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey(
        $Certificate
    )
    if ($null -eq $publicKey -or $publicKey.KeySize -ne 2048) {
        if ($publicKey) {
            $publicKey.Dispose()
        }
        throw 'A chave pública do PFX deve ser RSA de 2048 bits.'
    }

    try {
        $parameters = $publicKey.ExportParameters($false)
        $actualExponent = ConvertTo-PraxisManifestHex -Bytes $parameters.Exponent
        $actualModulus = ConvertTo-PraxisManifestHex -Bytes $parameters.Modulus
    }
    finally {
        $publicKey.Dispose()
    }
    if (
        $actualExponent -cne $expectedKey.Exponent -or
        $actualModulus -cne $expectedKey.Modulus
    ) {
        throw 'O PFX não corresponde à chave pública embutida no Praxis.'
    }
}

function New-PraxisManifestPublicRsa {
    param([Parameter(Mandatory = $true)][string]$PublicKeyPath)

    $publicKey = Get-PraxisManifestPublicKey -Path $PublicKeyPath
    $parameters = New-Object System.Security.Cryptography.RSAParameters
    $parameters.Exponent = ConvertFrom-PraxisManifestHex -Hex $publicKey.Exponent
    $parameters.Modulus = ConvertFrom-PraxisManifestHex -Hex $publicKey.Modulus
    $rsa = [System.Security.Cryptography.RSA]::Create()
    try {
        $rsa.ImportParameters($parameters)
        return $rsa
    }
    catch {
        $rsa.Dispose()
        throw
    }
}
