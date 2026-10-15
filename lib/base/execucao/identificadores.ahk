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
