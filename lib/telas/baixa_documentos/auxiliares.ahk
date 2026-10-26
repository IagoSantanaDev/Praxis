; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
SoDigitosBaixa(valor, minimo, maximo := 0) {
    if !DigitosValidos(valor, minimo)
        return false
    tamanho := StrLen(valor)
    return (maximo = 0 || tamanho <= maximo)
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

; Devolve "" **só** quando um modal está aberto antes do clique: com o modal na
; frente o Windows não deixa ativar a grade e `ClicarNaCelula` lançaria o erro
; de ativação. Quem chama trata o modal. Esgotar as duas tentativas continua
; lançando `ErroFatal`.
LerCampoGrid(janela, protocolo, linha, x, tipoCampo, nomeCampo) {
    Loop 2 {
        VerificarParada()
        if ModalAberto()
            return ""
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

PadraoBloco(estados) {
    padrao := ""
    for estado in estados
        padrao .= estado["devolvido"] "/" estado["recebido"] ";"
    return padrao
}

AvisarParadaAntecipada(protocolo, eventos) {
    RegistrarEvento(eventos, "Baixa", "parada_antecipada", Map(
        "protocolo", protocolo,
        "blocos", Configuracao.BaixaBlocosRepetidosSemContas))
}

CaminhoImagemBaixa(tipo) {
    return CaminhoImagemConfigurada("baixa", tipo
        , "Imagem da Baixa desconhecida", "CaminhoImagemBaixa")
}
