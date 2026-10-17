; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Formato de identificadores compartilhado entre validacao, log e telas do MV.

; So digitos, com minimo opcional. Nao existe unset em v2, entao minimo = 0
; significa "sem minimo" e nao "minimo zero".
DigitosValidos(valor, minimo := 0) {
    if !(valor is String) || !RegExMatch(valor, "^\d+$")
        return false
    return (minimo = 0) || (StrLen(valor) >= minimo)
}

IdMacroValido(id) {
    return Type(id) = "String" && RegExMatch(id, "^[A-Za-z0-9_-]+$")
}

; So o formato, sem minimo de digitos: o MV e quem recusa numero invalido na
; tela. As telas do FFCV validam o mesmo formato, e cada uma decide o que fazer
; com o valor recusado.
RemessaValida(remessa) {
    return (remessa is String) && RegExMatch(remessa, "^\d+$")
}

; A conta e o unico valor com minimo de digitos, porque o MV aceita o que
; receber. A regra nasceu na tela de baixa (baixa_documentos/auxiliares.ahk) e
; a tela de manutencao de remessa precisou dela: dois lugares com o mesmo nome e
; a mesma regra quebram o carregamento com "conflicts with an existing Func", e
; por isso mora aqui, com o resto do formato aceito.
ContaValida(conta) {
    return DigitosValidos(conta, Configuracao.DigitosContaMin)
}

; A data de entrega e a de vencimento nasceram na tela de fechamento de remessa e
; o macro de remessa por protocolo precisa conferir o par antes de dar baixa,
; porque data errada reprova depois de o MOV DOC ja ter sido mexido. Mora aqui
; pelo mesmo motivo de `ContaValida`: mesma regra, dois lugares, e cada um com o
; seu nome e a sua copia. Dia e mes impossiveis sao problema do MV, que recusa a
; data na tela; o que se valida aqui e so a forma.
DataFechamentoValida(data) {
    return (data is String) && RegExMatch(data, "^\d{2}/\d{2}/\d{4}$")
}

; O chamador monta o erro para preservar contexto e mensagem sem fazer este
; módulo depender de utilitarios, incluído depois dele.
ListaDeRemessas(texto, minimo, perfilErro) {
    if Type(texto) != "String" || Trim(texto) = ""
        throw perfilErro.Call("vazia", texto, minimo)

    remessas := []
    vistas := Map()
    for bruto in StrSplit(texto, ",") {
        remessa := Trim(bruto)
        if (remessa = "")
            continue
        if !DigitosValidos(remessa, minimo)
            throw perfilErro.Call("invalida", remessa, minimo)
        if vistas.Has(remessa)
            throw perfilErro.Call("duplicada", remessa, minimo)
        vistas[remessa] := true
        remessas.Push(remessa)
    }

    if !remessas.Length
        throw perfilErro.Call("vazia", texto, minimo)
    return remessas
}

; A lista de protocolos que o operador digita: separados por virgula, só
; dígitos, no mínimo `DigitosProtocoloMin`, e espaços e vazios não contam —
; quem digita protocolo por protocolo cola a lista e não quer descobrir onde
; errou por causa de um espaço sobrando. Protocolo repetido é recusado: dar
; baixa duas vezes no mesmo protocolo é trabalho que já foi feito, e o
; operador que repete por engano precisa saber disso.
;
; A regra nasceu em `baixa_documentos/macro.ahk` e foi copiada para o macro de
; remessa por protocolo. Mesma duplicação de `ContaValida`: mesmo nome, mesma
; regra, dois lugares — e dois lugares divergem sem ninguém ver. O texto das
; recusas é o mesmo dos dois macros, porque os dois probes o conferem.
ListaDeProtocolos(texto) {
    if (Type(texto) != "String") || (Trim(texto) = "")
        throw ValueError("Informe ao menos um protocolo", "ListaDeProtocolos", texto)

    protocolos := []
    vistos := Map()
    for bruto in StrSplit(texto, ",") {
        protocolo := Trim(bruto)
        if (protocolo = "")
            continue
        if !DigitosValidos(protocolo, Configuracao.DigitosProtocoloMin)
            throw ValueError("Protocolo deve conter somente digitos e no minimo "
                Configuracao.DigitosProtocoloMin " caracteres"
                , "ListaDeProtocolos", protocolo)
        if vistos.Has(protocolo)
            throw ValueError("A lista contem protocolo duplicado", "ListaDeProtocolos", protocolo)
        vistos[protocolo] := true
        protocolos.Push(protocolo)
    }

    if !protocolos.Length
        throw ValueError("Informe ao menos um protocolo", "ListaDeProtocolos", texto)
    return protocolos
}
