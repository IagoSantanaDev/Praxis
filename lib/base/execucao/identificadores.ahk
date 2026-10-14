; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Formato de identificadores compartilhado entre validacao, log e telas do MV.

IdMacroValido(id) {
    return Type(id) = "String" && RegExMatch(id, "^[A-Za-z0-9_-]+$")
}

; So o formato, sem minimo de digitos: o MV e quem recusa numero invalido na
; tela. As telas do FFCV validam o mesmo formato, e cada uma decide o que fazer
; com o valor recusado.
RemessaValida(remessa) {
    return (remessa is String) && RegExMatch(remessa, "^\d+$")
}
