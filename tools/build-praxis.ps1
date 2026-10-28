<#
.SYNOPSIS
Compila o Praxis e gera a pasta portatil e o ZIP da versao.

Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
#>

[CmdletBinding()]
param(
    [ValidatePattern('^\d+\.\d+\.\d+([-.+][A-Za-z0-9.-]+)?$')]
    [string]$Version = '0.1.0',
    [string]$Ahk2ExePath,
    [string]$AutoHotkeyBasePath,
    [string]$SignToolPath,
    [string]$CertificateThumbprint,
    [ValidateSet('CurrentUser', 'LocalMachine')]
    [string]$CertificateStoreLocation = 'CurrentUser',
    [string]$CertificateStoreName = 'My',
    [string]$TimestampUrl = 'http://timestamp.digicert.com',
    [string]$AccessPolicyPfxPath,
    [System.Security.SecureString]$AccessPolicyPfxPassword,
    [switch]$Release
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$BuildManifestName = 'Praxis-build-manifest.json'
$BuildManifestSignatureName = 'Praxis-build-manifest.sig'
$AccessPolicyPublicKeyPath = Join-Path $ProjectRoot 'lib\infra\partida.ahk'
$SigningHelpersPath = Join-Path $PSScriptRoot 'praxis-manifest-signing.ps1'
$AccessPolicyBlockedUsers = @('carlosp.ferreira')
$AccessPolicyValidUntil = '2027-01-14'
# O manifesto e lido por ferramentas que nao aceitam BOM, e Set-Content -Encoding
# UTF8 no Windows PowerShell 5.1 escreve BOM. O gravador sem BOM e um so, aqui.
$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$ConfigurationPath = Join-Path $ProjectRoot 'lib\base\configuracao.json'
$Configuration = [System.IO.File]::ReadAllText(
    $ConfigurationPath,
    [System.Text.UTF8Encoding]::new($false)
) | ConvertFrom-Json
$MainScript = Join-Path $ProjectRoot 'main.ahk'
$IconPath = Join-Path $ProjectRoot $Configuration.arquivos.icone
$UiPath = Join-Path $ProjectRoot $Configuration.arquivos.ui
$DistRoot = Join-Path $ProjectRoot 'dist'
$ReleaseRoot = Join-Path $DistRoot "Praxis-$Version"
$StageDir = Join-Path $ReleaseRoot 'stage'
$DistributionDir = Join-Path $ReleaseRoot 'distribution'
$ExePath = Join-Path $StageDir 'Praxis.exe'
$ZipPath = Join-Path $ReleaseRoot "Praxis-Portable-$Version.zip"
$ManifestPath = Join-Path $ReleaseRoot 'Praxis-build-manifest.json'
$GeneratedDir = Join-Path $ProjectRoot 'build\generated'
$GeneratedUiPath = Join-Path $GeneratedDir 'Praxis_Ui.ahk'
$GeneratedIntegrityPath = Join-Path $GeneratedDir 'Praxis_IntegrityManifest.ahk'
$GeneratedVersionPath = Join-Path $GeneratedDir 'Praxis_Version.ahk'
$GeneratedRuntimeImagesPath = Join-Path $GeneratedDir 'Praxis_RuntimeImages.ahk'
$VendoredAhk2ExePath = Join-Path $ProjectRoot 'vendor\Ahk2Exe.exe'
$VendoredBasePath = Join-Path $ProjectRoot 'vendor\AutoHotkey64.exe'
$RuntimeDependencySource = Join-Path $ProjectRoot $Configuration.arquivos.webview_loader.source
$RuntimeDependencyRelative = $Configuration.arquivos.webview_loader.distribuicao
if ([string]::IsNullOrWhiteSpace($AccessPolicyPfxPath)) {
    $AccessPolicyPfxPath = Join-Path $env:USERPROFILE 'Downloads\Praxis-policy-signing.pfx'
}
. $SigningHelpersPath
$policyPassword = $AccessPolicyPfxPassword
try {
    $accessPolicyDate = [datetime]::ParseExact(
        $AccessPolicyValidUntil,
        'yyyy-MM-dd',
        [System.Globalization.CultureInfo]::InvariantCulture
    )
}
catch [System.FormatException] {
    throw "AccessPolicyValidUntil deve usar a data real no formato yyyy-MM-dd: $AccessPolicyValidUntil"
}
if ($accessPolicyDate -le [datetime]::Today) {
    throw "A data de validade da política deve ser futura: $AccessPolicyValidUntil"
}

# Acima deste tamanho de linha o Ahk2Exe deste projeto nao embute o literal:
# compila com exit 0 e gera um executavel que trava em runtime. Medido em
# 2026-10-08 com vendor\Ahk2Exe.exe 1.1.37.02a2: 65.521 caracteres funciona e
# 65.522 falha. O mesmo artefato carrega normalmente em source, entao o
# defeito e do compilador e nao do artefato. Por isso o Base64 sai em N
# linhas concatenadas com '.', e a variavel continua sendo uma string so.
$UiBase64MaxLineLength = 65521

function Write-AhkGeneratedFile {
    param(
        [string]$Path,
        [string[]]$Lines
    )

    $directory = Split-Path -Parent $Path
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
    $content = ($Lines -join [Environment]::NewLine) + [Environment]::NewLine
    [System.IO.File]::WriteAllText($Path, $content, $Utf8NoBom)
}

function New-EmbeddedUiModule {
    param(
        [string]$HtmlPath,
        [string]$OutputPath
    )

    if (-not (Test-Path -LiteralPath $HtmlPath -PathType Leaf)) {
        throw "UI fonte nao encontrada: $HtmlPath"
    }

    $html = [System.IO.File]::ReadAllText($HtmlPath, [System.Text.Encoding]::UTF8)
    $base64 = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($html))

    # O Base64 e quebrado em pedaços que caibam no limite do compilador. A
    # concatenacao e textual, entao a peca pode cortar no meio de um grupo de 4
    # caracteres: o resultado precisa ser identico ao Base64 original, e e.
    $step = 60000
    $pieces = @()
    for ($offset = 0; $offset -lt $base64.Length; $offset += $step) {
        $length = [Math]::Min($step, $base64.Length - $offset)
        $pieces += $base64.Substring($offset, $length)
    }

    # Cada peca concatena com a seguinte. A ultima nao leva operador, porque a
    # expressao terminaria com '.' e o compilador recusaria.
    $expression = @('global praxis_ui_base64 :=')
    for ($i = 0; $i -lt $pieces.Count; $i++) {
        $suffix = if ($i -lt $pieces.Count - 1) { ' .' } else { '' }
        $expression += "    `"$($pieces[$i])`"$suffix"
    }

    Write-AhkGeneratedFile -Path $OutputPath -Lines (@(
        '; Gerado automaticamente por tools/build-praxis.ps1.'
        '; UI canonica embutida como Base64 UTF-8, dividida em linhas porque o'
        '; compilador nao embute literal acima de 65521 caracteres (medido em 2026-10-08).'
    ) + $expression)
}

function New-RuntimeIntegrityModule {
    param(
        [string]$OutputPath,
        [object[]]$Files
    )

    if (-not (Test-Path -LiteralPath $RuntimeDependencySource -PathType Leaf)) {
        throw "Dependencia externa do runtime nao encontrada: $RuntimeDependencySource"
    }

    # A allowlist nasce da mesma lista que alimenta o manifesto do build, e nao de
    # uma segunda varredura da pasta: duas listas divergiriam sem aviso e a
    # divergencia so apareceria como integridade_ok em um pacote quebrado.
    # O proprio manifesto fica de fora pelo nome, porque ele e escrito na pasta
    # depois da varredura e recebe assinatura destacada.
    $entradas = @($Files | Where-Object { $_.path -ne $BuildManifestName })
    if ($entradas.Count -eq 0) {
        throw "Allowlist de integridade ficou vazia: nenhum arquivo de runtime em $DistributionDir"
    }

    $lines = @(
        '; Gerado automaticamente por tools/build-praxis.ps1.'
        '; Allowlist SHA-256 de arquivos externos necessarios ao runtime.'
        '; Derivada da lista de arquivos do build; o proprio manifesto nao entra.'
        'global manifesto_integridade_runtime := Map('
    )
    foreach ($entrada in $entradas) {
        # O manifesto usa "/" porque e JSON; aqui o caminho e concatenado com o
        # diretorio base pelo integridade.ahk, que ja usava "\". Win32 aceitaria
        # os dois, mas o formato do artefato nao muda sem decisao.
        $caminho = $entrada.path.Replace('/', '\')
                # Virgula obrigatoria entre itens: sem ela o AHK concatena as entradas
                # vizinhas em uma unica chave de string invalida, e a allowlist falha em
                # runtime sem nenhum erro de compilacao.
                if ($entrada -ne $entradas[0]) {
                    $lines[$lines.Count - 1] += ','
                }
                $lines += "    `"$caminho`", `"$($entrada.sha256)`""
            }
    $lines += ')'

    Write-AhkGeneratedFile -Path $OutputPath -Lines $lines
}

function New-VersionModule {
    param(
        [string]$OutputPath,
        [string]$Version
    )

    Write-AhkGeneratedFile -Path $OutputPath -Lines @(
        '; Gerado automaticamente por tools/build-praxis.ps1.'
        '; Versao gravada tambem no recurso do executavel e no manifesto do build.'
        "global praxis_versao := `"$Version`""
    )
}

function Resolve-Ahk2Exe {
    if ($Ahk2ExePath) {
        if (-not (Test-Path -LiteralPath $Ahk2ExePath -PathType Leaf)) {
            throw "Ahk2ExePath informado nao existe: $Ahk2ExePath"
        }
        return (Resolve-Path -LiteralPath $Ahk2ExePath).Path
    }

    if (Test-Path -LiteralPath $VendoredAhk2ExePath -PathType Leaf) {
        return $VendoredAhk2ExePath
    }

    $compiler = Get-Command 'Ahk2Exe.exe' -ErrorAction SilentlyContinue
    if (-not $compiler) {
        throw 'Ahk2Exe.exe não foi encontrado. Versione vendor\Ahk2Exe.exe, instale o compilador do AutoHotkey ou informe -Ahk2ExePath.'
    }
    return $compiler.Source
}

function Resolve-AutoHotkeyBase {
    if ($AutoHotkeyBasePath) {
        if (-not (Test-Path -LiteralPath $AutoHotkeyBasePath -PathType Leaf)) {
            throw "AutoHotkeyBasePath informado nao existe: $AutoHotkeyBasePath"
        }
        return (Resolve-Path -LiteralPath $AutoHotkeyBasePath).Path
    }

    if (-not (Test-Path -LiteralPath $VendoredBasePath -PathType Leaf)) {
        throw "Base do AutoHotkey não encontrado: $VendoredBasePath. Ele é obrigatório porque a bitness do executável sai do PE header do base (Ahk2Exe, /base), e o Praxis V3 é 64-bit."
    }
    return $VendoredBasePath
}

function Invoke-Git {
    param([string[]]$Arguments)

    $git = Get-Command 'git.exe' -ErrorAction SilentlyContinue
    if (-not $git) {
        $git = Get-Command 'git' -ErrorAction SilentlyContinue
    }
    if (-not $git) {
        throw 'Git não está instalado ou não está no PATH; não é possível validar a árvore de origem.'
    }

    $saida = Invoke-ComandoExterno { & $git.Source -C $ProjectRoot @Arguments 2>&1 }
    $exitCode = $LASTEXITCODE

    if ($exitCode -ne 0) {
        throw "git $($Arguments -join ' ') falhou com exit code $exitCode`: $($saida -join [Environment]::NewLine)"
    }

    return @($saida)
}

function Get-GitSourceStatus {
    # A mesma consulta de arvore suja e usada no gate de release e no manifesto
    # de build; @() no chamador porque Invoke-Git devolve $null em arvore limpa.
    return Invoke-Git -Arguments @('status', '--porcelain', '--untracked-files=all')
}

function Invoke-ComandoExterno {
    param([scriptblock]$Acao)

    # Comando externo escreve em stderr no caminho normal (git status, git
    # rev-parse, signtool); com ErrorActionPreference 'Stop' isso viraria erro.
    # O par salvar/restaurar estava repetido em Invoke-Git e na assinatura.
    $preferenciaAnterior = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        return & $Acao
    }
    finally {
        $ErrorActionPreference = $preferenciaAnterior
    }
}

function Invoke-Ahk2Exe {
    param(
        [string]$Compiler,
        [string[]]$Arguments,
        [string]$WorkingDirectory
    )

    # O Ahk2Exe.exe e' uma GUI app (subsistema Windows), nao console: o operador & do
    # PowerShell nao propaga os argumentos e $LASTEXITCODE nem chega a ser definido.
    # Medido em 2026-10-06 com os mesmos argumentos: Start-Process exit 0 e gera o .exe,
    # operador & exit 1 e nenhum .exe. Por isso a invoke passa por Start-Process.
    # Cada argumento vai entre aspas: o Start-Process junta o array numa linha de comando
    # e o caminho do projeto contem espaco ("Praxis V3"), que sem aspas seria partido.
    $quotedArguments = @($Arguments | ForEach-Object { '"' + $_ + '"' })
    $stdoutPath = Join-Path $WorkingDirectory 'Ahk2Exe.out.txt'
    $stderrPath = Join-Path $WorkingDirectory 'Ahk2Exe.err.txt'
    $process = Start-Process -FilePath $Compiler -ArgumentList $quotedArguments `
        -WorkingDirectory $WorkingDirectory -NoNewWindow -Wait -PassThru `
        -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath

    $output = @()
    foreach ($outputPath in @($stdoutPath, $stderrPath)) {
        if (Test-Path -LiteralPath $outputPath -PathType Leaf) {
            $output += Get-Content -LiteralPath $outputPath
            Remove-Item -LiteralPath $outputPath -Force
        }
    }

    return [ordered]@{
        exitCode = $process.ExitCode
        output = ($output -join [Environment]::NewLine).Trim()
    }
}

if (-not (Test-Path -LiteralPath $MainScript -PathType Leaf)) {
    throw "Script principal não encontrado: $MainScript"
}
if (-not (Test-Path -LiteralPath $IconPath -PathType Leaf)) {
    throw "Ícone do executável não encontrado: $IconPath. Gere-o com tools/build-icon.ps1."
}

$configGenerator = Join-Path $PSScriptRoot 'gerar-configuracao.ps1'
& $configGenerator -Check
New-EmbeddedUiModule -HtmlPath $UiPath -OutputPath $GeneratedUiPath
New-VersionModule -OutputPath $GeneratedVersionPath -Version $Version

if ($Release) {
    # O @() no chamador é obrigatório: return @($output) desembrulha array
    # vazio para $null, e uma árvore limpa não imprime nada — sem o @(),
    # $null.Count estoura sob Set-StrictMode -Version Latest.
    $gitStatus = @(Get-GitSourceStatus)
    if ($gitStatus.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace(($gitStatus -join '').Trim())) {
        throw 'O build de release exige uma árvore Git limpa. Faça commit ou descarte as alterações antes de continuar.'
    }
}

$ahk2Exe = Resolve-Ahk2Exe
$autoHotkeyBase = Resolve-AutoHotkeyBase

$thumbprint = $null
if ($SignToolPath -and -not $CertificateThumbprint) {
    throw 'Informe -CertificateThumbprint ao fornecer -SignToolPath.'
}
if ($CertificateThumbprint) {
    $thumbprint = ($CertificateThumbprint -replace '\s', '').ToUpperInvariant()
    if ($thumbprint -notmatch '^[A-F0-9]{40}$') {
        throw 'CertificateThumbprint deve ser o thumbprint SHA-1 de 40 caracteres hexadecimais do certificado.'
    }

    $signTool = $null
    if ($SignToolPath) {
        $signTool = (Resolve-Path -LiteralPath $SignToolPath).Path
    }
    else {
        $signToolCommand = Get-Command 'signtool.exe' -ErrorAction SilentlyContinue
        if ($signToolCommand) {
            $signTool = $signToolCommand.Source
        }
    }

    $policyPassword = Read-PraxisManifestPfxPassword -Password $AccessPolicyPfxPassword
    $policySigningCertificate = Import-PraxisManifestSigningCertificate `
        -PfxPath $AccessPolicyPfxPath `
        -Password $policyPassword
    try {
        Assert-PraxisManifestSigningCertificate `
            -Certificate $policySigningCertificate `
            -PublicKeyPath $AccessPolicyPublicKeyPath
    }
    finally {
        $policySigningCertificate.Dispose()
    }
    if (-not $signTool) {
        throw 'signtool.exe não foi encontrado. Instale o Windows SDK ou informe -SignToolPath para assinar o executável.'
    }

    $certificatePath = "Cert:\$CertificateStoreLocation\$CertificateStoreName"
    $certificate = Get-ChildItem -Path $certificatePath |
        Where-Object { $_.Thumbprint -eq $thumbprint } |
        Select-Object -First 1
    if (-not $certificate) {
        throw "Certificado $thumbprint não encontrado em $certificatePath."
    }
    if (-not $certificate.HasPrivateKey) {
        throw "O certificado $thumbprint não possui chave privada disponível para assinatura."
    }
}

foreach ($generatedPath in @($StageDir, $DistributionDir)) {
    if (Test-Path -LiteralPath $generatedPath) {
        Remove-Item -LiteralPath $generatedPath -Recurse -Force
    }
}
if (Test-Path -LiteralPath $ZipPath) {
    Remove-Item -LiteralPath $ZipPath -Force
}
if (Test-Path -LiteralPath $ManifestPath) {
    Remove-Item -LiteralPath $ManifestPath -Force
}
New-Item -ItemType Directory -Path $StageDir -Force | Out-Null

# ─── Pacote estatico antes do compile ────────────────────────────────────
# A pasta e montada e a lista de arquivos calculada ANTES do compile, porque a
# allowlist entra no executavel por #Include: o que o Ahk2Exe embute e o que
# existe em disco no momento da compilacao. Montar depois faria o executavel
# carregar a allowlist da build anterior, e qualquer mudanca em docs/ ou nos
# documentos legais produziria um pacote que reprova a propria integridade sem
# erro de compilacao. Medido em 2026-10-09.
#
# O executavel NAO entra em $files: ele so existe depois do compile. Montar a
# pasta sem ele e o que mantem o EXE fora da allowlist por construcao, e nao por
# filtro.
New-Item -ItemType Directory -Path $DistributionDir -Force | Out-Null
foreach ($legalFile in @('COPYRIGHT', 'LICENSE', 'NOTICE.md')) {
    $sourcePath = Join-Path $ProjectRoot $legalFile
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw "Documento obrigatório da distribuição não encontrado: $sourcePath"
    }
    Copy-Item -LiteralPath $sourcePath -Destination $DistributionDir
}

# A pasta do runtime sai do mesmo caminho relativo da configuração que alimenta
# a allowlist: duas fontes para o nome da pasta divergiriam sem aviso.
$runtimeDependencyDir = Join-Path $DistributionDir (Split-Path $RuntimeDependencyRelative -Parent)
New-Item -ItemType Directory -Path $runtimeDependencyDir -Force | Out-Null
Copy-Item -LiteralPath $RuntimeDependencySource -Destination $runtimeDependencyDir

$runtimeManifest = @(
    [ordered]@{
        path = $RuntimeDependencyRelative.Replace('\', '/')
        sha256 = (Get-FileHash -LiteralPath $RuntimeDependencySource -Algorithm SHA256).Hash.ToLowerInvariant()
    }
)
foreach ($imageBlock in @('imagens_baixa', 'imagens_envio', 'imagens_mv', 'imagens_fechamento', 'imagens_tiss_xml', 'imagens_ffcv_remessa')) {
    foreach ($name in $Configuration.arquivos.$imageBlock.PSObject.Properties.Name) {
        $image = $Configuration.arquivos.$imageBlock.$name
        $imageSource = Join-Path $ProjectRoot $image.source
        if (-not (Test-Path -LiteralPath $imageSource -PathType Leaf)) {
            throw "Imagem runtime obrigatória não encontrada: $imageSource"
        }
        $imageDestination = Join-Path $DistributionDir $image.distribuicao
        $imageDirectory = Split-Path -Parent $imageDestination
        New-Item -ItemType Directory -Path $imageDirectory -Force | Out-Null
        Copy-Item -LiteralPath $imageSource -Destination $imageDestination
        $runtimeManifest += ,([ordered]@{
            path = $image.distribuicao.Replace('\', '/')
            sha256 = (Get-FileHash -LiteralPath $imageSource -Algorithm SHA256).Hash.ToLowerInvariant()
        })
    }
}

$docsSource = Join-Path $ProjectRoot 'docs'
if (Test-Path -LiteralPath $docsSource -PathType Container) {
    $distributionDocsDir = Join-Path $DistributionDir 'docs'
    New-Item -ItemType Directory -Path $distributionDocsDir -Force | Out-Null
    Get-ChildItem -LiteralPath $docsSource -Force | ForEach-Object {
        Copy-Item -LiteralPath $_.FullName -Destination $distributionDocsDir -Recurse
    }
}

function New-RuntimeImagesModule {
    param(
        [string]$OutputPath,
        [object[]]$Files
    )

    # A mesma varredura que alimenta o manifesto, nao uma segunda. Duas listas
    # divergiriam sem aviso, e a divergencia so apareceria quando um nome de
    # imagem mudasse no json e ninguem lembrasse de atualizar o probe.
    # Derivado de 2026-10-16: a lista escrita a mao no probe quebrou tres vezes
    # numa unica sessao de renomeacao de imagens.
    $imagens = @($Files | Where-Object { $_.path -like 'ImageSearch/*.png' } | ForEach-Object { $_.path.Replace('/', '\') })
    if ($imagens.Count -eq 0) {
        throw "Lista de imagens de runtime ficou vazia: nenhum PNG em $DistributionDir\ImageSearch"
    }

    $lines = @(
        '; Gerado automaticamente por tools/build-praxis.ps1.'
        '; Imagens de runtime que o MV procura por ImageSearch.'
        '; Derivada da mesma varredura do manifesto de integridade.'
        'global imagens_runtime := ['
    )
    foreach ($imagem in $imagens) {
        $escaped = $imagem.Replace("'", "''")
        $lines += "    '$escaped',"
    }
    $lines += ']'

    Write-AhkGeneratedFile -Path $OutputPath -Lines $lines
}

$files = @(Get-ChildItem -LiteralPath $DistributionDir -File -Recurse | ForEach-Object {
    $relativePath = $_.FullName.Substring($DistributionDir.Length).TrimStart('\').Replace('\', '/')
    [ordered]@{
        path = $relativePath
        sha256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    }
})
# Agora sim: com a lista fechada, a allowlist e escrita e so depois o compile a
# embute. Inverter estes dois passos reabre a defasagem que o bloco acima fecha.
New-RuntimeIntegrityModule -OutputPath $GeneratedIntegrityPath -Files $files
New-RuntimeImagesModule -OutputPath $GeneratedRuntimeImagesPath -Files $files

foreach ($generatedPath in @($GeneratedUiPath, $GeneratedIntegrityPath, $GeneratedVersionPath, $GeneratedRuntimeImagesPath)) {
    if (-not (Test-Path -LiteralPath $generatedPath -PathType Leaf)) {
        throw "Artefato AHK gerado obrigatorio nao encontrado: $generatedPath"
    }
}

$fileVersion = [regex]::Match($Version, '^\d+\.\d+\.\d+').Value + '.0'
$compileEntryPath = Join-Path $StageDir 'Praxis-Build.ahk'
# A versao tem fonte unica: o parametro -Version deste build. Daqui saem as tres saidas,
# sempre com o mesmo valor: o recurso do executavel, o artefato praxis_versao e o
# Praxis-build-manifest.json. VERSION.txt saiu do pacote por ser uma copia sem consumidor.
$compileEntryLines = @(
    ';@Ahk2Exe-SetName Praxis'
    ';@Ahk2Exe-SetDescription Praxis'
    ';@Ahk2Exe-SetCompanyName Iago Santana Lima'
    ';@Ahk2Exe-SetCopyright Copyright (c) 2026 Iago Santana Lima'
    ";@Ahk2Exe-SetVersion $fileVersion"
    "#Include `"$MainScript`""
)
Set-Content -LiteralPath $compileEntryPath -Value $compileEntryLines -Encoding UTF8

$compilerArguments = @(
    '/in', $compileEntryPath,
    '/out', $ExePath,
    '/icon', $IconPath,
    '/base', $autoHotkeyBase,
    '/silent'
)

Write-Host "==> Compilando Praxis v$Version" -ForegroundColor Cyan
try {
    $compileResult = Invoke-Ahk2Exe -Compiler $ahk2Exe -Arguments $compilerArguments -WorkingDirectory $StageDir
}
finally {
    if (Test-Path -LiteralPath $compileEntryPath) {
        Remove-Item -LiteralPath $compileEntryPath -Force
    }
}
if ($compileResult.exitCode -ne 0) {
    if ($compileResult.output) {
        Write-Host $compileResult.output -ForegroundColor DarkGray
    }
    throw "Ahk2Exe falhou com exit code $($compileResult.exitCode)."
}
if (-not (Test-Path -LiteralPath $ExePath -PathType Leaf)) {
    throw "Ahk2Exe terminou sem gerar o executável esperado: $ExePath"
}

$signingMethod = $null
if ($thumbprint) {
    $signArguments = @('sign', '/sha1', $thumbprint, '/s', $CertificateStoreName, '/fd', 'SHA256')
    if ($CertificateStoreLocation -eq 'LocalMachine') {
        $signArguments += '/sm'
    }
    if (-not [string]::IsNullOrWhiteSpace($TimestampUrl)) {
        $signArguments += @('/tr', $TimestampUrl, '/td', 'SHA256')
    }
    $signArguments += $ExePath

    Write-Host '==> Assinando executável' -ForegroundColor Cyan
    Invoke-ComandoExterno { & $signTool @signArguments } | Out-Null
    $signExitCode = $LASTEXITCODE
    if ($signExitCode -ne 0) {
        throw "signtool falhou com exit code $signExitCode."
    }
    $signingMethod = 'signtool'
}

$sourceCommit = $null
$sourceDirty = $null
if (Test-Path -LiteralPath (Join-Path $ProjectRoot '.git')) {
    $sourceStatus = @(Get-GitSourceStatus)
    $sourceCommit = (Invoke-Git -Arguments @('rev-parse', 'HEAD') | Select-Object -First 1).Trim()
    $sourceDirty = $sourceStatus.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace(($sourceStatus -join '').Trim())
}
$compilerVersion = $null
$compilerSha256 = $null
try {
    $compilerInfo = (Get-Item -LiteralPath $ahk2Exe).VersionInfo
    $compilerVersion = $compilerInfo.FileVersion
    $compilerSha256 = (Get-FileHash -LiteralPath $ahk2Exe -Algorithm SHA256).Hash.ToLowerInvariant()
}
catch {
    Write-Warning "Não foi possível ler a versão do compilador: $($_.Exception.Message)"
}

$manifest = [ordered]@{
    product = 'Praxis'
    version = $Version
    sourceCommit = $sourceCommit
    sourceDirty = $sourceDirty
    builtAtUtc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
    build = [ordered]@{
        bitness = 64
        compiler = [ordered]@{
            path = $ahk2Exe
            version = $compilerVersion
            sha256 = $compilerSha256
        }
        base = [ordered]@{
            path = $autoHotkeyBase
            version = (Get-Item -LiteralPath $autoHotkeyBase).VersionInfo.FileVersion
            sha256 = (Get-FileHash -LiteralPath $autoHotkeyBase -Algorithm SHA256).Hash.ToLowerInvariant()
        }
    }
    runtimeManifest = $runtimeManifest
    accessPolicy = [ordered]@{
        blockedWindowsUsers = $AccessPolicyBlockedUsers
        validUntil = $AccessPolicyValidUntil
    }
    signing = [ordered]@{
        signed = [bool]$thumbprint
        method = $signingMethod
        certificateThumbprint = $thumbprint
    }
    files = $files
}
$manifestJson = $manifest | ConvertTo-Json -Depth 6
$distributionManifestPath = Join-Path $DistributionDir $BuildManifestName
[System.IO.File]::WriteAllText($distributionManifestPath, $manifestJson, $Utf8NoBom)
[System.IO.File]::WriteAllText($ManifestPath, $manifestJson, $Utf8NoBom)
$policyPassword = Read-PraxisManifestPfxPassword -Password $policyPassword
$signerPath = Join-Path $ProjectRoot 'tools\assinar-praxis-manifest.ps1'
& $signerPath -ManifestPath $distributionManifestPath `
    -PfxPath $AccessPolicyPfxPath `
    -Password $policyPassword `
    -PublicKeyPath $AccessPolicyPublicKeyPath
$distributionSignaturePath = [System.IO.Path]::ChangeExtension($distributionManifestPath, '.sig')
$releaseSignaturePath = Join-Path $ReleaseRoot $BuildManifestSignatureName
Copy-Item -LiteralPath $distributionSignaturePath -Destination $releaseSignaturePath

# So agora o executavel pode entrar no pacote: ja foi compilado e assinado, e
# ele nunca entrou em $files nem na allowlist. Copiado antes do compile, ele
# entraria na lista por construcao e o hash do proprio alvo passaria a ser
# exigido antes de existir.
Copy-Item -LiteralPath $ExePath -Destination $DistributionDir

if (-not (Get-Command 'Compress-Archive' -ErrorAction SilentlyContinue)) {
    throw 'Compress-Archive não está disponível nesta versão do PowerShell; o ZIP portátil não pode ser gerado.'
}
Compress-Archive -Path (Join-Path $DistributionDir '*') -DestinationPath $ZipPath -CompressionLevel Optimal

Write-Host "==> Build concluído: $DistributionDir" -ForegroundColor Green
Write-Host "==> ZIP portátil: $ZipPath" -ForegroundColor Green
