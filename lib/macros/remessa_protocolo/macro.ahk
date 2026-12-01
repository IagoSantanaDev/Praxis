; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Macro de remessa por protocolo: baixa os protocolos, monta cada remessa e,
; havendo datas, fecha todas as remessas elegiveis antes de gerar seus XMLs.
; Nenhum passo opcional e nenhuma tela e chamada por este arquivo: quem casa
; janela, coordenada e tecla e a camada de telas.

ExecutarMacroRemessaProtocolo(parametros) {
    ConfirmarTiposConhecidosPelaTela()

    protocolos := ListaDeProtocolos(ParametroRemessa(parametros, "protocolos"))
    inicio := A_TickCount
    RegistrarInicioFluxo("Remessa por protocolo", "protocolos=" protocolos.Length)
    tipo := ChaveTipoContaRemessa(ParametroRemessa(parametros, "tipo"))
    umaPorProtocolo := ParametroRemessa(parametros, "uma_por_protocolo") = "true"
    umaPorConta := ParametroRemessa(parametros, "uma_por_conta") = "true"
    umaRemessaPorGrupo := umaPorProtocolo || umaPorConta
    imprimir := ParametroRemessa(parametros, "imprimir") = "true"
    remessa := ValidarRemessaUnica(ParametroRemessa(parametros, "remessa"))
    competencia := ValidarCompetenciaRemessa(ParametroRemessa(parametros, "competencia"))
    datas := ValidarDatasDoMacro(
        ParametroRemessa(parametros, "data_entrega"),
        ParametroRemessa(parametros, "data_vencimento"))

    ; Com qualquer um dos checkboxes marcado a remessa e sempre nova e sempre sem
    ; competencia (Para macro de remessa_protocolo.txt:17). O formulario ja
    ; desliga os dois campos nesse caso; repetir aqui e o que impede que uma
    ; chamada fora da tela peca para o FFCV uma remessa que o operador nao pode
    ; escolher. "Uma conta" prevalece sobre "um protocolo" em GruposDeEnvio.
    if umaRemessaPorGrupo {
        remessa := ""
        competencia := ""
    }

    try {
        porProtocolo := ColetarContasPorProtocolo(protocolos)
        remessas := []
        for grupo in GruposDeEnvio(porProtocolo, umaPorProtocolo, umaPorConta)
            remessas.Push(MontarRemessa(grupo, remessa, competencia, tipo, imprimir, datas, umaRemessaPorGrupo))

        FecharRemessasElegiveis(remessas, datas)
        GerarXmlsDasRemessasFechadas(remessas)

        resultadoMacro := FormarResultadoRemessa(protocolos.Length)
        RegistrarFimFluxo("Remessa por protocolo", (A_TickCount - inicio) & 0xFFFFFFFF
            , "protocolos=" protocolos.Length)
        return resultadoMacro
    } catch {
        ConverterFatosDoDiarioRemessaProtocolo()
        Registrar(Configuracao.NivelRegistroErro, "Remessa por protocolo: falha durante a execucao.")
        throw
    }
}

ConverterFatosDoDiarioRemessaProtocolo() {
    fatos := FatosDoDiario()
    indiceXml := IndiceXmlTiss(fatos)
    remessasConcluidas := Map()
    for fato in fatos {
        if (fato["tipo"] = "remessa_salva" && fato.Has("remessa") && fato["remessa"] != "")
            remessasConcluidas[fato["remessa"]] := true
    }
    for fato in fatos {
        tipo := fato["tipo"]
        remessa := (fato.Has("remessa") && fato["remessa"] != "") ? fato["remessa"] : "—"
        protocolo := (fato.Has("protocolo") && fato["protocolo"] != "") ? fato["protocolo"] : "—"
        protocolos := (fato.Has("protocolos") && fato["protocolos"] != "") ? fato["protocolos"] : protocolo
        if (remessasConcluidas.Has(remessa)
            && (tipo = "remessa_criada" || tipo = "conta_inserida" || tipo = "remessa_salva"))
            continue
        switch tipo {
            case "remessa_criada":
                AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " protocolos, "Remessa criada.")
            case "conta_inserida":
                quantidade := fato.Has("quantidade") ? fato["quantidade"] : 0
                AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " protocolos
                    , quantidade " conta(s) inserida(s) até a falha.")
            case "remessa_salva":
                AdicionarItem(Configuracao.NivelItemInformativo, remessa " | " protocolos, "Remessa salva.")
            case "protocolo_salvo":
                remessas := (fato.Has("remessas") && fato["remessas"] != "") ? fato["remessas"] : remessa
                AdicionarItem(Configuracao.NivelItemInformativo, protocolo " | " remessas, "Protocolo salvo.")
            case "tiss_log_erro":
                caminho := (fato.Has("caminho") && fato["caminho"] != "") ? fato["caminho"] : "—"
                if indiceXml["regerar"].Has(remessa)
                    AdicionarItem(Configuracao.NivelItemExigeAcao, remessa " | " protocolo
                        , TextoDaRemessa(Configuracao.TextoRemessaXmlErroMvRegerado, ["{caminho}", caminho]))
                else
                    AdicionarItem(Configuracao.NivelItemExigeAcao, remessa " | " protocolo
                        , TextoDaRemessa(Configuracao.TextoRemessaXmlErroMv, ["{caminho}", caminho]))
            case "tiss_regerar_lotes":
                caminho := (fato.Has("caminho") && fato["caminho"] != "") ? fato["caminho"] : "—"
                if indiceXml["erro"].Has(remessa)
                    continue
                AdicionarItem(Configuracao.NivelItemAviso, remessa " | " protocolo
                    , TextoDaRemessa(Configuracao.TextoRemessaXmlRegerado, ["{caminho}", caminho]))
            case "tiss_sem_registros":
                AdicionarAvisoTissSemRegistros(remessa " | " protocolo)
            default:
                continue
        }
    }
}

ParametroRemessa(parametros, id) {
    if !(parametros is Map) || !parametros.Has(id)
        throw ValueError("Parâmetro " id " ausente", "ParametroRemessa", id)
    return parametros[id]
}

; ─── A coleta ──────────────────────────────────────────────────────────────
; A baixa e por protocolo e nao devolve nada: quem decide o que fazer com cada
; linha e este arquivo.
;
; A devolvida nao entra na remessa — ela ja voltou do atendimento — mas nao
; some: vira aviso do protocolo de origem. Se o protocolo formar uma remessa,
; o aviso fica no grupo dela; sem remessa, fica no topo como problema isolado.
; Devolvida que trava o protocolo inteiro nao gera remessa vazia nem item
; generico: o aviso ja diz o que houve, e "nenhuma conta a receber" repetiria a
; mesma noticia.

ColetarContasPorProtocolo(protocolos) {
    porProtocolo := []
    for protocolo in protocolos {
        baixa := BaixarProtocolo(protocolo)
        linhas := baixa["resultado"]
        devolvidas := ContasDevolvidas(linhas)

        if !TemContaParaRemessa(linhas) {
            ; Sem remessa, os avisos ficam com o protocolo na segunda coluna:
            ; nao ha remessa para dar o numero.
            if (devolvidas.Length)
                ComporAvisosDeProtocolo("— | " protocolo, protocolo, devolvidas, baixa["eventos"])
            else
                AdicionarItem(Configuracao.NivelItemAviso, "— | " protocolo
                    , Configuracao.TextoRemessaProtocoloProtocoloSemContas)
            continue
        }
        porProtocolo.Push(Map("protocolo", protocolo, "linhas", linhas
            , "devolvidas", devolvidas, "eventos", baixa["eventos"]))
    }
    return porProtocolo
}

; Avisos do protocolo: uma linha por conta devolvida e o aviso de salvamento
; nao confirmado. O rotulo e quem chama que decide — com remessa, e o da
; remessa; sem, e "— | protocolo".
ComporAvisosDeProtocolo(rotulo, protocolo, devolvidas, eventos) {
    for conta in devolvidas
        AdicionarItem(Configuracao.NivelItemAviso, rotulo, AvisoDaDevolvida(conta))
    for evento in eventos {
        if (evento["tipo"] = "salvamento_nao_confirmado")
            AdicionarItem(Configuracao.NivelItemAviso, "— | " protocolo
                , StrReplace(Configuracao.TextoBaixaConfirmacaoSalvamentoAusente
                    , "{timeout}", evento["timeoutSegundos"]))
    }
}

TemContaParaRemessa(linhas) {
    for linha in linhas {
        if linha["devolvido"] = 0
            return true
    }
    return false
}

; A baixa fala com o operador pelo arquivo; aqui so o aviso de salvamento nao
; confirmado vira item. Depois dele este macro monta a remessa com as contas
; cuja marcacao nao foi confirmada: a remessa sai certa, porque vem do
; relatorio; o que se perde e a baixa no MOV DOC, e alguem precisa conferir.
; A conta devolvida aparece uma vez no aviso, mesmo que a grade a repita em
; mais de uma linha: o operador precisa do numero, nao da quantidade de linhas
; em que ele estava escrito.

ContasDevolvidas(linhas) {
    vistas := Map()
    contas := []
    for linha in linhas {
        if (linha["devolvido"] = 0) || vistas.Has(linha["conta"])
            continue
        vistas[linha["conta"]] := true
        contas.Push(linha["conta"])
    }
    return contas
}

AvisoDaDevolvida(conta) {
    return TextoDaRemessa(Configuracao.TextoRemessaProtocoloDevolvidaConta
        , ["{conta}", conta])
}

; ─── Uma remessa ───────────────────────────────────────────────────────────
; Tudo que a remessa produz sai daqui, porque e aqui que se sabe o numero dela.
; O numero da remessa e o primeiro rotulo das linhas: enquanto ele nao existe,
; nenhum item desta remessa pode ser escrito.

MontarRemessa(grupo, remessa, competencia, tipo, imprimir, datas, umaRemessaPorGrupo := false) {
    selecao := ContasDaRemessa(grupo["linhas"])
    if !selecao["contas"].Length
        return Map("protocolos", grupo["protocolos"], "fechada", false, "itens", 0)

    contas := []
    for linha in selecao["contas"]
        contas.Push(linha["conta"])

    DefinirContextoRegistro(remessa, JoinTextos(grupo["protocolos"], ", "))
    try {
        podeFechar := (resultado) => DeveFecharTelaDaRemessa(
            umaRemessaPorGrupo, datas, resultado)
        suprimirImpressao := (resultado) => FechamentoComDatasPermitido(datas, resultado)
        resultado := InserirContasNaRemessa(selecao["convenio"], competencia, remessa
            , tipo, contas, imprimir, podeFechar, suprimirImpressao)
    } finally {
        LimparContextoRegistro()
    }

    numeroRemessa := resultado["remessa"]
    rotulo := RotuloDaRemessa(numeroRemessa, grupo["protocolos"])

    ; A competencia nova e a remessa nova nascem juntas, e a remessa que o
    ; operador pediu nao pode ser usada: nao existia competencia para ela. O
    ; aviso so faz sentido quando houve remessa pedida; sem ela, nada foi
    ; ignorado.
    if (remessa != "" && resultado.Get("competencia_criada", false))
        AdicionarItem(Configuracao.NivelItemAviso, rotulo
            , TextoDaRemessa(Configuracao.TextoRemessaProtocoloCompetenciaCriada
                , ["{competencia}", competencia
                , "{informada}", remessa
                , "{nova}", numeroRemessa]))

    ; Avisos do protocolo, agora com o numero da remessa no rotulo: quem tem
    ; remessa nao fica orfao na tela.
    for info in grupo["protocolosInfo"]
        ComporAvisosDeProtocolo(
            RotuloDaRemessa(numeroRemessa, [info["protocolo"]])
            , info["protocolo"], info["devolvidas"], info["eventos"])

    ; As contas de outro convenio sao ditas antes das inseridas: sao as que o
    ; operador precisa ver primeiro para saber por que a quantidade da remessa
    ; nao bate com a quantidade de contas do protocolo.
    ; Os pares de `{marcador}` vao para TextoDaRemessa para caber as duas trocas
    ; num argumento so; a forma por parametro nao e exigencia do StrReplace,
    ; que aceita propriedade e encadeamento, medido em 2.0.30.
    for linha in selecao["fora"] {
        AdicionarItem(Configuracao.NivelItemAviso
            , RotuloDaRemessa(numeroRemessa, [linha["protocolo"]])
            , TextoDaRemessa(Configuracao.TextoRemessaProtocoloContaConvenioDiferente
                , ["{conta}", linha["conta"]
                , "{convenio}", linha["convenio"]]))
    }

    for conta in resultado["aceitas"] {
        ; Uma linha por conta e volume, e nao informacao: a remessa ja diz o
        ; total em `TextoRemessaProtocoloResumoRemessa`, e a recusada do lado
        ; mostra o que nao entrou. O registro de quais contas entraram fica no
        ; arquivo, que e onde o detalhe mora.
        Registrar(Configuracao.NivelRegistroDetalhe
            , TextoDaRemessa(Configuracao.TextoRemessaContaInserida, ["{conta}", conta]))
    }

    temRecusaQueExigeAcao := false
    for recusada in resultado["recusadas"] {
        recusa := RecusaDaConta(recusada["motivo"])
        if (recusa["nivel"] = Configuracao.NivelItemExigeAcao)
            temRecusaQueExigeAcao := true
        rotuloConta := RotuloDaRemessa(numeroRemessa
            , [ProtocoloDaConta(selecao["contas"], recusada["conta"])])
        AdicionarItem(recusa["nivel"], rotuloConta
            , TextoDaRemessa(Configuracao.TextoRemessaContaRecusada
                , ["{conta}", recusada["conta"]
                , "{motivo}", recusa["texto"]]))
    }

    AdicionarItensDeImpressao(resultado["eventos"], rotulo)

    AdicionarItem(Configuracao.NivelItemInformativo, rotulo
        , TextoDaRemessa(Configuracao.TextoRemessaProtocoloResumoRemessa
            , ["{quantidade}", resultado["aceitas"].Length
            , "{convenio}", selecao["convenio"]]))

    ; A variavel nao pode se chamar como a funcao: em AutoHotkey v2 os nomes nao
    ; diferenciam caixa, e `itensDaRemessa := ItensDaRemessa(...)` esconderia a
    ; propria funcao — o mesmo tropeço que GerarXmlTiss ja registra.
    itensDa := ItensDoRotulo(rotulo)
    return Map(
        "remessa", numeroRemessa,
        "protocolos", grupo["protocolos"],
        "rotulo", rotulo,
        "itens", itensDa.Length,
        "itens_da_remessa", itensDa,
        "tem_recusa_que_exige_acao", temRecusaQueExigeAcao,
        "fechada", false
    )
}

ProtocoloDaConta(contas, conta) {
    for linha in contas {
        if (linha["conta"] != conta)
            continue
        if !linha.Has("protocolo") || linha["protocolo"] = ""
            throw ValueError("Conta recusada sem protocolo de origem"
                , "ProtocoloDaConta", conta)
        return linha["protocolo"]
    }
    throw ValueError("Protocolo de origem nao encontrado para conta recusada"
        , "ProtocoloDaConta", conta)
}

; Todas as remessas sao montadas antes de qualquer fechamento. A recusa que
; exige acao passa explicitamente pelo gate porque agora tem rotulo proprio; um
; item apenas de aviso continua seguindo a politica de aviso.

FecharRemessasElegiveis(remessas, datas) {
    if !datas["fechar"]
        return

    for remessa in remessas {
        if (remessa["remessa"] = "")
            continue
        if (remessa["tem_recusa_que_exige_acao"]
            || RemessaBarrada(remessa["itens_da_remessa"])) {
            AdicionarItem(Configuracao.NivelItemAviso, remessa["rotulo"]
                , Configuracao.TextoRemessaPoupada)
            continue
        }

        fechamento := FecharRemessa(remessa["remessa"], datas["entrega"], datas["vencimento"])
        jaEstavaFechada := AdicionarAvisoRemessaJaFechada(fechamento["eventos"], remessa["rotulo"])
        if !jaEstavaFechada
            AdicionarItem(Configuracao.NivelItemInformativo, remessa["rotulo"]
                , TextoDaRemessa(Configuracao.TextoRemessaFechada
                    , ["{entrega}", datas["entrega"]
                    , "{vencimento}", datas["vencimento"]]))
        AdicionarItensDeImpressao(fechamento["eventos"], remessa["rotulo"])
        remessa["fechada"] := true
    }
}

GerarXmlsDasRemessasFechadas(remessas) {
    cursorXml := 0
    for remessa in remessas {
        if !remessa["fechada"]
            continue
        caminho := GerarXmlTiss(remessa["remessa"])
        lote := FatosDoDiarioDesde(cursorXml)
        cursorXml := lote["proximo"]
        AdicionarResultadoXmlTiss(remessa["remessa"], remessa["rotulo"], caminho, lote["fatos"])
    }
}

; ─── Como o resultado e lido ───────────────────────────────────────────────
; O rotulo e a chave de tudo, e separa os itens de uma remessa dos itens das
; outras. As pecas que o macro de unir remessas usa iguais — RotuloDaRemessa,
; ItensDoRotulo e RemessaBarrada — moram em regras_ffcv.ahk. CategoriaDoLote
; usa os itens acumulados da execução e mora em base/execucao/resultados.ahk.

FormarResultadoRemessa(quantidadeProtocolos) {
    return Map("categoria", CategoriaDoLote()
        , "resumo", TextoDaRemessa(Configuracao.TextoRemessaProtocoloResumoMacro
            , ["{quantidade}", quantidadeProtocolos]))
}