; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Regras que so servem ao macro de protocolacao de documentos: o que muda por
; tipo de envio, a leitura do .csv do relatorio e o agrupamento por remessa.
; As telas do envio e do relatorio nao conhecem nada disto.

; ─── O que muda por tipo ───────────────────────────────────────────────────
; Origem: "Para macro de Protocolação de Documentos.txt" e os dois .csv medidos.
; A chave interna e a mesma que ENVIO_TIPO_ROTULOS usa na tela do envio; o texto
; do combo da tela continua la, e o texto que o operador ve no formulario
; continua no manifesto.

RegrasPorTipoProtocolacaoDocumentos() {
    return Map(
        "ambulatorial", Map(
            "downs", 121,
            "rotulo", "RELATÓRIO DE ATENDIMENTOS DAS REMESSAS AMBULATORIAIS",
            "nome_arquivo", "envio_ambulatorial",
            "coluna_conta", "CD_REG_AMB"
        ),
        "hospitalar", Map(
            "downs", 177,
            "rotulo", "CONSULTA REMESSA E MAQUINETA DAS CONTAS DE INTERNAÇÃO",
            "nome_arquivo", "envio_hospitalar",
            "coluna_conta", "CONTA"
        )
    )
}

RegraProtocolacaoDocumentos(tipo) {
    regras := RegrasPorTipoProtocolacaoDocumentos()
    if !(tipo is String) || !regras.Has(tipo)
        throw ValueError("Tipo de envio inválido (recebido: "
            DescreverValorRecusado(tipo) ")", "RegraProtocolacaoDocumentos", tipo)
    return regras[tipo]
}

; O select entrega o texto da opcao; a chave interna e esse texto em minusculas,
; para que a letra e o texto do MV nunca atravessem o manifesto.
ChaveTipoProtocolacaoDocumentos(texto) {
    if Type(texto) != "String"
        throw ValueError("Tipo de envio inválido (recebido: "
            DescreverValorRecusado(texto) ")", "ChaveTipoProtocolacaoDocumentos", texto)

    chave := StrLower(Trim(texto))
    if !RegrasPorTipoProtocolacaoDocumentos().Has(chave)
        throw ValueError("Tipo de envio inválido (recebido: "
            DescreverValorRecusado(texto) ")", "ChaveTipoProtocolacaoDocumentos", texto)
    return chave
}

; ─── Entrada do operador ───────────────────────────────────────────────────

; A lista inteira e conferida antes de o FFCV ser tocado: remessa com letra
; viraria um filtro silencioso no relatorio, e remessa repetida faria a mesma
; remessa ser contada duas vezes. A ordem digitada e preservada porque e ela
; que decide a ordem dos grupos de envio.
ValidarListaRemessasProtocolacao(texto) {
    if Type(texto) != "String" || Trim(texto) = ""
        throw ValueError("Informe ao menos uma remessa (recebido: "
            DescreverValorRecusado(texto) ")", "ValidarListaRemessasProtocolacao", texto)

    remessas := []
    vistas := Map()
    for bruto in StrSplit(texto, ",") {
        remessa := Trim(bruto)
        if (remessa = "")
            continue
        if !RegExMatch(remessa, "^\d{6,}$")
            throw ValueError("Remessa deve conter somente dígitos e no mínimo 6 dígitos (recebido: "
                DescreverValorRecusado(remessa) ")", "ValidarListaRemessasProtocolacao", remessa)
        if vistas.Has(remessa)
            throw ValueError("A lista contém remessa repetida (recebido: "
                DescreverValorRecusado(remessa) ")", "ValidarListaRemessasProtocolacao", remessa)
        vistas[remessa] := true
        remessas.Push(remessa)
    }

    if !remessas.Length
        throw ValueError("Informe ao menos uma remessa (recebido: "
            DescreverValorRecusado(texto) ")", "ValidarListaRemessasProtocolacao", texto)
    return remessas
}

ValidarSetorProtocolacaoDocumentos(rotulo, valor) {
    if Type(valor) != "String" || !RegExMatch(Trim(valor), "^\d+$")
        throw ValueError(rotulo " inválido (recebido: "
            DescreverValorRecusado(valor) ")", "ValidarSetorProtocolacaoDocumentos", valor)
    return Trim(valor)
}

; ─── Leitura do relatorio ──────────────────────────────────────────────────

; O separador e ";", o cabecalho e a primeira linha e a coluna da conta e a do
; tipo: nos dois relatorios medidos a conta aparece em posicoes diferentes
; (CD_REG_AMB na sexta, CONTA na oitava), e ler por posicao fixa mandaria a
; conta errada para o protocolo sem nenhum sinal na tela.
LerContasPorRemessa(caminhoCsv, colunaConta) {
    if !FileExist(caminhoCsv)
        throw Error("Arquivo de contas não encontrado: " caminhoCsv, "LerContasPorRemessa")

    ; O .csv do MV chega com BOM e FileRead em "UTF-8" o descarta: medido em
    ; 2.0.30, o mesmo arquivo lido como "RAW" gruda o BOM no nome da primeira
    ; coluna e a busca por CD_REMESSA não acha.
    conteudo := FileRead(caminhoCsv, Configuracao.CodificacaoUtf8)
    linhas := StrSplit(StrReplace(StrReplace(conteudo, "`r`n", "`n"), "`r", "`n"), "`n")
    cabecalho := StrSplit(linhas[1], ";")
    indiceConta := IndiceColunaCsv(cabecalho, colunaConta)
    indiceRemessa := IndiceColunaCsv(cabecalho, "CD_REMESSA")

    contasPorRemessa := Map()
    contasVistas := Map()
    Loop (linhas.Length - 1) {
        linha := Trim(linhas[A_Index + 1])
        if (linha = "")
            continue
        campos := StrSplit(linha, ";")
        if (campos.Length <= indiceConta || campos.Length <= indiceRemessa)
            continue

        remessa := ExtrairDigitos(campos[indiceRemessa + 1])
        conta := ExtrairDigitos(campos[indiceConta + 1])
        if (remessa = "" || conta = "")
            continue
        ; A conta e deduplicada no relatorio inteiro, e nao dentro da remessa:
        ; o MV pode repetir a conta em outra linha, e reenvi-la no mesmo envio
        ; geraria um protocolo com a mesma conta duas vezes.
        if contasVistas.Has(conta)
            continue
        contasVistas[conta] := true

        if !contasPorRemessa.Has(remessa)
            contasPorRemessa[remessa] := []
        contasPorRemessa[remessa].Push(conta)
    }
    return contasPorRemessa
}

; Devolve o índice já sem o um: o for do AutoHotkey conta a partir de 1 e o
; campo é lido por StrSplit, que também conta a partir de 1.
IndiceColunaCsv(cabecalho, nome) {
    for indice, coluna in cabecalho {
        if (StrUpper(Trim(coluna)) = StrUpper(nome))
            return indice - 1
    }
    throw Error("O relatório de contas não tem a coluna " nome, "IndiceColunaCsv", nome)
}

ExtrairDigitos(valor) {
    return RegExReplace(Trim(valor), "\D")
}

; ─── Agrupamento ───────────────────────────────────────────────────────────
; A ordem dos grupos e a ordem digitada, e nao a ordem do arquivo: o operador
; ve o que pediu na tela, na ordem em que pediu. Remessa do relatorio que ele
; nao informou volta como aviso, porque sumir do envio sem sinal e o modo de
; falhar que o MV tem.
AgruparContasPorRemessa(contasPorRemessa, remessas) {
    digitadas := Map()
    for remessa in remessas
        digitadas[remessa] := true

    grupos := []
    for remessa in remessas {
        grupos.Push(Map(
            "remessa", remessa,
            "contas", contasPorRemessa.Has(remessa) ? contasPorRemessa[remessa].Clone() : []
        ))
    }

    deixadas := []
    for remessa, contas in contasPorRemessa {
        if !digitadas.Has(remessa)
            deixadas.Push(Map("remessa", remessa, "quantidade", contas.Length))
    }
    return Map("grupos", grupos, "deixadas", deixadas)
}