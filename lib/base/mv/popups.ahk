; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ModalAberto() {
    global MV_MODAL_FORMS
    return WinExist(MV_MODAL_FORMS) != 0
}

FecharModal(timeoutMs) {
    global MV_MODAL_BOTAO_OK, MV_MODAL_FORMS
    inicio := A_TickCount
    if !ModalAberto() {
        RegistrarObservacaoTecnica("modal", Map("desfecho", "ja_fechado"
            , "prova", "nenhuma"), MV_MODAL_FORMS, inicio)
        return true
    }
    EsperarTelaPronta(() => ModalAberto(), MV_MODAL_FORMS
        , Configuracao.EstabilidadeTelaMs, timeoutMs)
    if !ClicarBotaoPorTexto(MV_MODAL_FORMS, MV_MODAL_BOTAO_OK) {
        ; O clique recusado ja saiu como `clique_texto`, com o motivo. A linha
        ; daqui diz o efeito sobre o modal, que e o que o chamador consome.
        RegistrarObservacaoTecnica("modal", Map("desfecho", "botao_recusado"
            , "prova", "nenhuma"), MV_MODAL_FORMS, inicio)
        return false
    }
    ; `fechou` e `nao_fechou` sao a mesma releitura de `ModalAberto`, com
    ; resultados opostos: a prova e o metodo, nao o desfecho.
    fechou := Aguardar(() => !ModalAberto(), timeoutMs)
    RegistrarObservacaoTecnica("modal", Map("desfecho", fechou ? "fechou" : "nao_fechou"
        , "prova", "releitura"), MV_MODAL_FORMS, inicio)
    return fechou
}
