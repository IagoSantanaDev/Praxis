; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
AbrirTelaBaixa(janela) {
    inicio := A_TickCount
    controlesAntes := WinGetControlsHwnd(janela).Length
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: abrindo a tela de Baixa (Alt+mpb). controles antes=" controlesAntes ".")
    if !EnviarAtalho(janela, BAIXA_ATALHO)
        throw ErroFatal("Não consegui trazer o MOV DOC para frente antes do Alt+mpb.", "AbrirTelaBaixa")
    ; No MV a troca de tela acontece no mesmo HWND: o que muda é o título e a
    ; contagem de controles, não a existência da janela. Por isso a condição de
    ; chegada é da tela, e o componente traz para frente e estabiliza.
    chegada := () => InStr(WinGetTitle(janela), BAIXA_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    ; Estabilizar prova que a tela parou de mudar, não que ela já aceita o
    ; protocolo: sem o texto da consulta, a escrita cairia numa tela que ainda
    ; não tem o campo.
    if (AguardarImagem(janela, [CaminhoImagemMv("consulta_habilitada")]
        , Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela de Baixa não mostrou a consulta habilitada depois de abrir."
            , "AbrirTelaBaixa")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: tela de Baixa pronta em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. controles depois=" WinGetControlsHwnd(janela).Length ".")
}

ConsultarProtocolo(janela, protocolo) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: consultando protocolo " protocolo ".")
    if !EscreverTexto(janela, BAIXA_CAMPO_PROTOCOLO, protocolo)
        throw ErroFatal("Não consegui preencher o protocolo " protocolo ".", "ConsultarProtocolo")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: protocolo " protocolo " preenchido no campo " BAIXA_CAMPO_PROTOCOLO ".")
    if !ClicarEConferir(janela, () => ClicarBotao(janela, BAIXA_BOTAO_F8)
        , [CaminhoImagemMv("consulta")], Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui acionar a consulta (F8) do protocolo " protocolo
            " nem ver a consulta terminar em " (Configuracao.TimeoutTelaMs / 1000) " s."
            , "ConsultarProtocolo")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: consulta (F8) do protocolo " protocolo " confirmada pela imagem em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; A imagem sempre e aguardada, mesmo se o comando do clique reportar falha:
; ela e a prova de que o salvamento ocorreu. Sem imagem, um clique confirmado
; continua sendo gravacao incerta; sem imagem e sem clique, o passo e fatal.
SalvarBaixa(janela, protocolo) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: acionando salvar (F10) do protocolo " protocolo ".")
    clicou := ClicarBotao(janela, BAIXA_BOTAO_F10)
    resultado := AguardarImagem(janela, [CaminhoImagemBaixa("salvou")], Configuracao.TimeoutTelaMs)
    if !clicou && !resultado
        throw ErroFatal("Não consegui acionar o salvar (F10) do protocolo " protocolo ".", "SalvarBaixa")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: confirmacao visual de salvamento do protocolo " protocolo
        ": " (resultado ? "presente" : "ausente") " em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    if resultado
        RegistrarFato("baixa_salva", Map("protocolo", protocolo))
    return resultado
}

SairDaBaixa(janela, assinaturaAntes) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: saindo da tela de Baixa.")
    FecharTelaDoMv(janela, BAIXA_BOTAO_SAIR, assinaturaAntes, "Baixa", "SairDaBaixa")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: tela de Baixa fechada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms e assinatura anterior restaurada.")
}

FecharPopupFim() {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: fechando popup de fim.")
    if !FecharModal(Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui fechar o popup de fim do protocolo.", "FecharPopupFim")
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: popup de fim fechado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

AvancarGrid(janela) {
    inicio := A_TickCount
    ultimaY := BAIXA_GRID_LINHAS_Y[BAIXA_GRID_LINHAS_Y.Length]
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: avancando a grid. ultima linha y=" ultimaY ".")
    if ModalAberto()
        return FecharPopupFim()
    ClicarNaCelula(janela, BAIXA_GRID_CONTA_X, ultimaY)
    VerificarParada()
    if ModalAberto()
        return FecharPopupFim()
    ; A conferência de modal fica **entre** um `{Down}` e outro, e o `Sleep`
    ; sai do laço.
    ;
    ; Os quatro downs num `Send` só pareciam render 150 ms, porque se pagava
    ; `AssentamentoTecla` quatro vezes (200 ms) para o mesmo bloco — e o `Send`
    ; em si custa 0 ms medido. Chamar um por vez e dormir uma vez entrega os
    ; 150 ms sem perder nada.
    ;
    ; E a conferência no meio não é ornamentso: **o popup de fim não só
    ; aparece quando o cursor passa da última linha, ele pode aparecer na
    ; primeira, na segunda ou na terceira.
    ; Num `Send` único, as teclas que sobram iriam para o popup em
    ; vez de para a grade. Enviando uma por vez, o popup da linha 1 é visto
    ; antes de a 2, a 3 e a 4 saírem.
    ;
    ; Um probe mediu que um modal que abre a qualquer momento durante a
    ; chamada é visto pela conferência seguinte, de 31 ms a 125 ms, porque o
    ; popup é janela persistente. Isso prova que a detecção não depende de qual
    ; conferência roda — **não** prova que o popup do MV apareça, nem o que ele
    ; faz com as teclas restantes. Isso é o roteiro no MV.
    Loop BAIXA_GRID_LINHAS_Y.Length {
        VerificarParada()
        if ModalAberto()
            return FecharPopupFim()
        Send("{Down}")
    }
    Sleep(Configuracao.AssentamentoTeclaMs)
    VerificarParada()
    if ModalAberto()
        return FecharPopupFim()
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: grid avancada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return false
}

ProcessarBlocoComContas(janela, protocolo, coleta) {
    estados := LerEstadosBloco(janela)
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: processando bloco com contas do protocolo " protocolo
        " (" estados.Length " linha(s) lida(s)).")
    novos := 0
    for estado in estados {
        linha := estado["linha"]
        conta := LerCampoGrid(janela, protocolo, linha, BAIXA_GRID_CONTA_X, "conta", "a conta")
        convenio := (conta = "") ? "" : LerCampoGrid(janela, protocolo, linha, BAIXA_GRID_CONVENIO_X, "convenio", "o convênio")
        if (conta = "" || convenio = "") {
            Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: modal aberto durante a leitura do bloco do protocolo "
                protocolo ".")
            return Map("novos", novos, "fim", false, "modal", true)
        }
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
    return Map("novos", novos, "fim", estados.Length < BAIXA_GRID_LINHAS_Y.Length, "modal", false)
}

ColetarGrid(janela, protocolo) {
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: coletando grid com contas do protocolo " protocolo ".")
    coleta := NovaColeta()
    semNovos := 0
    Loop Configuracao.BaixaBlocosGrid {
        VerificarParada()
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: bloco " A_Index " da coleta com contas do protocolo " protocolo ".")
        bloco := ProcessarBlocoComContas(janela, protocolo, coleta)
        if ModalAberto()
            FecharPopupFim()
        ; Modal no meio do bloco: mesma saída do `AvancarGrid` abaixo. O popup já
        ; foi fechado, o bloco é relido e a deduplicação descarta o que já entrou.
        if bloco["modal"] {
            ProcessarBlocoComContas(janela, protocolo, coleta)
            return coleta
        }
        if bloco["fim"]
            return coleta
        semNovos := (bloco["novos"] = 0) ? semNovos + 1 : 0
        if (semNovos >= Configuracao.BaixaBlocosSemNovoComContas) {
            if ModalAberto()
                FecharPopupFim()
            Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: grid do protocolo " protocolo
                " encerrada apos " semNovos " bloco(s) sem conta nova.")
            return coleta
        }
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
    ; O bloco de padrao repetido tambem entra na contagem. `PadraoBloco`
    ; compara so devolvido/recebido, entao dois blocos de mesmo padrao podem
    ; trazer contas diferentes, e parar no primeiro repetido perde conta. O
    ; preco e a grade que nao avancou contar a mesma linha de novo, e e o que
    ; o "(aprox.)" do item de contagens declara ao operador.
    for estado in estados {
        if estado["devolvido"]
            coleta["devolvidas"] += 1
        else if (estado["recebido"] = 1 && !estado.Has("marcada"))
            coleta["jaRecebidas"] += 1
    }
    coleta["ultimoPadrao"] := padrao
    Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: bloco sem contas do protocolo " protocolo
        " concluido. marcadas=" marcadas ", repetido=" (repetido ? "sim" : "nao") ".")
    return Map("estados", estados, "marcadas", marcadas, "repetido", repetido)
}

PercorrerGrid(janela, protocolo, eventos) {
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: percorrendo grid sem coleta de contas do protocolo " protocolo ".")
    coleta := NovaColeta()
    padroesIguais := 0
    Loop Configuracao.BaixaBlocosGrid {
        VerificarParada()
        Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: bloco " A_Index " sem contas do protocolo " protocolo ".")
        bloco := ProcessarBlocoSemContas(janela, protocolo, coleta)
        estados := bloco["estados"]
        if (estados.Length < BAIXA_GRID_LINHAS_Y.Length) {
            Registrar(Configuracao.NivelRegistroDetalhe, "Baixa: grid do protocolo " protocolo
                " terminou no bloco " A_Index " (" estados.Length " linha(s)).")
            return coleta
        }

        if (bloco["repetido"] && bloco["marcadas"] = 0)
            padroesIguais += 1
        else
            padroesIguais := 1
        if (padroesIguais >= Configuracao.BaixaBlocosRepetidosSemContas) {
            AvisarParadaAntecipada(protocolo, eventos)
            return coleta
        }
        if AvancarGrid(janela) {
            ProcessarBlocoSemContas(janela, protocolo, coleta)
            return coleta
        }
    }
    throw ErroFatal("A grid do protocolo " protocolo " passou de " Configuracao.BaixaBlocosGrid " blocos. Nada foi salvo.", "PercorrerGrid")
}

FinalizarBaixa(janela, protocolo, coleta, coletarContas, eventos) {
    Registrar(Configuracao.NivelRegistroEtapa, "Baixa: finalizando protocolo " protocolo
        " (marcadas=" coleta["marcadas"] ", linhas=" coleta["linhas"].Length
        ", jaRecebidas=" coleta["jaRecebidas"] ", devolvidas=" coleta["devolvidas"] ").")
    marcadas := coleta["marcadas"]
    if (marcadas = 0 && coleta["linhas"].Length = 0
        && coleta["devolvidas"] = 0 && coleta["jaRecebidas"] = 0) {
        RegistrarEvento(eventos, "Baixa", "sem_registros", Map("protocolo", protocolo))
        return
    }

    if (marcadas > 0 && SalvarBaixa(janela, protocolo) = 0) {
        RegistrarEvento(eventos, "Baixa", "salvamento_nao_confirmado", Map(
            "protocolo", protocolo,
            "timeoutSegundos", Configuracao.TimeoutTelaMs / 1000))
    } else if (marcadas = 0) {
        RegistrarEvento(eventos, "Baixa", "sem_marca_nova", Map("protocolo", protocolo))
    }

    if (!coletarContas && coleta["devolvidas"] > 0) {
        RegistrarEvento(eventos, "Baixa", "contas_devolvidas", Map(
            "protocolo", protocolo,
            "quantidade", coleta["devolvidas"]))
    }

    if !coletarContas {
        RegistrarEvento(eventos, "Baixa", "contagens", Map(
            "protocolo", protocolo,
            "marcadas", marcadas,
            "recebidas", coleta["jaRecebidas"],
            "devolvidas", coleta["devolvidas"]))
    }
}
