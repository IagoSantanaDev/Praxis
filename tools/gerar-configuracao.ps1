[CmdletBinding()]
param(
    [switch]$Check
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$ConfigurationPath = Join-Path $ProjectRoot 'lib\base\configuracao.json'
$AhkOutputPath = Join-Path $ProjectRoot 'lib\base\configuracao.ahk'
$UiOutputPath = Join-Path $ProjectRoot 'lib\ui\index.html'
$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

function Require-String {
    param(
        [object]$Value,
        [string]$Name
    )

    if (($Value -isnot [string]) -or [string]::IsNullOrWhiteSpace($Value)) {
        throw "Configuracao invalida: '$Name' deve ser texto nao vazio."
    }
    return $Value
}

function Require-PositiveInteger {
    param(
        [object]$Value,
        [string]$Name
    )

    if ((($Value -isnot [int]) -and ($Value -isnot [long])) -or
        ($Value -lt [int]::MinValue) -or ($Value -gt [int]::MaxValue) -or
        ($Value -le 0)) {
        throw "Configuracao invalida: '$Name' deve ser inteiro positivo."
    }
    return [int]$Value
}

function Require-NonnegativeInteger {
    param(
        [object]$Value,
        [string]$Name
    )

    if ((($Value -isnot [int]) -and ($Value -isnot [long])) -or
        ($Value -lt [int]::MinValue) -or ($Value -gt [int]::MaxValue) -or
        ($Value -lt 0)) {
        throw "Configuracao invalida: '$Name' deve ser inteiro nao negativo."
    }
    return [int]$Value
}

function ConvertTo-AhkPropertySuffix {
    param([string]$Name)

    return (($Name -split '_') | ForEach-Object {
        $_.Substring(0, 1).ToUpperInvariant() + $_.Substring(1)
    }) -join ''
}

# As chaves listadas em baixa.prefixo_baixa mantem o prefixo Baixa; as demais
# sao usadas fora do fluxo de baixa e recebem o nome cru. A lista fica no JSON
# para o gerador nao decidir sozinho o que e do fluxo e o que e compartilhado.
function Get-PrefixoPropriedade {
    param(
        [object]$Configuration,
        [string]$Grupo,
        [string]$Nome
    )

    if (@($Configuration.baixa.prefixo_baixa.$Grupo) -contains $Nome) {
        return 'Baixa'
    }
    return ''
}

function ConvertTo-AhkLiteral {
    param([string]$Value)

    $escaped = $Value.Replace('`', '``').Replace('"', '`"')
    return '"' + $escaped + '"'
}

function ConvertTo-JsLiteral {
    param([object]$Value)

    return ConvertTo-Json -InputObject $Value -Compress -Depth 8
}

function ConvertTo-JsObject {
    param([object]$Value)

    $members = @(
        foreach ($property in $Value.PSObject.Properties) {
            '{0}: {1}' -f $property.Name, (ConvertTo-JsLiteral $property.Value)
        }
    )
    return '{ ' + ($members -join ', ') + ' }'
}

function Assert-RelativePath {
    param(
        [string]$Value,
        [string]$Name
    )

    if ([System.IO.Path]::IsPathRooted($Value) -or ($Value -match '(^|[\\/])\.\.([\\/]|$)')) {
        throw "Configuracao invalida: '$Name' deve ser caminho relativo e permanecer na base."
    }
}

if (-not (Test-Path -LiteralPath $ConfigurationPath -PathType Leaf)) {
    throw "Fonte de configuracao ausente: $ConfigurationPath"
}

$configuration = [System.IO.File]::ReadAllText($ConfigurationPath, $Utf8NoBom) | ConvertFrom-Json

$workspaceFolder = Require-String $configuration.pastas.trabalho 'pastas.trabalho'
$logsFolder = Require-String $configuration.pastas.logs 'pastas.logs'
$temporaryFolder = Require-String $configuration.pastas.temporarios 'pastas.temporarios'
$xmlFolder = Require-String $configuration.pastas.xml 'pastas.xml'
$uiPath = Require-String $configuration.arquivos.ui 'arquivos.ui'
$iconPath = Require-String $configuration.arquivos.icone 'arquivos.icone'
$integrityLogName = Require-String $configuration.arquivos.log_integridade 'arquivos.log_integridade'
$loaderDistribution = Require-String $configuration.arquivos.webview_loader.distribuicao 'arquivos.webview_loader.distribuicao'
$loaderSource = Require-String $configuration.arquivos.webview_loader.source 'arquivos.webview_loader.source'
# Imagens de runtime. Cada bloco diz de quem e a imagem (a tela ou o MV) e,
# dentro dele, o que a imagem prova.
$imagePaths = [ordered]@{}
foreach ($imageBlock in @('imagens_baixa', 'imagens_envio', 'imagens_mv', 'imagens_fechamento', 'imagens_tiss_xml', 'imagens_ffcv_remessa')) {
    $blockImages = $configuration.arquivos.$imageBlock
    if ($null -eq $blockImages) {
        throw "Configuracao invalida: 'arquivos.$imageBlock' ausente."
    }
    foreach ($name in $blockImages.PSObject.Properties.Name) {
        $image = $blockImages.$name
        $distribution = Require-String $image.distribuicao ("arquivos.$imageBlock.$name.distribuicao")
        $source = Require-String $image.source ("arquivos.$imageBlock.$name.source")
        Assert-RelativePath $distribution ("arquivos.$imageBlock.$name.distribuicao")
        Assert-RelativePath $source ("arquivos.$imageBlock.$name.source")
        $imageKey = $imageBlock.Replace('imagens_', '') + '.' + $name
        $imagePaths[$imageKey] = [ordered]@{
            Distribuicao = $distribution
            Source = $source
        }
    }
}
$language = Require-String $configuration.idioma 'idioma'
$utf8Name = Require-String $configuration.codificacao.utf8 'codificacao.utf8'
$windowTitle = Require-String $configuration.janela.titulo 'janela.titulo'
$backgroundColor = Require-String $configuration.janela.cor_fundo 'janela.cor_fundo'
$stopHotkey = Require-String $configuration.teclas.parada_macro 'teclas.parada_macro'

$handshakeTimeout = Require-PositiveInteger $configuration.tempos_ms.handshake_ui 'tempos_ms.handshake_ui'
$absenceStableWindow = Require-PositiveInteger $configuration.tempos_ms.ausencia_estavel 'tempos_ms.ausencia_estavel'
$controllerTimeout = Require-PositiveInteger $configuration.tempos_ms.controller_webview 'tempos_ms.controller_webview'
$handshakePoll = Require-PositiveInteger $configuration.tempos_ms.poll_handshake 'tempos_ms.poll_handshake'
$childConfirmTimeout = Require-PositiveInteger $configuration.tempos_ms.confirmacao_filho 'tempos_ms.confirmacao_filho'
$modalEnvioTimeout = Require-PositiveInteger $configuration.tempos_ms.timeout_modal_envio 'tempos_ms.timeout_modal_envio'
$tissXmlTimeout = Require-PositiveInteger $configuration.tempos_ms.timeout_tiss_xml 'tempos_ms.timeout_tiss_xml'
$clickImageWindow = Require-PositiveInteger $configuration.tempos_ms.verificacao_clique_imagem 'tempos_ms.verificacao_clique_imagem'
$controlWindow = Require-PositiveInteger $configuration.tempos_ms.verificacao_controle 'tempos_ms.verificacao_controle'
$htmlLimit = Require-PositiveInteger $configuration.limites.html_webview_bytes 'limites.html_webview_bytes'
$logLineLimit = Require-PositiveInteger $configuration.limites.linhas_log_ui 'limites.linhas_log_ui'
$retainedLogsLimit = Require-PositiveInteger $configuration.limites.logs_retidos_por_macro 'limites.logs_retidos_por_macro'
$rejectedValueDepthLimit = Require-PositiveInteger $configuration.limites.profundidade_valor_recusado 'limites.profundidade_valor_recusado'
$rejectedValueTextLimit = Require-PositiveInteger $configuration.limites.unidades_utf16_valor_recusado 'limites.unidades_utf16_valor_recusado'
$truncationMarkerLength = '[truncado]'.Length
if ($rejectedValueTextLimit -lt $truncationMarkerLength) {
    throw "Configuracao invalida: 'limites.unidades_utf16_valor_recusado' deve comportar o marcador [truncado]."
}
$windowWidth = Require-PositiveInteger $configuration.janela.largura 'janela.largura'
$windowHeight = Require-PositiveInteger $configuration.janela.altura 'janela.altura'
$minimumWindowWidth = Require-PositiveInteger $configuration.janela.largura_minima 'janela.largura_minima'
$ocrScale = Require-PositiveInteger $configuration.ocr.escala 'ocr.escala'
$baixaTimes = [ordered]@{}
foreach ($name in $configuration.baixa.tempos_ms.PSObject.Properties.Name) {
    $baixaTimes[$name] = Require-PositiveInteger $configuration.baixa.tempos_ms.$name ("baixa.tempos_ms.$name")
}
$baixaLimits = [ordered]@{}
foreach ($name in $configuration.baixa.limites.PSObject.Properties.Name) {
    $baixaLimits[$name] = Require-PositiveInteger $configuration.baixa.limites.$name ("baixa.limites.$name")
}
# Grupos de texto proprios; cada um vira o prefixo Texto<Grupo>* na classe gerada.
# O bloco 'baixa' mantem o prefixo que ja tinha.
$blocosDeTexto = @('baixa', 'mv', 'impressao', 'envio', 'ffcv_remessa', 'remessa', 'remessa_protocolo', 'unir_remessas', 'fechar_e_xml')
$textosPorGrupo = [ordered]@{}
foreach ($grupo in $blocosDeTexto) {
    $bloco = $configuration.PSObject.Properties[$grupo]
    if ($null -eq $bloco -or $null -eq $bloco.Value.PSObject.Properties['textos']) {
        throw "Configuracao invalida: bloco de texto '$grupo' sem 'textos'."
    }
    $textos = [ordered]@{}
    foreach ($name in $bloco.Value.textos.PSObject.Properties.Name) {
        $textos[$name] = Require-String $bloco.Value.textos.$name ("$grupo.textos.$name")
    }
    $textosPorGrupo[$grupo] = $textos
}
foreach ($grupo in $configuration.baixa.prefixo_baixa.PSObject.Properties.Name) {
    $existentes = $configuration.baixa.$grupo.PSObject.Properties.Name
    foreach ($name in @($configuration.baixa.prefixo_baixa.$grupo)) {
        if ($existentes -notcontains $name) {
            throw "Configuracao invalida: 'baixa.prefixo_baixa.$grupo' lista '$name', ausente em 'baixa.$grupo'."
        }
    }
}

foreach ($path in @(
    @{ Value = $uiPath; Name = 'arquivos.ui' },
    @{ Value = $iconPath; Name = 'arquivos.icone' },
    @{ Value = $loaderDistribution; Name = 'arquivos.webview_loader.distribuicao' },
    @{ Value = $loaderSource; Name = 'arquivos.webview_loader.source' }
)) {
    Assert-RelativePath $path.Value $path.Name
}

if ($minimumWindowWidth -gt $windowWidth) {
    throw 'Configuracao invalida: janela.largura_minima nao pode exceder janela.largura.'
}
if (($handshakeTimeout -lt $handshakePoll) -or ($controllerTimeout -le 0)) {
    throw 'Configuracao invalida: tempos de handshake/controller inconsistentes.'
}
if ((@($configuration.contrato.ordem_severidade).Count -ne @($configuration.contrato.niveis_item.PSObject.Properties).Count)) {
    throw 'Configuracao invalida: ordem_severidade deve enumerar todos os niveis_item.'
}

$ahkProperties = [ordered]@{
    ArquivoLogIntegridade = $integrityLogName
    AusenciaEstavelMs = $absenceStableWindow
    TimeoutHandshakeMs = $handshakeTimeout
    TimeoutControllerWebViewMs = $controllerTimeout
    IntervaloHandshakeMs = $handshakePoll
    ConfirmacaoEncerramentoFilhoMs = $childConfirmTimeout
    TimeoutModalEnvioMs = $modalEnvioTimeout
    TimeoutTissXmlMs = $tissXmlTimeout
    VerificacaoCliqueImagemMs = $clickImageWindow
    VerificacaoControleMs = $controlWindow
    LimiteHtmlWebViewBytes = $htmlLimit
    LimiteProfundidadeValorRecusado = $rejectedValueDepthLimit
    LimiteLogsRetidosPorMacro = $retainedLogsLimit
    LimiteUnidadesUtf16ValorRecusado = $rejectedValueTextLimit
    TituloJanela = $windowTitle
    LarguraJanela = $windowWidth
    AlturaJanela = $windowHeight
    LarguraMinimaJanela = $minimumWindowWidth
    CorFundoJanela = $backgroundColor
    TeclaPararMacro = $stopHotkey
    CodigoSaidaSucesso = Require-NonnegativeInteger $configuration.codigos_saida.sucesso 'codigos_saida.sucesso'
    CodigoSaidaFalhaPartida = Require-NonnegativeInteger $configuration.codigos_saida.falha_partida 'codigos_saida.falha_partida'
    CodigoSaidaArgumentoInvalido = Require-NonnegativeInteger $configuration.codigos_saida.argumento_invalido 'codigos_saida.argumento_invalido'
    CodigoSaidaFalhaIntegridade = Require-NonnegativeInteger $configuration.codigos_saida.falha_integridade 'codigos_saida.falha_integridade'
    Idioma = $language
    EscalaOcr = $ocrScale
    CodificacaoUtf8 = $utf8Name
}
foreach ($name in $baixaTimes.Keys) {
    $prefixo = Get-PrefixoPropriedade $configuration 'tempos_ms' $name
    $propertyName = $prefixo + (ConvertTo-AhkPropertySuffix $name)
    $ahkProperties[$propertyName] = $baixaTimes[$name]
}
foreach ($name in $baixaLimits.Keys) {
    $prefixo = Get-PrefixoPropriedade $configuration 'limites' $name
    $propertyName = $prefixo + (ConvertTo-AhkPropertySuffix $name)
    $ahkProperties[$propertyName] = $baixaLimits[$name]
}
foreach ($grupo in $textosPorGrupo.Keys) {
    $prefixoTexto = 'Texto' + (ConvertTo-AhkPropertySuffix $grupo)
    foreach ($name in $textosPorGrupo[$grupo].Keys) {
        $ahkProperties[$prefixoTexto + (ConvertTo-AhkPropertySuffix $name)] = $textosPorGrupo[$grupo][$name]
    }
}

foreach ($name in $configuration.contrato.estados.PSObject.Properties.Name) {
    $propertyName = 'Estado' + (ConvertTo-AhkPropertySuffix $name)
    $ahkProperties[$propertyName] = $configuration.contrato.estados.$name
}
foreach ($name in $configuration.contrato.categorias_fim.PSObject.Properties.Name) {
    $propertyName = 'Categoria' + (ConvertTo-AhkPropertySuffix $name)
    $ahkProperties[$propertyName] = $configuration.contrato.categorias_fim.$name
}
foreach ($name in $configuration.contrato.niveis_registro.PSObject.Properties.Name) {
    $propertyName = 'NivelRegistro' + (ConvertTo-AhkPropertySuffix $name)
    $ahkProperties[$propertyName] = $configuration.contrato.niveis_registro.$name
}
foreach ($name in $configuration.contrato.niveis_item.PSObject.Properties.Name) {
    $propertyName = 'NivelItem' + (ConvertTo-AhkPropertySuffix $name)
    $ahkProperties[$propertyName] = $configuration.contrato.niveis_item.$name
}
foreach ($name in $configuration.contrato.tipos_parametro.PSObject.Properties.Name) {
    $propertyName = 'TipoParametro' + (ConvertTo-AhkPropertySuffix $name)
    $ahkProperties[$propertyName] = $configuration.contrato.tipos_parametro.$name
}
foreach ($name in $configuration.contrato.mensagens.PSObject.Properties.Name) {
    # etapa permanece no contrato da UI, sem mensagem produzida pela AHK.
    if ($name -eq 'etapa') {
        continue
    }
    $propertyName = 'Mensagem' + (ConvertTo-AhkPropertySuffix $name)
    $ahkProperties[$propertyName] = $configuration.contrato.mensagens.$name
}

# Caminhos resolvidos, compostos pelo gerador: os segmentos relativos continuam
# no JSON para o build, e a classe devolve o caminho de runtime pronto.
# A_ScriptDir e a base nos dois modos (source e executavel), como 1.9 decide.
$ahkPaths = [ordered]@{
    PastaTrabalho = 'A_MyDocuments "\" ' + (ConvertTo-AhkLiteral $workspaceFolder)
    PastaLogs = 'Configuracao.PastaTrabalho "\" ' + (ConvertTo-AhkLiteral $logsFolder)
    PastaTemporarios = 'A_Temp "\" ' + (ConvertTo-AhkLiteral $temporaryFolder)
    PastaXml = 'Configuracao.PastaTrabalho "\" ' + (ConvertTo-AhkLiteral $xmlFolder)
    PastaAplicacao = 'A_ScriptDir'
    CaminhoUi = 'Configuracao.PastaAplicacao "\" ' + (ConvertTo-AhkLiteral $uiPath)
    CaminhoLoaderDistribuicao = 'Configuracao.PastaAplicacao "\" ' + (ConvertTo-AhkLiteral $loaderDistribution)
    CaminhoLoaderSource = 'Configuracao.PastaAplicacao "\" ' + (ConvertTo-AhkLiteral $loaderSource)
    CaminhoLogIntegridade = 'Configuracao.PastaLogs "\" Configuracao.ArquivoLogIntegridade'
}
$ahkImageMapEntries = @(
    foreach ($entry in $imagePaths.GetEnumerator()) {
        '{0}, [{1}, {2}]' -f (ConvertTo-AhkLiteral $entry.Key),
            (ConvertTo-AhkLiteral $entry.Value.Source),
            (ConvertTo-AhkLiteral $entry.Value.Distribuicao)
    }
) -join ",`r`n        "

$ahkLines = @(
    '; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.'
    '; Gerado por tools/gerar-configuracao.ps1 a partir de configuracao.json.'
    'class Configuracao {'
    '    ; Caminhos resolvidos: segmentos relativos ficam no JSON para o build.'
    '    static CaminhosImagem := Map('
    ('        ' + $ahkImageMapEntries)
    '    )'
    foreach ($path in $ahkPaths.GetEnumerator()) {
        '    static {0} => {1}' -f $path.Key, $path.Value
    }
    foreach ($property in $ahkProperties.GetEnumerator()) {
        if ($property.Value -is [string]) {
            $literal = ConvertTo-AhkLiteral $property.Value
        } else {
            $literal = [string]$property.Value
        }
        '    static {0} => {1}' -f $property.Key, $literal
    }
)
$ahkLines += '}'
$expectedAhk = ($ahkLines -join "`r`n") + "`r`n"

$contract = $configuration.contrato
$uiLines = @(
    'const CONTRATO = Object.freeze({'
    ('  idioma: {0},' -f (ConvertTo-JsLiteral $language))
    ('  estados: Object.freeze({0}),' -f (ConvertTo-JsObject $contract.estados))
    ('  categorias_fim: Object.freeze({0}),' -f (ConvertTo-JsObject $contract.categorias_fim))
    ('  niveis_registro: Object.freeze({0}),' -f (ConvertTo-JsObject $contract.niveis_registro))
    ('  niveis_item: Object.freeze({0}),' -f (ConvertTo-JsObject $contract.niveis_item))
    ('  ordem_severidade: Object.freeze({0}),' -f (ConvertTo-JsLiteral $contract.ordem_severidade))
    ('  tipos_parametro: Object.freeze({0}),' -f (ConvertTo-JsObject $contract.tipos_parametro))
    ('  mensagens: Object.freeze({0})' -f (ConvertTo-JsObject $contract.mensagens))
    '});'
    ('const TETO_LINHAS = {0};' -f $logLineLimit)
)

$rawUi = [System.IO.File]::ReadAllText($UiOutputPath, $Utf8NoBom)
$eol = if ($rawUi.Contains("`r`n")) { "`r`n" } else { "`n" }
$startMarker = '// CONFIGURACAO:INICIO'
$endMarker = '// CONFIGURACAO:FIM'
if ([regex]::Matches($rawUi, [regex]::Escape($startMarker)).Count -ne 1 -or
    [regex]::Matches($rawUi, [regex]::Escape($endMarker)).Count -ne 1) {
    throw 'A UI deve conter exatamente um par de marcadores da configuracao gerada.'
}
$startIndex = $rawUi.IndexOf($startMarker, [System.StringComparison]::Ordinal)
if ($startIndex -lt 0) {
    throw 'Marcador inicial da configuracao gerada nao encontrado.'
}
$startEnd = $rawUi.IndexOf($eol, $startIndex, [System.StringComparison]::Ordinal)
if ($startEnd -lt 0) {
    throw 'Marcadores da configuracao gerada estao fora de ordem ou sem quebra de linha.'
}
$endIndex = $rawUi.IndexOf($endMarker, $startEnd, [System.StringComparison]::Ordinal)
if ($endIndex -lt 0) {
    throw 'Marcadores da configuracao gerada estao fora de ordem ou sem quebra de linha.'
}

$uiBlock = $uiLines -join $eol
$expectedUi = $rawUi.Substring(0, $startEnd + $eol.Length) +
    $uiBlock + $eol + $rawUi.Substring($endIndex)
# O terminador de linha entra no padrao e volta na substituicao: casar apenas
# ate o `$` faria o Replace reescrever a linha sem o CR, deixando um LF solto em
# arquivo CRLF e fazendo o -Check acusar dessincronizacao em arvore limpa.
$htmlLanguagePattern = '(?m)^<html lang="[^"]+">(\r?\n|$)'
$htmlTagMatches = [regex]::Matches($expectedUi, $htmlLanguagePattern)
if ($htmlTagMatches.Count -ne 1) {
    throw 'A UI deve conter exatamente uma tag html com atributo lang para sincronizar.'
}
$expectedUi = [regex]::Replace(
    $expectedUi,
    $htmlLanguagePattern,
    ('<html lang="' + $language + '">$1'),
    1
)

if ($Check) {
    $actualAhk = if (Test-Path -LiteralPath $AhkOutputPath -PathType Leaf) {
        [System.IO.File]::ReadAllText($AhkOutputPath, $Utf8NoBom)
    } else { $null }
    if ($actualAhk -cne $expectedAhk) {
        throw 'lib/base/configuracao.ahk esta ausente ou dessincronizado; execute tools/gerar-configuracao.ps1.'
    }
    if ($rawUi -cne $expectedUi) {
        throw 'O bloco gerado ou o idioma de lib/ui/index.html esta dessincronizado; execute tools/gerar-configuracao.ps1.'
    }
    Write-Host 'OK: configuracao.json, configuracao.ahk e contrato da UI sincronizados.'
    exit 0
}

[System.IO.File]::WriteAllText($AhkOutputPath, $expectedAhk, $Utf8NoBom)
[System.IO.File]::WriteAllText($UiOutputPath, $expectedUi, $Utf8NoBom)
Write-Host 'Configuracao AHK e bloco contratual da UI gerados.'
