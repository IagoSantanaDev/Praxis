; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
Aguardar(condicao, timeoutMs, intervaloMs := 0) {
    if (intervaloMs = 0)
        intervaloMs := Configuracao.PollEspera
    inicio := A_TickCount
    Loop {
        VerificarParada()
        if condicao()
            return true
        ; Prazo por decorrido: A_TickCount zera em ~49,7 dias e a soma com o
        ; prazo viraria espera de zero, sem erro visivel.
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs)
            return false
        Sleep(intervaloMs)
    }
}