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

; A impressão pode recriar a janela após uma pausa curta. Só conclui depois
; que nenhum andamento correspondente reaparecer durante o intervalo definido.
AguardarJanelaAndamentoFechar(criterio, ausenciaEstavelMs) {
    inicioAusencia := 0
    loop {
        VerificarParada()
        if WinExist(criterio) {
            inicioAusencia := 0
        } else if !inicioAusencia {
            inicioAusencia := A_TickCount
        } else if (A_TickCount - inicioAusencia >= ausenciaEstavelMs) {
            return true
        }
        Sleep(Configuracao.PollEspera)
    }
}