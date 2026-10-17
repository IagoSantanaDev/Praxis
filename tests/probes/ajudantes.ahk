EsperarValueError(funcao, caso) {
    rejeitado := false
    try funcao()
    catch ValueError
        rejeitado := true
    if !rejeitado
        throw Error("Entrada invalida aceita: " caso)
}

EsperarValueErrorContexto(funcao, trecho, what, extra, mensagemExata := false) {
    rejeitado := false
    try funcao()
    catch ValueError as erro {
        rejeitado := true
        if (mensagemExata && erro.Message != trecho)
            throw Error("Mensagem de erro inesperada: " erro.Message)
        if (!mensagemExata && !InStr(erro.Message, trecho))
            throw Error("Erro sem o trecho esperado (" trecho "): " erro.Message)
        if (erro.What != what)
            throw Error("Error.What inesperado: " erro.What)
        if (erro.Extra != extra)
            throw Error("Error.Extra inesperado: " erro.Extra)
    }
    if !rejeitado
        throw Error("Entrada invalida aceita: " trecho)
}

RegistrarEstadoProbe(estado, notificacoes) {
    notificacoes.Push(estado)
}
