; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
GarantirModulo(tituloModulo, nome, estavelMs, timeoutMs) {
    inicio := A_TickCount
    hwnd := WinExist(tituloModulo)
    if !hwnd {
        ; A janela do modulo nao existe: a linha sai sem identidade, e essa
        ; ausencia e o dado. Este e o unico desfecho que sobrevive a falha sem
        ; depender de EsperarTelaPronta.
        RegistrarObservacaoTecnica("modulo", Map("modulo", nome
            , "desfecho", "fechado", "prova", "nenhuma"), tituloModulo, inicio)
        throw ErroFatal(StrReplace(Configuracao.TextoMvModuloFechado, "{modulo}", nome), "GarantirModulo")
    }
    janela := "ahk_id " hwnd
    ; Antes da espera de estabilidade, de proposito: e a linha que sobrevive
    ; quando a tela nao estabiliza, e a prova da identidade ja foi lida. Quem
    ; mede estabilidade e a linha `tela` seguinte.
    RegistrarObservacaoTecnica("modulo", Map("modulo", nome
        , "desfecho", "aberto", "prova", "assinatura"), janela, inicio)
    EsperarTelaPronta(() => WinExist(janela) != 0, janela, estavelMs, timeoutMs)
    return janela
}
