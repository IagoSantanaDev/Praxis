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
    Aguardar(() => !ProcessExist(pid), Configuracao.TimeoutControle)
    return !ProcessExist(pid)
}

; Sem prazo: a tela "Andamento do Relatorio" pertence ao processo que imprime,
; entao a queda do processo ja prova que a tela saiu e que a impressao terminou.
; O Parar e a unica saida se o processo nunca morrer.
AguardarProcessoEncerrar(pid) {
    while ProcessExist(pid) {
        VerificarParada()
        Sleep(Configuracao.PollEspera)
    }
    return true
}