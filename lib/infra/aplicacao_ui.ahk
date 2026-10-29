; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Aplicacao das acoes do despacho: executa a acao decidida por
; contrato_ui.ahk e devolve as respostas a enviar. E o unico lugar que
; muda estado de execucao, agenda macro, encerra estado e mexe na janela
; por consequencia de uma mensagem.

AplicarAcaoMensagemUI(resultado) {
    if !(resultado is Map) || !resultado.Has("respostas") || !(resultado["respostas"] is Array)
        throw ValueError("Resultado de mensagem UI invalido", "AplicarAcaoMensagemUI", resultado)

    respostas := resultado["respostas"].Clone()
    if !resultado.Has("acao")
        return respostas

    acao := resultado["acao"]
    if !(acao is Map) || !acao.Has("tipo")
        throw ValueError("Acao de mensagem UI invalida", "AplicarAcaoMensagemUI", acao)

    switch acao["tipo"] {
        case "parar":
            if !MarcarParando()
                respostas.Push(FormarEstado(EstadoAtual()))
            return respostas
        case "executar":
            for resposta in AplicarExecucaoMensagemUI(acao)
                respostas.Push(resposta)
            return respostas
        case "arrastar":
            ArrastarPonteUI()
            return respostas
        case "minimizar":
            MinimizarPonteUI()
            return respostas
        case "fechar":
            ; Nao retorna na pratica: ExitApp encerra e o OnExit central limpa.
            SolicitarSaidaPraxis()
            return respostas
    }

    throw ValueError("Tipo de acao UI fora do contrato", "AplicarAcaoMensagemUI", acao["tipo"])
}

AplicarExecucaoMensagemUI(acao) {
    macroId := acao["macro_id"]
    parametros := acao["parametros"]
    manifesto := acao["manifesto"]
    ; Macro em andamento nunca e interrompido pela politica (decisao 2.23):
    ; com execucao ativa, IniciarExecucao recusa o pedido sem fechar o Praxis.
    emAndamento := EstadoAtual() = Configuracao.EstadoRodando
        || EstadoAtual() = Configuracao.EstadoParando
    if !emAndamento && !AcessoPraxisPermitido()
        NegarAcessoPraxis()

    try {
        if !IniciarExecucao(macroId)
            return [
                FormarRegistro(Configuracao.NivelRegistroErro, TextoExecucaoEmAndamento()),
                FormarEstado(EstadoAtual())
            ]

        IniciarRegistro()
        AgendarExecucao(
            acao["entrada"],
            parametros,
            manifesto,
            AtalhoPararMacro,
            NotificarConclusaoMacroUI
        )
    } catch as erro {
        falhasRollback := []
        try DesativarAtalhoParada(AtalhoPararMacro)
        catch Any as erroRollback
            falhasRollback.Push("DesativarAtalhoParada: " erroRollback.Message)

        if ((EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
            && MacroAtual() = macroId) {
            try EncerrarExecucao(Configuracao.EstadoOciosa)
            catch Any as erroRollback
                falhasRollback.Push("EncerrarExecucao: " erroRollback.Message)
        }

        resumo := DescreverErro(erro, "Falha ao aplicar execucao do macro")
        if falhasRollback.Length
            resumo .= "; falhas no rollback: " JoinTextos(falhasRollback, "; ")
        return [
            FormarFim(Configuracao.CategoriaErro, resumo, []),
            FormarEstado(EstadoAtual())
        ]
    }

    return []
}

NotificarConclusaoMacroUI(resultadoFinal) {
    global ponte_ui

    mensagemFim := FormarFim(
        resultadoFinal["categoria"],
        resultadoFinal["resumo"],
        resultadoFinal["itens"]
    )
    if ponte_ui["core"] && ponte_ui["pronta"]
        EnviarParaUI(mensagemFim)
    else
        ponte_ui["fim_pendente"] := mensagemFim

    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(EstadoFinalDaCategoria(resultadoFinal["categoria"]))

    try TrazerPonteUIParaFrente()
    catch as erro
        OutputDebug("Falha ao trazer o Praxis para a frente: " erro.Message)
}
