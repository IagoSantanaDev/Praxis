; Consulta cada remessa no TISS antes de iniciar qualquer abertura no FFCV.
ExecutarMacroCancelarEAbrirRemessa(parametros) {
    textoRemessas := ParametroCancelarAbrirRemessa(parametros, "remessas")
    cancelarXml := ParametroCancelarAbrirRemessa(parametros, "cancelar_xml")
    abrirRemessa := ParametroCancelarAbrirRemessa(parametros, "abrir_remessa")
    if !(cancelarXml = "true" || cancelarXml = "false")
        throw ValueError("cancelar_xml deve ser true ou false."
            , "ExecutarMacroCancelarEAbrirRemessa", cancelarXml)
    if !(abrirRemessa = "true" || abrirRemessa = "false")
        throw ValueError("abrir_remessa deve ser true ou false."
            , "ExecutarMacroCancelarEAbrirRemessa", abrirRemessa)
    cancelarXml := cancelarXml = "true"
    abrirRemessa := abrirRemessa = "true"
    if !cancelarXml && !abrirRemessa
        throw ValueError("Marque ao menos um dos checkboxes: Cancelar XML ou Abrir Remessa."
            , "ExecutarMacroCancelarEAbrirRemessa", parametros)
    remessas := ListaDeRemessas(textoRemessas)

    inicio := A_TickCount
    fimRegistrado := false
    RegistrarInicioFluxo("Cancelar e Abrir Remessa"
        , "remessas=" remessas.Length ", cancelar_xml=" cancelarXml ", abrir_remessa=" abrirRemessa)
    resultadosTiss := []
    cursorDiario := 0

    try {
        for remessa in remessas {
            VerificarParada()
            DefinirContextoRegistro(remessa, "")
            try {
                Registrar(Configuracao.NivelRegistroEtapa
                    , "Cancelar e Abrir Remessa: consultando TISS da remessa " remessa ".")
                janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
                    , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
                assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
                AbrirTelaTiss(janela)
                InformarRemessaTiss(janela, remessa)
                estadoConsulta := ConsultarRemessa(janela)
                if !(estadoConsulta = "com_registros" || estadoConsulta = "sem_registros")
                    throw ErroFatal("A consulta TISS retornou um estado desconhecido para a remessa "
                        remessa ".", "ExecutarMacroCancelarEAbrirRemessa", estadoConsulta)

                try {
                    if (estadoConsulta = "sem_registros")
                        Registrar(Configuracao.NivelRegistroErro
                            , "TISS: remessa " remessa " sem registros; nenhuma ação TISS executada."
                            , false)
                    resultado := ConsultarEResolverCancelamentoTiss(
                        janela, remessa, estadoConsulta, cancelarXml)
                    RegistrarFato("resultado_tiss_cancelar_abrir", Map(
                        "remessa", remessa,
                        "estado_consulta", resultado["estado_consulta"],
                        "cancelamento", resultado["cancelamento"],
                        "convenio", resultado["convenio"],
                        "competencia", resultado["competencia"]
                    ))
                    resultadosTiss.Push(resultado)
                } finally {
                    SairDaTelaTiss(janela, assinaturaAntes)
                }
                cursorDiario := ConverterFatosDoDiarioCancelarAbrirRemessa(
                    cursorDiario, cancelarXml)
                Registrar(Configuracao.NivelRegistroDetalhe
                    , "Cancelar e Abrir Remessa: consulta TISS da remessa " remessa " concluída.")
            } finally {
                LimparContextoRegistro()
            }
        }

        if abrirRemessa {
            for resultado in resultadosTiss {
                VerificarParada()
                remessa := resultado["remessa"]
                DefinirContextoRegistro(remessa, "")
                try {
                    if (resultado["estado_consulta"] = "sem_registros") {
                        Registrar(Configuracao.NivelRegistroEtapa
                            , "Cancelar e Abrir Remessa: abertura FFCV ignorada para a remessa "
                                remessa " sem registros TISS.")
                        RegistrarFato("resultado_abertura_cancelar_abrir", Map(
                            "remessa", remessa, "estado", "pulada_sem_registros"))
                    } else {
                        Registrar(Configuracao.NivelRegistroEtapa
                            , "Cancelar e Abrir Remessa: abrindo remessa " remessa " no FFCV.")
                        estadoAbertura := AbrirRemessaExistente(
                            resultado["convenio"], resultado["competencia"], remessa)
                        if !(estadoAbertura = "aberta" || estadoAbertura = "ja_aberta")
                            throw ErroFatal("A abertura FFCV retornou um estado desconhecido para a remessa "
                                remessa ".", "ExecutarMacroCancelarEAbrirRemessa", estadoAbertura)
                    }
                    cursorDiario := ConverterFatosDoDiarioCancelarAbrirRemessa(
                        cursorDiario, cancelarXml)
                } finally {
                    LimparContextoRegistro()
                }
            }
        }

        resultadoMacro := Map("categoria", CategoriaDoLote()
            , "resumo", remessas.Length " remessa(s) processada(s).")
        RegistrarFimFluxo("Cancelar e Abrir Remessa"
            , (A_TickCount - inicio) & 0xFFFFFFFF, "remessas=" remessas.Length)
        fimRegistrado := true
        return resultadoMacro
    } catch {
        ConverterFatosDoDiarioCancelarAbrirRemessa(cursorDiario, cancelarXml)
        Registrar(Configuracao.NivelRegistroErro
            , "Cancelar e Abrir Remessa: falha durante a execução.")
        throw
    } finally {
        if !fimRegistrado
            RegistrarFimFluxo("Cancelar e Abrir Remessa"
                , (A_TickCount - inicio) & 0xFFFFFFFF
                , "remessas=" remessas.Length ", execução interrompida")
    }
}

ConverterFatosDoDiarioCancelarAbrirRemessa(cursor, cancelarXml) {
    lote := FatosDoDiarioDesde(cursor)
    tissConcluido := Map()
    for fato in lote["fatos"] {
        if (fato["tipo"] = "resultado_tiss_cancelar_abrir")
            tissConcluido[fato["remessa"]] := true
    }
    for fato in lote["fatos"] {
        remessa := fato.Has("remessa") ? fato["remessa"] : "—"
        switch fato["tipo"] {
            case "resultado_tiss_cancelar_abrir":
                AdicionarResultadoTissCancelarAbrir(fato)
            case "resultado_abertura_cancelar_abrir", "remessa_abertura":
                AdicionarResultadoAberturaCancelarAbrir(fato)
            case "tiss_sem_registros":
                if (!tissConcluido.Has(remessa) && cancelarXml)
                    AdicionarAvisoTissSemRegistros(remessa, true)
        }
    }
    return lote["proximo"]
}

AdicionarResultadoTissCancelarAbrir(fato) {
    remessa := fato["remessa"]
    if (fato["estado_consulta"] = "sem_registros") {
        if (fato["cancelamento"] = "sem_registros")
            AdicionarAvisoTissSemRegistros(remessa, true)
        else
            AdicionarItem(Configuracao.NivelItemInformativo, remessa
                , "Consulta TISS sem registros; cancelamento não solicitado.")
        return
    }

    switch fato["cancelamento"] {
        case "cancelado":
            AdicionarItem(Configuracao.NivelItemInformativo, remessa, "XML cancelado.")
        case "sem_xml":
            AdicionarItem(Configuracao.NivelItemAviso, remessa
                , "Remessa consultada, mas não havia XML para cancelar.")
        case "nao_solicitado":
            AdicionarItem(Configuracao.NivelItemInformativo, remessa
                , "Consulta TISS concluída; cancelamento não solicitado.")
        default:
            throw ValueError("Resultado de cancelamento TISS desconhecido."
                , "AdicionarResultadoTissCancelarAbrir", fato["cancelamento"])
    }
}

AdicionarResultadoAberturaCancelarAbrir(fato) {
    remessa := fato["remessa"]
    switch fato["estado"] {
        case "aberta":
            AdicionarItem(Configuracao.NivelItemInformativo, remessa
                , "Remessa aberta no FFCV.")
        case "ja_aberta":
            AdicionarItem(Configuracao.NivelItemInformativo, remessa
                , "Remessa já estava aberta no FFCV.")
        case "pulada_sem_registros":
            AdicionarItem(Configuracao.NivelItemAviso, remessa
                , "Abertura no FFCV ignorada: consulta TISS sem registros.")
        default:
            throw ValueError("Resultado de abertura FFCV desconhecido."
                , "AdicionarResultadoAberturaCancelarAbrir", fato["estado"])
    }
}

ParametroCancelarAbrirRemessa(parametros, id) {
    if !(parametros is Map) || !parametros.Has(id)
        throw ValueError("Parâmetro " id " ausente."
            , "ParametroCancelarAbrirRemessa", id)
    if !(parametros[id] is String)
        throw ValueError("Parâmetro " id " deve ser texto."
            , "ParametroCancelarAbrirRemessa", parametros[id])
    return parametros[id]
}
