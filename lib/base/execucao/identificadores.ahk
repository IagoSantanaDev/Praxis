; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Formato de identificadores de macro compartilhado entre validacao e log.

IdMacroValido(id) {
    return Type(id) = "String" && RegExMatch(id, "^[A-Za-z0-9_-]+$")
}
