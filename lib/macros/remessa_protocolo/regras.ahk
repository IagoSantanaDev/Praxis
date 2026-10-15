; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Regras que so servem ao macro de remessa por protocolo: como se le a lista
; de protocolos do formulario, como o rotulo do tipo de conta vira a chave que a
; tela do FFCV entende, e como as contas da baixa se separam por convenio.
; Nenhuma tela do FFCV conhece nada disto.

; ─── O que o operador digita ──────────────────────────────────────────────
; A lista aceita virgula, espaco e linha em branco: quem digita protocolo por
; protocolo colou a lista e nao quer descobrir onde errou por causa de um espaco
; sobrando. Protocolo repetido nao e recusado aqui — a baixa trata cada
; ocorrencia como uma passagem sua, e e ela que decide se repete trabalho.

ValidarListaProtocolosRemessa(texto) {
    if (Type(texto) != "String") || (Trim(texto) = "")
        throw ValueError("Informe ao menos um protocolo", "ValidarListaProtocolosRemessa", texto)

    protocolos := []
    for bruto in StrSplit(texto, ",") {
        protocolo := Trim(bruto)
        if (protocolo = "")
            continue
        if !DigitosValidos(protocolo, Configuracao.DigitosProtocoloMin)
            throw ValueError("Protocolo deve conter somente digitos e no minimo "
                Configuracao.DigitosProtocoloMin " caracteres"
                , "ValidarListaProtocolosRemessa", protocolo)
        protocolos.Push(protocolo)
    }

    if !protocolos.Length
        throw ValueError("Informe ao menos um protocolo", "ValidarListaProtocolosRemessa", texto)
    return protocolos
}

; O rotulo e o que o operador le no formulario; a chave e a que a tela do FFCV
; valida e converte em codigo e em rotulo do combo. A lista de chaves e da tela,
; em FFCV_REMESSA_TIPO_CODIGO: o rotulo do formulario nao pode ser o rotulo do
; combo ("Hospitalar" x "Internamento"), entao o par fica aqui, como o par do
; macro de protocolacao. Toda chave declarada e conferida contra a tela, para
; um tipo novo na tela nao virar rotulo que o operador nunca ve.

RotulosTipoContaRemessa() {
    return Map(
        "ambulatorio", "Ambulatório",
        "emergencia", "Emergência",
        "internamento", "Internamento"
    )
}

; ─── Os textos ────────────────────────────────────────────────────────────
; O texto vem da configuracao como propriedade, e StrReplace reescreve a propria
; variavel fonte: passar `Configuracao.Algo` na primeira chamada e recusado, e
; aninhar duas chamadas passa o resultado da primeira, que tambem nao e variavel.
; Aqui o texto entra num parametro — que e variavel — e as trocas sao pares
;{variacao, valor} na ordem em que aparecem no texto.

TextoDaRemessa(texto, pares) {
    if Mod(pares.Length, 2)
        throw ValueError("Os pares de {marcador} precisam vir em dupla: "
            DescreverValorRecusado(pares), "TextoDaRemessa", pares)
    indice := 1
    while (indice <= pares.Length) {
        texto := StrReplace(texto, pares[indice], pares[indice + 1])
        indice += 2
    }
    return texto
}

ChaveTipoContaRemessa(rotulo) {
    rotulos := RotulosTipoContaRemessa()
    for chave, texto in rotulos {
        if (texto = rotulo)
            return chave
    }
    throw ValueError("Tipo de conta fora do contrato: " DescreverValorRecusado(rotulo)
        , "ChaveTipoContaRemessa", rotulo)
}

; Guarda de carregamento: toda chave que o formulario oferece precisa existir
; na tela, senao o macro aceita um tipo que a tela recusa no meio da remessa.
ConfirmarTiposConhecidosPelaTela() {
    for chave in RotulosTipoContaRemessa() {
        if !FFCV_REMESSA_TIPO_CODIGO.Has(chave)
            throw ErroFatal("O tipo de conta " chave " esta no formulario do macro de remessa "
                . "porem nao existe na tela de manutencao de remessa"
                , "ConfirmarTiposConhecidosPelaTela", chave)
    }
}

; ─── O que a baixa devolve ─────────────────────────────────────────────────
; Devolvida nao entra: ela ja voltou do atendimento, e mandar de novo seria
; trabalho duplicado. Do que sobra, o convenio com mais contas e o predominante e
; alimenta a tela; as contas dos outros convenios ficam de fora e viram item,
; porque quem decide o que fazer com elas e o operador, nao o macro.
; No empate fica o convenio que apareceu primeiro na coleta: a ordem da coleta e
; a ordem em que o operador leu os protocolos, e desempatar por ordem alfabetica
; seria inventar criterio que ninguem pediu.

ContasDaRemessa(linhas) {
    ; A ordem das chaves fica num Array proprio porque o Map do AutoHotkey v2
    ; nao itera na ordem de insercao: medido em 2026-10-14, um Map com "9900"
    ; inserido antes de "7788" devolve "7788" primeiro. A contagem no Map e o
    ; criterio; quem desempata e a ordem em que o convenio apareceu na coleta.
    ordem := []
    contagem := Map()
    for linha in linhas {
        if linha["devolvido"] != 0
            continue
        convenio := linha["convenio"]
        if !contagem.Has(convenio) {
            contagem[convenio] := 0
            ordem.Push(convenio)
        }
        contagem[convenio] += 1
    }

    predominante := ""
    for convenio in ordem {
        if (predominante = "") || (contagem[convenio] > contagem[predominante])
            predominante := convenio
    }

    contas := []
    fora := []
    for linha in linhas {
        if linha["devolvido"] != 0
            continue
        if (linha["convenio"] = predominante)
            contas.Push(linha)
        else
            fora.Push(linha)
    }

    return Map(
        "convenio", predominante,
        "contas", contas,
        "fora", fora
    )
}

; Uma remessa por protocolo ou todas juntas: o que muda e quantas chamadas a
; tela da manutencao de remessa recebem, e nao o conteudo de cada uma. Com o
; checkbox marcado cada protocolo e um grupo; sem ele, todos os protocolos viram
; um grupo so, na ordem digitada. O grupo e a unidade de tudo que vem depois:
; o convenio predominante e a remessa sao do grupo, nunca do macro inteiro.

GruposDeEnvio(porProtocolo, umaPorProtocolo) {
    if !umaPorProtocolo {
        protocolos := []
        linhas := []
        for grupo in porProtocolo {
            protocolos.Push(grupo["protocolo"])
            for linha in grupo["linhas"]
                linhas.Push(linha)
        }
        return [Map("protocolos", protocolos, "linhas", linhas)]
    }

    grupos := []
    for grupo in porProtocolo
        grupos.Push(Map("protocolos", [grupo["protocolo"]], "linhas", grupo["linhas"]))
    return grupos
}

; ─── O resto da entrada ────────────────────────────────────────────────────
; A remassa e uma so, porque sem o checkbox tudo vai numa remessa so
; (Para macro de remessa_protocolo.txt:6 e :17). A competencia e **mm/aaaa** —
; so mes e ano, sem dia —; as duas datas do fechamento sao dd/mm/aaaa.

ValidarRemessaUnica(texto) {
    if Type(texto) != "String" || Trim(texto) = ""
        return ""
    remessa := Trim(texto)
    if !DigitosValidos(remessa, Configuracao.DigitosRemessaMin)
        throw ValueError("A remessa deve conter somente digitos e no minimo "
            Configuracao.DigitosRemessaMin " caracteres"
            , "ValidarRemessaUnica", texto)
    return remessa
}

; A tela entrega a competencia no valor do input month, que e `AAAA-MM` — o
; navegador nao escreve `mm/aaaa`. A conversao para `mm/aaaa` e a ultima coisa
; que a macro faz com o campo, porque e assim que o campo da tela do FFCV
; espera. Aceitar `mm/aaaa` tambem deixa a chamada fora da tela funcionar.

ValidarCompetenciaRemessa(texto) {
    if Type(texto) != "String" || Trim(texto) = ""
        return ""

    competencia := Trim(texto)
    if RegExMatch(competencia, "^\d{2}/\d{4}$")
        return competencia

    if RegExMatch(competencia, "^\d{4}-\d{2}$")
        return SubStr(competencia, 6, 2) "/" SubStr(competencia, 1, 4)

    throw ValueError("A competencia deve vir como mm/aaaa (recebido: "
        DescreverValorRecusado(texto) ")", "ValidarCompetenciaRemessa", texto)
}

; As duas datas sao o par do fechamento: uma sem a outra nao fecha remessa
; nenhuma. A tela ja recusa o par pela metade, mas so depois de a baixa ter
; mexido no MOV DOC, e por isso o macro confere antes de dar baixa.

ValidarDatasDoMacro(entrega, vencimento) {
    temEntrega := Type(entrega) = "String" && (Trim(entrega) != "")
    temVencimento := Type(vencimento) = "String" && (Trim(vencimento) != "")

    if !temEntrega && !temVencimento
        return Map("fechar", false, "entrega", "", "vencimento", "")

    if !(temEntrega && temVencimento)
        throw ValueError("Data de entrega e data de vencimento andam juntas: "
            . "informe as duas ou nenhuma", "ValidarDatasDoMacro", temEntrega ? entrega : vencimento)

    entrega := Trim(entrega)
    vencimento := Trim(vencimento)
    if !DataFechamentoValida(entrega)
        throw ValueError("A data de entrega deve vir como dd/mm/aaaa (recebido: "
            DescreverValorRecusado(entrega) ")", "ValidarDatasDoMacro", entrega)
    if !DataFechamentoValida(vencimento)
        throw ValueError("A data de vencimento deve vir como dd/mm/aaaa (recebido: "
            DescreverValorRecusado(vencimento) ")", "ValidarDatasDoMacro", vencimento)

    return Map("fechar", true, "entrega", entrega, "vencimento", vencimento)
}