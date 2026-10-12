; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Envelopes do contrato com a interface e o unico transporte ate o WebView2.
; Formar* monta o envelope sem tocar no core; Enviar* entrega. Essa separacao
; e o que permite o probe de despacho rodar sem tela.

FormarEstado(estado) {
    return Map("tipo", Configuracao.MensagemEstado, "estado", estado)
}

FormarRegistro(nivel, mensagem) {
    return Map("tipo", Configuracao.MensagemRegistro, "nivel", nivel, "mensagem", mensagem)
}

FormarFim(categoria, resumo, itens := unset) {
    if !IsSet(itens)
        itens := ItensAcumulados()
    return Map(
        "tipo", Configuracao.MensagemFim,
        "categoria", categoria,
        "resumo", resumo,
        "itens", itens
    )
}

EnviarParaUI(mensagem) {
    global ponte_ui

    try {
        ponte_ui["core"].PostWebMessageAsString(JSON.stringify(mensagem))
    } catch as erro {
        FalharEnvioPonteUI("Falha ao enviar mensagem para a interface: " erro.Message)
    }
}

FalharEnvioPonteUI(mensagem) {
    DefinirNotificadorEstado("")
    DefinirNotificadorRegistro("")
    MarcarFalhaEnvioPonteUI(mensagem)
    FalharPonteUI(mensagem)
}

; ─── Adaptadores da base para o transporte ────────────────────────────────
; Quem liga a base na ponte e a partida (LigarBaseNaPonteUI); os
; adaptadores sao do transporte, nao da partida.

NotificarEstadoNaUI(estado) {
    global ponte_ui

    ; Core vazio e a janela de reconstrucao da UI (recarga sem handshake):
    ; nao ha interface para receber, e enviar assim seria falha de transporte
    ; com encerramento pela decisao B3 — que abortaria um macro que a
    ; reconstrucao iria recuperar sozinho. O log em arquivo nao depende do core.
    if ponte_ui["core"]
        EnviarParaUI(FormarEstado(estado))
}

NotificarRegistroNaUI(nivel, texto) {
    global ponte_ui

    if ponte_ui["core"]
        EnviarParaUI(FormarRegistro(nivel, texto))
}

EnviarVarios(mensagens) {
    for mensagem in mensagens
        EnviarParaUI(mensagem)
}
