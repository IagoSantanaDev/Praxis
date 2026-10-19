; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Entrada de mensagens da interface: recepcao do callback do WebView2,
; atalho de parada e resposta ao handshake. Decidir respostas e acao e
; papel de contrato_ui.ahk; aplicar a acao e papel de aplicacao_ui.ahk.

ReceberMensagemPonteUI(sender, args) {
    global ponte_ui, ponte_ui_inicializando

    ; O callback do WebView2 nao deve ser interrompido no meio de mutacoes
    ; de estado (MarcarParando, fim_pendente, etc.).
    Critical
    try {
        ; Mensagem de outra origem e ignorada sem resposta e sem gravacao.
        if (args.Source != "about:blank")
            return

        try
            dados := JSON.parse(args.TryGetWebMessageAsString())
        catch {
            EnviarVarios([FormarRegistro(Configuracao.NivelRegistroErro, "Mensagem da interface em formato invalido")])
            return
        }

        ; O mesmo handshake conclui a partida inicial e cada recarga. Responder
        ; sempre reenvia apenas catalogo e estado; log e fim nao sao reproduzidos.
        if (dados is Map) && dados.Has("tipo")
            && (dados["tipo"] = Configuracao.MensagemInterfacePronta) {
            ponte_ui["pronta"] := true
            SetTimer(TimeoutRecargaPonteUI, 0)
            SetTimer(TimeoutRecuperacaoPonteUI, 0)
            if !ponte_ui_inicializando {
                try {
                    ResponderInterfacePronta()
                    RevelarPonteUI()
                } catch as erro {
                    FalharPonteUI("A interface recebeu o handshake, mas a resposta falhou: " erro.Message)
                }
            }
            return
        }

        ; Antes do handshake so interface_pronta e aceita; qualquer outra coisa e
        ; ignorada em silencio, sem alterar estado.
        if !ponte_ui["pronta"]
            return

        resultado := ProcessarMensagemUI(dados, EstadoAtual(), ponte_ui["catalogo"])
        EnviarVarios(AplicarAcaoMensagemUI(resultado))
    } finally {
        Critical "Off"
    }
}

AtalhoPararMacro(*) {
    global ponte_ui

    Critical
    try {
        resultado := ProcessarMensagemUI(
            Map("tipo", Configuracao.MensagemPararMacro),
            EstadoAtual(),
            ponte_ui["catalogo"]
        )
        respostas := AplicarAcaoMensagemUI(resultado)
        if ponte_ui["core"]
            EnviarVarios(respostas)
    } finally {
        Critical "Off"
    }
}

; ─── Resposta ao handshake ────────────────────────────────────────────────

ResponderInterfacePronta() {
    global ponte_ui, praxis_versao

    versao := IsSet(praxis_versao) ? praxis_versao : ""
    EnviarParaUI(Map(
        "tipo", Configuracao.MensagemCatalogo,
        "macros", CatalogoParaUI(ponte_ui["catalogo"]),
        "versao", versao
    ))
    EnviarParaUI(FormarEstado(EstadoAtual()))
    if ponte_ui["fim_pendente"] {
        EnviarParaUI(ponte_ui["fim_pendente"])
        ponte_ui["fim_pendente"] := ""
    }
}
