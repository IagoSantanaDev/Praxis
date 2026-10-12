; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
Aguardar(condicao, timeoutMs, intervaloMs := 0) {
    if (intervaloMs = 0)
        intervaloMs := Configuracao.BaixaPollEspera
    limite := A_TickCount + timeoutMs
    Loop {
        VerificarParada()
        if condicao()
            return true
        if (A_TickCount >= limite)
            return false
        Sleep(intervaloMs)
    }
}