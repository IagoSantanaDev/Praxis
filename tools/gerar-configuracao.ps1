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

# A unidade de um bloco de tempo mora no NOME do bloco, `tempos_ms`, e o
# gerador a propaga para o nome da propriedade. Antes desta regra os dois
# blocos divergiam: o de topo escrevia os nomes a mao e saia com `Ms`
# (AusenciaEstavelMs, TimeoutHandshakeMs), enquanto `baixa.tempos_ms` passava
# pelo gerador mecanico e saia sem (TimeoutTela, PollEspera). Com o sufixo
# virando regra do bloco, nenhum dos dois pode perder a unidade de novo.
# O preco, aceito em 2026-10-19: 179 call sites renomeados e nomes carregados
# (PollEsperaMs, AssentamentoTeclaMs). O bloco `baixa.tempos_ms` casa por
# `-like` porque o nome dele tem prefixo de tela.
function Get-SufixoUnidade {
    param([string]$Grupo)

    if ($Grupo -like 'tempos_ms*') {
        return 'Ms'
    }
    return ''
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
$xmlFolder = Require-String $configuration.pastas.xml 'pastas.xml'
$spreadsheetsFolder = Require-String $configuration.pastas.planilhas 'pastas.planilhas'
Assert-RelativePath $spreadsheetsFolder 'pastas.planilhas'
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

$topTimes = [ordered]@{}
foreach ($name in $configuration.tempos_ms.PSObject.Properties.Name) {
    $topTimes[$name] = Require-PositiveInteger $configuration.tempos_ms.$name ("tempos_ms.$name")
}
$htmlLimit = Require-PositiveInteger $configuration.limites.html_webview_bytes 'limites.html_webview_bytes'
$logLineLimit = Require-PositiveInteger $configuration.limites.linhas_log_ui 'limites.linhas_log_ui'
$visibleLabelNumbers = Require-PositiveInteger $configuration.log_ui.numeros_visiveis_no_rotulo 'log_ui.numeros_visiveis_no_rotulo'
$labelEllipsis = Require-String $configuration.log_ui.reticencias_no_rotulo 'log_ui.reticencias_no_rotulo'
$retainedLogsLimit = Require-PositiveInteger $configuration.limites.logs_retidos_por_macro 'limites.logs_retidos_por_macro'
$retainedUnirRemessasReportsLimit = Require-PositiveInteger $configuration.limites.relatorios_unir_remessas_retidos 'limites.relatorios_unir_remessas_retidos'
$rejectedValueDepthLimit = Require-PositiveInteger $configuration.limites.profundidade_valor_recusado 'limites.profundidade_valor_recusado'
$rejectedValueTextLimit = Require-PositiveInteger $configuration.limites.unidades_utf16_valor_recusado 'limites.unidades_utf16_valor_recusado'
$truncationMarkerLength = '[truncado]'.Length
if ($rejectedValueTextLimit -lt $truncationMarkerLength) {
    throw "Configuracao invalida: 'limites.unidades_utf16_valor_recusado' deve comportar o marcador [truncado]."
}
$windowWidth = Require-PositiveInteger $configuration.janela.largura 'janela.largura'
$windowHeight = Require-PositiveInteger $configuration.janela.altura 'janela.altura'
$minimumWindowWidth = Require-PositiveInteger $configuration.janela.largura_minima 'janela.largura_minima'
$windowCornerRadius = Require-PositiveInteger $configuration.janela.raio_cantos 'janela.raio_cantos'
$ocrScale = Require-PositiveInteger $configuration.ocr.escala 'ocr.escala'
# Tolerancia de cor de toda busca por imagem. As cinco imagens que falhavam em
# outros PCs tem texto navy (000066) sobre cinza (C0C0C0): o desvio de cor
# dessas maquinas (luz noturna, perfil de cor) desloca justamente esse par,
# enquanto preto e branco quase nao mudam — e sao as imagens que sempre
# funcionaram. A tolerancia precisa cobrir esse desvio sem apagar a diferenca
# entre navy e preto, que e de 102 por canal.
$imageVariation = Require-NonnegativeInteger $configuration.imagem.variacao 'imagem.variacao'
if ($imageVariation -gt 100) {
    throw "Configuracao invalida: 'imagem.variacao' deve estar entre 0 e 100 para nao confundir o texto navy (000066) com o preto (recebido: $imageVariation)."
}
# Cor de fundo que a busca trata como curinga (`*Trans`), por arquivo. E dado
# da imagem, nao regra: quem decide se o fundo conta e o que a imagem prova.
$imageTransparencies = [ordered]@{}
if ($configuration.imagem.PSObject.Properties.Name -contains 'transparencias') {
    foreach ($fileName in $configuration.imagem.transparencias.PSObject.Properties.Name) {
        $color = Require-String $configuration.imagem.transparencias.$fileName ("imagem.transparencias.$fileName")
        if ($color -notmatch '^[0-9A-Fa-f]{6}$') {
            throw "Configuracao invalida: 'imagem.transparencias.$fileName' deve ser uma cor RGB de seis digitos hexadecimais (recebido: $color)."
        }
        $imageTransparencies[$fileName] = $color.ToUpperInvariant()
    }
}
$declaredImageFiles = @{}
foreach ($entry in $imagePaths.Values) {
    $declaredImageFiles[(Split-Path $entry.Distribuicao -Leaf)] = $true
}
foreach ($fileName in $imageTransparencies.Keys) {
    if (-not $declaredImageFiles.ContainsKey($fileName)) {
        throw "Configuracao invalida: 'imagem.transparencias.$fileName' nao corresponde a nenhuma imagem declarada."
    }
}
# Regiao de busca declarada por imagem. A tabela nomeada evita repetir a regra
# em cada arquivo. A medida do client e lida na hora: `client` e a area
# toda; `base` ancora pela altura; `topo` usa topo e altura. `esquerda` e
# `direita` opcionais sao limites X absolutos no Client.
$temRegioes = $configuration.imagem.PSObject.Properties.Name -contains 'regioes'
$temRegioesPorImagem = $configuration.imagem.PSObject.Properties.Name -contains 'regioes_por_imagem'
if ($temRegioes -ne $temRegioesPorImagem) {
    $ausente = if ($temRegioes) { 'imagem.regioes_por_imagem' } else { 'imagem.regioes' }
    throw "Configuracao invalida: '$ausente' ausente."
}
$imageRegionRules = [ordered]@{}
$imageRegionByFile = [ordered]@{}
if ($temRegioes) {
    foreach ($nomeRegiao in $configuration.imagem.regioes.PSObject.Properties.Name) {
        $regra = $configuration.imagem.regioes.$nomeRegiao
        $temAncora = $regra.PSObject.Properties.Name -contains 'ancora'
        $temRetangulo = $regra.PSObject.Properties.Name -contains 'retangulo'
        if ($temAncora -eq $temRetangulo) {
            throw "Configuracao invalida: 'imagem.regioes.$nomeRegiao' deve ter 'ancora' ou 'retangulo'."
        }
        if ($temRetangulo) {
            $retangulo = @($regra.retangulo)
            if ($retangulo.Count -ne 4) {
                throw "Configuracao invalida: 'imagem.regioes.$nomeRegiao.retangulo' deve ter quatro inteiros nao negativos."
            }
            $valores = @()
            foreach ($indice in 0..3) {
                $valores += Require-NonnegativeInteger $retangulo[$indice] ("imagem.regioes.$nomeRegiao.retangulo[$indice]")
            }
            if (($valores[0] -ge $valores[2]) -or ($valores[1] -ge $valores[3])) {
                throw "Configuracao invalida: 'imagem.regioes.$nomeRegiao.retangulo' deve ter x1<x2 e y1<y2."
            }
            $imageRegionRules[$nomeRegiao] = [ordered]@{ Retangulo = $valores }
            continue
        }

        $ancora = Require-String $regra.ancora ("imagem.regioes.$nomeRegiao.ancora")
        if ($ancora -notin @('base', 'client', 'topo')) {
            throw "Configuracao invalida: 'imagem.regioes.$nomeRegiao.ancora' desconhecida (recebido: $ancora)."
        }
        $descritor = [ordered]@{ Ancora = $ancora }
        if ($ancora -ne 'client') {
            if ($ancora -eq 'topo') {
                $descritor.Topo = Require-NonnegativeInteger $regra.topo ("imagem.regioes.$nomeRegiao.topo")
            }
            $descritor.Altura = Require-PositiveInteger $regra.altura ("imagem.regioes.$nomeRegiao.altura")
            if ($regra.PSObject.Properties.Name -contains 'esquerda') {
                $descritor.Esquerda = Require-NonnegativeInteger $regra.esquerda ("imagem.regioes.$nomeRegiao.esquerda")
            }
            if ($regra.PSObject.Properties.Name -contains 'direita') {
                $descritor.Direita = Require-PositiveInteger $regra.direita ("imagem.regioes.$nomeRegiao.direita")
            }
            $x1 = if ($descritor.Contains('Esquerda')) { $descritor.Esquerda } else { 0 }
            $x2 = if ($descritor.Contains('Direita')) { $descritor.Direita } else { [int]::MaxValue }
            if ($x1 -ge $x2) {
                throw "Configuracao invalida: 'imagem.regioes.$nomeRegiao' deve ter esquerda menor que direita."
            }
        }
        $imageRegionRules[$nomeRegiao] = $descritor
    }
    $regioesUsadas = @{}
    foreach ($arquivoImagem in $configuration.imagem.regioes_por_imagem.PSObject.Properties.Name) {
        $nomeRegiao = Require-String $configuration.imagem.regioes_por_imagem.$arquivoImagem ("imagem.regioes_por_imagem.$arquivoImagem")
        if (-not $imageRegionRules.Contains($nomeRegiao)) {
            throw "Configuracao invalida: 'imagem.regioes_por_imagem.$arquivoImagem' referencia regiao inexistente."
        }
        if (-not $declaredImageFiles.ContainsKey($arquivoImagem)) {
            throw "Configuracao invalida: 'imagem.regioes_por_imagem.$arquivoImagem' nao corresponde a nenhuma imagem declarada."
        }
        $regioesUsadas[$nomeRegiao] = $true
        $imageRegionByFile[$arquivoImagem] = $imageRegionRules[$nomeRegiao]
    }
    foreach ($arquivoImagem in $declaredImageFiles.Keys) {
        if (-not $imageRegionByFile.Contains($arquivoImagem)) {
            throw "Configuracao invalida: 'imagem.regioes_por_imagem' nao declara regiao para $arquivoImagem."
        }
    }
    foreach ($nomeRegiao in $imageRegionRules.Keys) {
        if (-not $regioesUsadas.ContainsKey($nomeRegiao)) {
            throw "Configuracao invalida: 'imagem.regioes.$nomeRegiao' nao e usada por nenhuma imagem."
        }
    }
}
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
# CreateRoundRectRgn recebe o diametro da elipse dos cantos; metade da altura
# ja e um semicirculo, e um diametro maior deforma o recorte.
if ((2 * $windowCornerRadius) -gt $windowHeight) {
    throw 'Configuracao invalida: janela.raio_cantos nao pode passar de metade de janela.altura.'
}
if (($topTimes.timeout_handshake -lt $topTimes.poll_handshake) -or ($topTimes.timeout_controller_webview -le 0)) {
    throw 'Configuracao invalida: tempos de handshake/controller inconsistentes.'
}
if ((@($configuration.contrato.ordem_severidade).Count -ne @($configuration.contrato.niveis_item.PSObject.Properties).Count)) {
    throw 'Configuracao invalida: ordem_severidade deve enumerar todos os niveis_item.'
}

$ahkProperties = [ordered]@{
    ArquivoLogIntegridade = $integrityLogName
    LimiteHtmlWebViewBytes = $htmlLimit
    LimiteProfundidadeValorRecusado = $rejectedValueDepthLimit
    LimiteLogsRetidosPorMacro = $retainedLogsLimit
    LimiteRelatoriosUnirRemessasRetidos = $retainedUnirRemessasReportsLimit
    LimiteUnidadesUtf16ValorRecusado = $rejectedValueTextLimit
    TituloJanela = $windowTitle
    LarguraJanela = $windowWidth
    AlturaJanela = $windowHeight
    LarguraMinimaJanela = $minimumWindowWidth
    RaioCantosJanela = $windowCornerRadius
    CorFundoJanela = $backgroundColor
    TeclaPararMacro = $stopHotkey
    CodigoSaidaSucesso = Require-NonnegativeInteger $configuration.codigos_saida.sucesso 'codigos_saida.sucesso'
    CodigoSaidaFalhaPartida = Require-NonnegativeInteger $configuration.codigos_saida.falha_partida 'codigos_saida.falha_partida'
    CodigoSaidaArgumentoInvalido = Require-NonnegativeInteger $configuration.codigos_saida.argumento_invalido 'codigos_saida.argumento_invalido'
    CodigoSaidaFalhaIntegridade = Require-NonnegativeInteger $configuration.codigos_saida.falha_integridade 'codigos_saida.falha_integridade'
    Idioma = $language
    EscalaOcr = $ocrScale
    ImagemVariacao = $imageVariation
    CodificacaoUtf8 = $utf8Name
}
$sufixoMs = Get-SufixoUnidade 'tempos_ms'
foreach ($name in $topTimes.Keys) {
    $ahkProperties[(ConvertTo-AhkPropertySuffix $name) + $sufixoMs] = $topTimes[$name]
}
foreach ($name in $baixaTimes.Keys) {
    $prefixo = Get-PrefixoPropriedade $configuration 'tempos_ms' $name
    $ahkProperties[$prefixo + (ConvertTo-AhkPropertySuffix $name) + $sufixoMs] = $baixaTimes[$name]
}
foreach ($name in $baixaLimits.Keys) {
    $prefixo = Get-PrefixoPropriedade $configuration 'limites' $name
    $ahkProperties[$prefixo + (ConvertTo-AhkPropertySuffix $name)] = $baixaLimits[$name]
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
    PastaXml = 'Configuracao.PastaTrabalho "\" ' + (ConvertTo-AhkLiteral $xmlFolder)
    PastaPlanilhas = 'Configuracao.PastaTrabalho "\" ' + (ConvertTo-AhkLiteral $spreadsheetsFolder)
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
$ahkTransparencyEntries = @(
    foreach ($entry in $imageTransparencies.GetEnumerator()) {
        '{0}, {1}' -f (ConvertTo-AhkLiteral $entry.Key), (ConvertTo-AhkLiteral $entry.Value)
    }
) -join ",`r`n        "
$ahkImageRegionEntries = @(
    foreach ($entry in $imageRegionByFile.GetEnumerator()) {
        $regra = $entry.Value
        if ($regra.Contains('Retangulo')) {
            '{0}, Map("retangulo", [{1}])' -f (ConvertTo-AhkLiteral $entry.Key),
                ($regra.Retangulo -join ', ')
        } else {
            $pares = @('"ancora", "{0}"' -f $regra.Ancora)
            foreach ($chave in @('Topo', 'Altura', 'Esquerda', 'Direita')) {
                if ($regra.Contains($chave)) {
                    $pares += '"{0}", {1}' -f $chave.ToLowerInvariant(), $regra[$chave]
                }
            }
            '{0}, Map({1})' -f (ConvertTo-AhkLiteral $entry.Key), ($pares -join ', ')
        }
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
    if ($ahkTransparencyEntries) {
        '    ; Cor de fundo que a busca trata como curinga, por arquivo.'
        '    static TransparenciaImagem := Map('
        ('        ' + $ahkTransparencyEntries)
        '    )'
    } else {
        '    static TransparenciaImagem := Map()'
    }
    if ($ahkImageRegionEntries) {
        '    ; Regiao de busca de cada imagem, em coordenadas client. "ancora" = base ou'
        '    ; topo monta o retangulo da medida do client; "client" e a area toda.'
        '    static RegiaoImagem := Map('
        ('        ' + $ahkImageRegionEntries)
        '    )'
    } else {
        '    static RegiaoImagem := Map()'
    }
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
    ('const NUMEROS_VISIVEIS_NO_ROTULO = {0};' -f $visibleLabelNumbers)
    ('const RETICENCIAS_NO_ROTULO = {0};' -f (ConvertTo-JsLiteral $labelEllipsis))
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
