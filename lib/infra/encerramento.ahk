; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Finalizacao normal do macro e limpeza do processo no OnExit.

encerramento_praxis := Map(
    "registrado", false,
    "executado", false,
    "falha_envio_ui", false,
    "mensagem_falha_envio_ui", ""
)

MarcarFalhaEnvioPonteUI(mensagem) {
    global encerramento_praxis

    encerramento_praxis["falha_envio_ui"] := true
    encerramento_praxis["mensagem_falha_envio_ui"] := mensagem
}

FinalizarEstadoAposFalhaEnvioPonteUI() {
    estado := EstadoAtual()
    if (estado != Configuracao.EstadoRodando && estado != Configuracao.EstadoParando)
        return

    DefinirNotificadorEstado("")
    DefinirNotificadorRegistro("")
    EncerrarExecucao(Configuracao.EstadoErro)
}

RegistrarEncerramentoPraxis() {
    global encerramento_praxis

    if encerramento_praxis["registrado"]
        return false

    OnExit(EncerrarPraxis)
    encerramento_praxis["registrado"] := true
    return true
}

FinalizarMacro(resultado, manifesto) {
    if (EstadoAtual() != Configuracao.EstadoRodando
        && EstadoAtual() != Configuracao.EstadoParando)
        throw ValueError("Nao ha execucao ativa para finalizar", "FinalizarMacro", EstadoAtual())

    ValidarManifestoMacro(manifesto)
    resultadoValido := ValidarRetornoMacro(resultado)
    if resultadoValido["ok"] {
        categoria := resultado["categoria"]
        resumo := resultado["resumo"]
    } else {
        categoria := Configuracao.CategoriaErro
        resumo := "Retorno do macro invalido"
        RegistrarDetalheFinalizacao("Retorno invalido do macro: " resultadoValido["motivo"])
    }

    itens := NormalizarItensFinalizacao(ItensAcumulados())
    for problema in itens["problemas"]
        RegistrarDetalheFinalizacao("Item de resultado descartado: " problema)

    global registro_execucao
    GravarResultadoMacro(categoria, resumo, itens["itens"], manifesto)

    ; A gravacao final pode ser a primeira a marcar o log como indisponivel.
    logIndisponivel := registro_execucao["indisponivel"]
    if (categoria = Configuracao.CategoriaOk && logIndisponivel)
        categoria := Configuracao.CategoriaOkComAvisos

    ; A ultima tentativa escreve so a linha de resumo: cabecalho e itens sao
    ; um bloco so e ja falharam uma vez.
    if logIndisponivel
        GravarLinhaResumoMacro(categoria, resumo)

    itensFinais := NormalizarItensFinalizacao(ItensAcumulados())
    return Map(
        "categoria", categoria,
        "resumo", resumo,
        "itens", itensFinais["itens"]
    )
}

ValidarRetornoMacro(resultado) {
    if !(resultado is Map)
        return Map("ok", false, "motivo", "retorno nao e Map")
    if (resultado.Count != 2 || !resultado.Has("categoria") || !resultado.Has("resumo"))
        return Map("ok", false, "motivo", "retorno deve ter exatamente categoria e resumo")

    categoria := resultado["categoria"]
    if (Type(categoria) != "String"
        || (categoria != Configuracao.CategoriaOk
            && categoria != Configuracao.CategoriaOkComAvisos
            && categoria != Configuracao.CategoriaErro
            && categoria != Configuracao.CategoriaParado))
        return Map("ok", false, "motivo", "categoria ausente ou fora do contrato")
    if (Type(resultado["resumo"]) != "String")
        return Map("ok", false, "motivo", "resumo nao e texto")

    return Map("ok", true, "motivo", "")
}

NormalizarItensFinalizacao(itensEntrada) {
    itensValidos := []
    problemas := []
    if !(itensEntrada is Array)
        return Map("itens", itensValidos, "problemas", ["colecao de itens nao e Array"])

    for indice, item in itensEntrada {
        try ValidarItemRegistro(item, "NormalizarItensFinalizacao")
        catch as erro {
            problemas.Push("item " indice ": " erro.Message)
            continue
        }

        if !item.Has("nivel") || item.Count != 3 {
            problemas.Push("item " indice " nao tem exatamente nivel, rotulo e mensagem")
            continue
        }

        nivel := item["nivel"]
        if (nivel != Configuracao.NivelItemInformativo
            && nivel != Configuracao.NivelItemAviso
            && nivel != Configuracao.NivelItemExigeAcao) {
            problemas.Push("item " indice " tem nivel invalido")
            continue
        }

        itensValidos.Push(item.Clone())
    }

    return Map("itens", itensValidos, "problemas", problemas)
}

RegistrarDetalheFinalizacao(texto) {
    try Registrar(Configuracao.NivelRegistroDetalhe, texto)
    catch Any as erro
        OutputDebug("Falha ao registrar detalhe de finalizacao: " erro.Message)
}

EncerrarPraxis(motivo, codigoSaida) {
    global encerramento_praxis, registro_execucao

    if encerramento_praxis["executado"]
        return 0
    encerramento_praxis["executado"] := true

    execucaoAtiva := EstadoAtual() = Configuracao.EstadoRodando
        || EstadoAtual() = Configuracao.EstadoParando
    caminhoLog := registro_execucao["caminho"]
    falhas := []

    try FecharPonteUI()
    catch Any as erro
        falhas.Push("FecharPonteUI: " erro.Message)

    try {
        falhasFilhos := EncerrarFilhosDiretos()
        for falha in falhasFilhos
            falhas.Push("Filho PID " falha["pid"] ": " falha["mensagem"])
    } catch Any as erro
        falhas.Push("EncerrarFilhosDiretos: " erro.Message)

    try ApagarTemporarios()
    catch Any as erro
        falhas.Push("ApagarTemporarios: " erro.Message)

    if execucaoAtiva {
        linha := MotivoInterrupcaoFinalizacao(motivo)
        if encerramento_praxis["falha_envio_ui"]
            linha .= "; falha de envio UI: " encerramento_praxis["mensagem_falha_envio_ui"]
        if falhas.Length
            linha .= "; falhas de limpeza: " JoinTextos(falhas, "; ")

        if !EscreverLinhaLog(caminhoLog, linha) {
            ; Fallback visivel aprovado: macro ativo e linha final nao gravada.
            MsgBox(
                "Nao foi possivel gravar a linha final do log." (caminhoLog = "" ? "" : "`nArquivo: " caminhoLog)
                    "`n`n" linha,
                "Praxis - falha no encerramento", "Iconx"
            )
        }
    } else if falhas.Length {
        ; Sem macro, nao ha log para receber falhas de limpeza; evite dialogo durante logoff/desligamento.
        OutputDebug("Falhas ao limpar recursos do Praxis: " JoinTextos(falhas, "; "))
    }

    if encerramento_praxis["falha_envio_ui"] {
        try FinalizarEstadoAposFalhaEnvioPonteUI()
        catch Any as erro
            OutputDebug("Falha ao encerrar estado apos erro de envio para UI: " erro.Message)
    }

    return 0
}

MotivoInterrupcaoFinalizacao(motivo) {
    if (motivo = "Exit" || motivo = "Menu")
        return "Execucao interrompida pelo fechamento do Praxis"
    return "Execucao interrompida pelo encerramento do processo (" motivo ")"
}
