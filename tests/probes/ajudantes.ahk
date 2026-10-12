EsperarValueError(funcao, caso) {
    rejeitado := false
    try funcao()
    catch ValueError
        rejeitado := true
    if !rejeitado
        throw Error("Entrada invalida aceita: " caso)
}

RegistrarEstadoProbe(estado, notificacoes) {
    notificacoes.Push(estado)
}
