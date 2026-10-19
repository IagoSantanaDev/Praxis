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

; Aplica, da um tempo curto para a acao produzir efeito, e reaplica ate o
; prazo do chamador. Os dois usuarios sao o clique com conferencia por imagem
; (`imagens.ahk`) e o comando de controle com conferencia por releitura
; (`controles.ahk`); o que os une e o laço, nao a unidade da conferencia, e por
; isso a conferencia vem como funcao sem argumento.
;
; O laço mora aqui porque e uma espera: `lib/incluir.ahk` traz este arquivo
; antes de `controles.ahk` e de `imagens.ahk`. Nao ha janela curta nem
; intervalo aqui de proposito — quem sabe esperar e quanto reconsultar e cada
; chamador, e nenhum dos dois saisie do mesmo jeito.
RepetirAteConferir(acionar, conferir, prazoMs) {
    inicio := A_TickCount
    Loop {
        VerificarParada()
        acionar()
        if conferir()
            return true
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= prazoMs)
            return false
    }
}