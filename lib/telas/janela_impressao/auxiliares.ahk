; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; A impressao do relatorio de atendimentos acontece em um processo separado do
; MV (RWRBE60.EXE), e a instancia de fundo que o operador deixou aberta e
; descartada com ProcessClose: encerrar pelo nome fecharia todas as instancias.

EncerrarProcessoDaJanela(criterio) {
    hwnd := WinExist(criterio)
    if !hwnd
        return false
    pid := WinGetPID(hwnd)
    if !pid
        return false
    ProcessClose(pid)
    Aguardar(() => !ProcessExist(pid), Configuracao.TimeoutControleMs)
    return !ProcessExist(pid)
}

; A tela de registro de envio só aceita dígitos no campo de cópias, e o valor
; que já vem preenchido nela dispensa a escrita. A recusa acontece antes de
; o fluxo tocar no MV.
ValidarQuantidadeCopias(quantidadeCopias) {
    if (Type(quantidadeCopias) != "String")
        throw ErroFatal("A quantidade de cópias deve ser texto; recebido: "
            DescreverValorRecusado(quantidadeCopias), "ValidarQuantidadeCopias")
    if (quantidadeCopias != "" && !RegExMatch(quantidadeCopias, "^\d+$"))
        throw ErroFatal("A quantidade de cópias deve trazer apenas dígitos; recebido: "
            quantidadeCopias, "ValidarQuantidadeCopias")
    return true
}

CopiasJaPreenchidas(quantidadeCopias) {
    return quantidadeCopias = "" || quantidadeCopias = IMPRESSAO_COPIAS_NA_TELA
}
