; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ModalAberto() {
    global MV_MODAL_FORMS
    return WinExist(MV_MODAL_FORMS) != 0
}

FecharModal(timeoutMs) {
    global MV_MODAL_BOTAO_OK, MV_MODAL_FORMS
    if !ModalAberto()
        return true
    EsperarTelaPronta(() => ModalAberto(), MV_MODAL_FORMS
        , Configuracao.EstabilidadeTelaMs, timeoutMs)
    if !ClicarBotaoPorTexto(MV_MODAL_FORMS, MV_MODAL_BOTAO_OK)
        return false
    return Aguardar(() => !ModalAberto(), timeoutMs)
}