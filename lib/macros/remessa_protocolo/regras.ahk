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
; checkbox marcado cada protocolo vira um grupo; sem ele, todos os grupos viram
; um so, na ordem digitada.

GruposDeContas(gruposPorProtocolo, umaPorProtocolo) {
    if !umaPorProtocolo {
        return [Map("protocolos", gruposPorProtocolo, "contas", JuntarContas(gruposPorProtocolo))]
    }

    grupos := []
    for grupo in gruposPorProtocolo
        grupos.Push(Map("protocolos", [grupo], "contas", grupo["contas"]))
    return grupos
}

JuntarContas(grupos) {
    contas := []
    for grupo in grupos
        for linha in grupo["contas"]
            contas.Push(linha)
    return contas
}