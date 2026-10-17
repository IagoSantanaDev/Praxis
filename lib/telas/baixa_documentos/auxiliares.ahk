; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
SoDigitosBaixa(valor, minimo, maximo := 0) {
    if !RegExMatch(valor, "^\d+$")
        return false
    tamanho := StrLen(valor)
    return tamanho >= minimo && (maximo = 0 || tamanho <= maximo)
}

ConvenioValido(valor) {
    return SoDigitosBaixa(valor, Configuracao.DigitosConvenioMin
        , Configuracao.DigitosConvenioMax)
}

ProtocoloBaixaValido(valor) {
    return SoDigitosBaixa(valor, Configuracao.DigitosProtocoloMin)
}

NovaColeta() {
    return Map(
        "linhas", [],
        "vistos", Map(),
        "marcadas_pelo_fluxo", Map(),
        "devolvidas_vistas", Map(),
        "marcadas", 0,
        "jaRecebidas", 0,
        "devolvidas", 0,
        "ultimoPadrao", ""
    )
}

LerEstadosBloco(janela) {
    global BAIXA_CHECK_DEVOLVIDO, BAIXA_CHECK_RECEBIDO
    estados := []
    for indice, _ in BAIXA_GRID_LINHAS_Y {
        classeDevolvido := BAIXA_CHECK_DEVOLVIDO[indice]
        habilitado := CheckboxHabilitado(janela, classeDevolvido)
        if (habilitado = "")
            throw ErroFatal("Não consegui ler o checkbox Devolvido da linha " indice " (controle " classeDevolvido ").", "LerEstadosBloco")
        if (habilitado = 0)
            break

        devolvido := LerCheckbox(janela, classeDevolvido)
        if (devolvido != 0 && devolvido != 1)
            throw ErroFatal("Não consegui ler o checkbox Devolvido da linha " indice " (controle " classeDevolvido ").", "LerEstadosBloco")
        recebido := ""
        if (devolvido = 0) {
            classeRecebido := BAIXA_CHECK_RECEBIDO[indice]
            recebido := LerCheckbox(janela, classeRecebido)
            if (recebido != 0 && recebido != 1)
                throw ErroFatal("Não consegui ler o checkbox Recebido da linha " indice " (controle " classeRecebido ").", "LerEstadosBloco")
        }
        estados.Push(Map("linha", indice, "devolvido", devolvido, "recebido", recebido))
    }
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: lidos " estados.Length " estados do bloco da grid.")
    return estados
}

LerCampoGrid(janela, protocolo, linha, x, tipoCampo, nomeCampo) {
    Loop 2 {
        valor := LerCampoPorClique(janela, x, BAIXA_GRID_LINHAS_Y[linha], valor =>
            tipoCampo = "conta" ? ContaValida(valor) : ConvenioValido(valor))
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: leitura de " nomeCampo " da linha " linha
            " do protocolo " protocolo " (tentativa " A_Index "): " (valor = "" ? "<vazio>" : valor) ".")
        if (valor != "")
            return valor
    }
    throw ErroFatal("Não consegui ler " nomeCampo " da linha " linha " do protocolo " protocolo " após duas tentativas.", "LerCampoGrid")
}

RegistrarLinhaBaixa(coleta, protocolo, conta, convenio, devolvido, recebido, &indiceLinha) {
    chave := protocolo "|" conta "|" convenio
    estado := devolvido "/" recebido
    if !coleta["vistos"].Has(chave)
        coleta["vistos"][chave] := Map()
    estadosVistos := coleta["vistos"][chave]

    if estadosVistos.Has(estado) {
        indiceLinha := estadosVistos[estado]
        return false
    }

    if (devolvido && !coleta["devolvidas_vistas"].Has(conta)) {
        coleta["devolvidas_vistas"][conta] := true
        coleta["devolvidas"] += 1
    }

    if (!devolvido && recebido = 1 && coleta["marcadas_pelo_fluxo"].Has(chave)) {
        indiceLinha := coleta["marcadas_pelo_fluxo"][chave]
        coleta["linhas"][indiceLinha]["recebido"] := 1
        estadosVistos[estado] := indiceLinha
        return false
    }

    indiceLinha := coleta["linhas"].Length + 1
    coleta["linhas"].Push(Map(
        "protocolo", protocolo,
        "conta", conta,
        "convenio", convenio,
        "devolvido", devolvido,
        "recebido", recebido
    ))
    estadosVistos[estado] := indiceLinha
    return true
}

MarcarRecebida(janela, protocolo, linha, coleta, conta := "", chave := "", indiceLinha := 0) {
    global BAIXA_CHECK_RECEBIDO
    detalhe := (conta = "") ? "" : " (conta " conta ")"
    classNN := BAIXA_CHECK_RECEBIDO[linha]
    if !MarcarCheckbox(janela, classNN, true)
        throw ErroFatal("Não consegui marcar Recebido na linha " linha detalhe " do protocolo " protocolo ". Nada foi salvo.", "MarcarRecebida")
    coleta["marcadas"] += 1
        if (chave != "")
            coleta["marcadas_pelo_fluxo"][chave] := indiceLinha
    Registrar(Configuracao.NivelRegistroDetalhe, "Recebido marcado na linha " linha detalhe " do protocolo " protocolo ".")
}

ProcessarBlocoComContas(janela, protocolo, coleta) {
    estados := LerEstadosBloco(janela)
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: processando bloco com contas do protocolo " protocolo
        " (" estados.Length " linha(s) lida(s)).")
    novos := 0
    for estado in estados {
        linha := estado["linha"]
        conta := LerCampoGrid(janela, protocolo, linha, BAIXA_GRID_CONTA_X, "conta", "a conta")
        convenio := LerCampoGrid(janela, protocolo, linha, BAIXA_GRID_CONVENIO_X, "convenio", "o convênio")
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: linha " linha " do protocolo " protocolo
            " - conta=" conta ", convenio=" convenio ", devolvido=" estado["devolvido"]
            ", recebido=" estado["recebido"] ".")
        chave := protocolo "|" conta "|" convenio
        nova := RegistrarLinhaBaixa(coleta, protocolo, conta, convenio
            , estado["devolvido"], estado["recebido"], &indiceLinha)
        if nova {
            novos += 1
            if (!estado["devolvido"] && estado["recebido"] = 1)
                coleta["jaRecebidas"] += 1
        }
        if estado["devolvido"] {
            continue
        }
        if (estado["recebido"] = 0)
            MarcarRecebida(janela, protocolo, linha, coleta, conta, chave, indiceLinha)
    }
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: bloco com contas do protocolo " protocolo
        " concluido. novos=" novos ", fimDaGrid=" (estados.Length < BAIXA_GRID_LINHAS_Y.Length) ".")
    return Map("novos", novos, "fim", estados.Length < BAIXA_GRID_LINHAS_Y.Length)
}

ColetarGrid(janela, protocolo) {
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: coletando grid com contas do protocolo " protocolo ".")
    coleta := NovaColeta()
    semNovos := 0
    Loop Configuracao.BaixaBlocosGrid {
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: bloco " A_Index " da coleta com contas do protocolo " protocolo ".")
        bloco := ProcessarBlocoComContas(janela, protocolo, coleta)
        if bloco["fim"]
            return coleta
        semNovos := (bloco["novos"] = 0) ? semNovos + 1 : 0
        if (semNovos >= Configuracao.BaixaBlocosSemNovoComContas)
            return coleta
        if AvancarGrid(janela) {
            ProcessarBlocoComContas(janela, protocolo, coleta)
            return coleta
        }
    }
    throw ErroFatal("A grid do protocolo " protocolo " passou de " Configuracao.BaixaBlocosGrid " blocos. Nada foi salvo.", "ColetarGrid")
}

ProcessarBlocoSemContas(janela, protocolo, coleta) {
    estados := LerEstadosBloco(janela)
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: processando bloco sem contas do protocolo " protocolo
        " (" estados.Length " linha(s) lida(s)).")
    marcadas := 0
    for estado in estados {
        if estado["devolvido"] || estado["recebido"] = 1
            continue
        MarcarRecebida(janela, protocolo, estado["linha"], coleta)
        estado["recebido"] := 1
        estado["marcada"] := true
        marcadas += 1
    }

    padrao := PadraoBloco(estados)
    repetido := (padrao = coleta["ultimoPadrao"])
    if !repetido {
        for estado in estados {
            if estado["devolvido"]
                coleta["devolvidas"] += 1
            else if (estado["recebido"] = 1 && !estado.Has("marcada"))
                coleta["jaRecebidas"] += 1
        }
    }
    coleta["ultimoPadrao"] := padrao
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: bloco sem contas do protocolo " protocolo
        " concluido. marcadas=" marcadas ", repetido=" (repetido ? "sim" : "nao") ".")
    return Map("estados", estados, "marcadas", marcadas, "repetido", repetido)
}

PercorrerGrid(janela, protocolo, notificarUI := true) {
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: percorrendo grid sem coleta de contas do protocolo " protocolo ".")
    coleta := NovaColeta()
    padroesIguais := 0
    Loop Configuracao.BaixaBlocosGrid {
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: bloco " A_Index " sem contas do protocolo " protocolo ".")
        bloco := ProcessarBlocoSemContas(janela, protocolo, coleta)
        estados := bloco["estados"]
        if (estados.Length < BAIXA_GRID_LINHAS_Y.Length)
            return coleta

        if (bloco["repetido"] && bloco["marcadas"] = 0)
            padroesIguais += 1
        else
            padroesIguais := 1
        if (padroesIguais >= Configuracao.BaixaBlocosRepetidosSemContas) {
            AvisarParadaAntecipada(protocolo, notificarUI)
            return coleta
        }
        if AvancarGrid(janela) {
            ProcessarBlocoSemContas(janela, protocolo, coleta)
            return coleta
        }
    }
    throw ErroFatal("A grid do protocolo " protocolo " passou de " Configuracao.BaixaBlocosGrid " blocos. Nada foi salvo.", "PercorrerGrid")
}

FinalizarBaixa(janela, protocolo, coleta, coletarContas, notificarUI := true) {
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: finalizando protocolo " protocolo
        " (marcadas=" coleta["marcadas"] ", linhas=" coleta["linhas"].Length
        ", jaRecebidas=" coleta["jaRecebidas"] ", devolvidas=" coleta["devolvidas"] ").")
    marcadas := coleta["marcadas"]
    if (marcadas = 0 && coleta["linhas"].Length = 0
        && coleta["devolvidas"] = 0 && coleta["jaRecebidas"] = 0) {
        if notificarUI
            AdicionarItem(Configuracao.NivelItemAviso, protocolo " | —", Configuracao.TextoBaixaSemRegistros)
        return
    }

    if (marcadas > 0 && SalvarBaixa(janela, protocolo) = 0) {
        texto := StrReplace(Configuracao.TextoBaixaConfirmacaoSalvamentoAusente
            , "{timeout}", Configuracao.TimeoutTela / 1000)
        Registrar(Configuracao.NivelRegistroAviso, "Protocolo " protocolo ": " texto, notificarUI)
        if notificarUI
            AdicionarItem(Configuracao.NivelItemAviso, protocolo " | —", texto)
    } else if (marcadas = 0) {
        if notificarUI
            AdicionarItem(Configuracao.NivelItemInformativo, protocolo " | —", Configuracao.TextoBaixaF10NaoAcionado)
    }

    if (coleta["devolvidas"] > 0) {
        if !coletarContas {
            textoDevolvidas := StrReplace(Configuracao.TextoBaixaDevolvidasSemConta
                , "{quantidade}", coleta["devolvidas"])
            Registrar(Configuracao.NivelRegistroAviso, textoDevolvidas, notificarUI)
            if notificarUI
                AdicionarItem(Configuracao.NivelItemAviso, protocolo " | —", textoDevolvidas)
        }
    }

    if !coletarContas && notificarUI {
        resumo := StrReplace(Configuracao.TextoBaixaContagensProtocolo, "{marcadas}", marcadas)
        resumo := StrReplace(resumo, "{recebidas}", coleta["jaRecebidas"])
        resumo := StrReplace(resumo, "{devolvidas}", coleta["devolvidas"])
        AdicionarItem(Configuracao.NivelItemInformativo, protocolo " | —", resumo)
    }
}

PadraoBloco(estados) {
    padrao := ""
    for estado in estados
        padrao .= estado["devolvido"] "/" estado["recebido"] ";"
    return padrao
}

AvisarParadaAntecipada(protocolo, notificarUI := true) {
    texto := StrReplace(Configuracao.TextoBaixaParadaAntecipada
        , "{quantidade}", Configuracao.BaixaBlocosRepetidosSemContas)
    Registrar(Configuracao.NivelRegistroAviso, "Protocolo " protocolo ": " texto, notificarUI)
    if notificarUI
        AdicionarItem(Configuracao.NivelItemAviso, protocolo " | —", texto)
}