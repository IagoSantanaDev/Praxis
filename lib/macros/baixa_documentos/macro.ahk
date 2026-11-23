; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Macro de baixa de documentos: marca como Recebidas as contas pendentes dos
; protocolos informados no MOV DOC. A regra da lista de protocolos é a
; compartilhada, `ListaDeProtocolos`, que vive com os demais formatos em
; base/execucao/identificadores.ahk.

ExecutarMacroBaixaDocumentos(parametros) {
    if !(parametros is Map) || !parametros.Has("protocolos")
        throw ValueError("Parametro protocolos ausente", "ExecutarMacroBaixaDocumentos")
    protocolos := ListaDeProtocolos(parametros["protocolos"])
    inicio := A_TickCount

    RegistrarInicioFluxo("Baixa de documentos", "protocolos=" protocolos.Length)
    try {
        processados := 0
        for protocolo in protocolos {
            Registrar(Configuracao.NivelRegistroEtapa, "Baixa: processando protocolo " protocolo ".")
            resultado := BaixarProtocolo(protocolo, false)
            for evento in resultado["eventos"]
                AdicionarItemDaBaixa(evento)
            processados += 1
            Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: protocolo " protocolo " processado (" processados "/" protocolos.Length ").")
        }
        resultadoMacro := FormarResultadoMacroBaixa(processados)
        RegistrarFimFluxo("Baixa de documentos", (A_TickCount - inicio) & 0xFFFFFFFF
            , "processados=" processados)
        return resultadoMacro
    } catch {
        ConverterFatosDoDiarioBaixaDocumentos()
        Registrar(Configuracao.NivelRegistroErro, "Baixa: falha durante a execucao.")
        throw
    }
}

ConverterFatosDoDiarioBaixaDocumentos() {
    for fato in FatosDoDiario() {
        tipo := fato["tipo"]
        protocolo := (fato.Has("protocolo") && fato["protocolo"] != "") ? fato["protocolo"] : "—"
        switch tipo {
            case "baixa_salva":
                AdicionarItem(Configuracao.NivelItemInformativo, protocolo, "Baixa salva.")
            case "protocolo_salvo":
                AdicionarItem(Configuracao.NivelItemInformativo, protocolo, "Protocolo salvo.")
            default:
                continue
        }
    }
}

; O fluxo de tela nao fala com a tela: devolve o que aconteceu. O nivel e o
; texto de cada evento sao decididos aqui, porque quem sabe o que o operador
; precisa ver neste macro e este macro.
AdicionarItemDaBaixa(evento) {
    rotulo := evento["protocolo"]
    switch evento["tipo"] {
        case "sem_registros":
            AdicionarItem(Configuracao.NivelItemAviso, rotulo, Configuracao.TextoBaixaSemRegistros)
        case "salvamento_nao_confirmado":
            AdicionarItem(Configuracao.NivelItemAviso, rotulo
                , StrReplace(Configuracao.TextoBaixaConfirmacaoSalvamentoAusente
                    , "{timeout}", evento["timeoutSegundos"]))
        case "sem_marca_nova":
            AdicionarItem(Configuracao.NivelItemInformativo, rotulo, Configuracao.TextoBaixaF10NaoAcionado)
        case "parada_antecipada":
            AdicionarItem(Configuracao.NivelItemAviso, rotulo
                , StrReplace(Configuracao.TextoBaixaParadaAntecipada
                    , "{quantidade}", evento["blocos"]))
        case "contagens":
            AdicionarItem(Configuracao.NivelItemInformativo, rotulo
                , TextoDasContagensDaBaixa(evento))
        case "contas_devolvidas":
            ; O número já sai dentro de "contagens" e a linha de arquivo é gravada
            ; pela tela; como item ele só derrubaria a categoria sem ação possível.
            return
        default:
            throw ValueError("Evento de baixa fora do contrato", "AdicionarItemDaBaixa", evento["tipo"])
    }
}

TextoDasContagensDaBaixa(evento) {
    resumo := StrReplace(Configuracao.TextoBaixaContagensProtocolo, "{marcadas}", evento["marcadas"])
    resumo := StrReplace(resumo, "{recebidas}", evento["recebidas"])
    return StrReplace(resumo, "{devolvidas}", evento["devolvidas"])
}

FormarResultadoMacroBaixa(processados) {
    resumo := StrReplace(Configuracao.TextoBaixaResumoMacro, "{quantidade}", processados)
    return Map("categoria", CategoriaDoLote(), "resumo", resumo)
}
