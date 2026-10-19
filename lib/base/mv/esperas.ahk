; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
Aguardar(condicao, timeoutMs, intervaloMs := 0) {
    if (intervaloMs = 0)
        intervaloMs := Configuracao.PollEsperaMs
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

; Espera <presente> ficar falso durante estavelMs seguidos, e devolve verdadeiro
; quando isso acontecer. Ausencia no primeiro instante e redraw, nao fim: e o
; que separa "a tela ja saiu" de "a tela esta no meio de um repint".
;
; `timeoutMs` = 0 significa sem prazo total, e e o caso da impressao, em que o
; botao Parar e a unica saida alternativa. Passando um prazo, devolve falso
; nele e quem chama nomeia a falha — o componente nao lanca, porque quem sabe o
; que significa "ainda nao sumiu" no contexto e a tela.
AguardarAusenciaEstavel(presente, estavelMs, timeoutMs := 0) {
    inicioAusencia := 0
    inicio := A_TickCount
    Loop {
        VerificarParada()
        if presente() {
            inicioAusencia := 0
        } else {
            if !inicioAusencia
                inicioAusencia := A_TickCount
            if (((A_TickCount - inicioAusencia) & 0xFFFFFFFF) >= estavelMs)
                return true
        }
        if (timeoutMs && ((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs)
            return false
        Sleep(Configuracao.PollEsperaMs)
    }
}
