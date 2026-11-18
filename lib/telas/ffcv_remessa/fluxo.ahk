; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxo de tela da Manutencao de Remessa (FFCV). Ele abre a tela, escolhe a
; remessa existente ou cria uma nova, insere as contas, e no fim imprime o
; relatorio de atendimentos ou fecha a entrega — e devolve o numero da remessa
; com o resultado de cada conta.
;
; Tudo que muda por execucao e parametro: o macro e quem conhece a operacao, o
; dia e a competencia. Nenhum item de resultado sai daqui: a tela classifica a
; recusa e devolve, e quem decide o nivel do item e o macro.
;
; Nao ha nada opcional. Erro de tela, popup de recusa desconhecido, conta em
; estado incerto e remessa que nao fecha sao fatais.

; Segunda ramificacao da mesma tela: desvincular as contas de uma remessa e
; apagar a remessa que ficou vazia. E o que o macro de unir remessas chama antes
; de montar a remessa de destino — as contas vem do relatorio, nao da remessa.
;
; O roteiro nao mede popup de recusa neste caminho, entao nenhum caso conhecido
; se aplica aqui: erro de tela e modal inesperado seguem fatais.

DesvincularRemessa(convenio, competencia, remessa) {
    inicio := A_TickCount
    RegistrarInicioFluxo("Desvincular Remessa FFCV", "convenio=" convenio ", competencia=" competencia ", remessa=" remessa)
    ValidarDesvinculacao(convenio, competencia, remessa)

    janela := GarantirJanelaRemessa(&assinaturaAntes)
    HabilitarConsulta(janela)
    InformarConvenio(janela, convenio, competencia)
    ExecutarConsulta(janela)
    AvancarBloco(janela)
    SelecionarRemessaExistente(janela, remessa)

    DesvincularContasDaRemessa(janela, remessa)
    VoltarAoBlocoDaRemessa(janela)
    ExcluirRemessaVazia(janela, remessa)
    SalvarRemessa(janela, remessa)
    FecharTelaRemessa(janela, assinaturaAntes)

    ; Quem chamou ja conhece o numero da remessa, e a tela nao produz nenhum
    ; outro dado: o que ela devolve e ter chegado ao fim sem erro.
    RegistrarFimFluxo("Desvincular Remessa FFCV", ((A_TickCount - inicio) & 0xFFFFFFFF), "remessa=" remessa)
    return true
}

; Reabre uma remessa ja existente com os dados capturados na TISS. Button4
; habilitado significa fechada; desabilitado significa que ela ja esta aberta.
AbrirRemessaExistente(convenio, competencia, remessa) {
    ValidarDesvinculacao(convenio, competencia, remessa)
    inicio := A_TickCount
    RegistrarInicioFluxo("Abrir Remessa FFCV", "convenio=" convenio
        ", competencia=" competencia ", remessa=" remessa)

    janela := GarantirJanelaRemessa(&assinaturaAntes)
    HabilitarConsulta(janela)
    InformarConvenio(janela, convenio, competencia)
    ExecutarConsulta(janela)
    AvancarBloco(janela)
    SelecionarRemessaExistente(janela, remessa)

    estado := AcionarAberturaRemessa(janela)
    if (estado = "ja_aberta")
        Registrar(Configuracao.NivelRegistroDetalhe
            , "FFCV: remessa " remessa " já estava aberta; Button4 desabilitado.")

    RegistrarFato("remessa_abertura", Map("remessa", remessa, "estado", estado))
    FecharTelaRemessa(janela, assinaturaAntes)
    RegistrarFimFluxo("Abrir Remessa FFCV", ((A_TickCount - inicio) & 0xFFFFFFFF)
        , "remessa=" remessa ", estado=" estado)
    return estado
}

InserirContasNaRemessa(convenio, competencia, remessa, tipo, contas, imprimir
    , podeFechar := "", suprimirImpressao := "") {
    ; A validacao vem antes do log e de qualquer leitura de `contas.Length`:
    ; entrada que nao e lista falha com ValueError nomeado, nao com erro de
    ; propriedade sem o valor recusado.
    ValidarInsercaoRemessa(convenio, competencia, remessa, tipo, contas, imprimir)
    inicio := A_TickCount
    RegistrarInicioFluxo("Inserir Contas na Remessa FFCV", "convenio=" convenio ", competencia=" competencia ", remessa=" (remessa = "" ? "<nova>" : remessa) ", tipo=" tipo ", contas=" contas.Length ", imprimir=" (imprimir ? "sim" : "nao"))

    janela := GarantirJanelaRemessa(&assinaturaAnterior)
    campos := CamposDaRemessa(remessa, competencia)

    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: preparando remessa. convenio=" convenio
        ", competencia=" (competencia = "" ? "<vazia>" : competencia)
        ", remessa=" (remessa = "" ? "<nova>" : remessa) ".")
    inicioPreparo := A_TickCount
    preparo := PrepararRemessa(janela, convenio, competencia, remessa, tipo, campos)
    numeroRemessa := preparo["remessa"]
    ; A remessa que nasceu com a competência nova é nova nesta execução, mesmo
    ; que o macro tenha pedido uma existente: o campo de conta segue o estado
    ; real da tela, e não o número que foi pedido.
    if preparo.Get("competencia_criada", false)
        campos["conta"] := ContaDaRemessa("", competencia)
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: remessa preparada em "
        ((A_TickCount - inicioPreparo) & 0xFFFFFFFF) " ms. numero=" numeroRemessa ".")

    assinaturaTelaRemessa := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
    Registrar(Configuracao.NivelRegistroEtapa, "FFCV: inserindo " contas.Length " conta(s).")
    resultado := InserirContas(janela, contas, campos["conta"], tipo)
    RegistrarFato("conta_inserida", Map(
        "remessa", numeroRemessa,
        "quantidade", resultado["aceitas"].Length
    ))

    FecharPopupConta(janela)
    VoltarParaTelaRemessa(janela, assinaturaTelaRemessa, IMPRESSAO_JANELA_RELATORIO)
    SalvarRemessa(janela, numeroRemessa)

    ; O macro pode deixar a impressao para o fluxo de fechamento seguinte.
    deveImprimir := DeveImprimirRelatorioDaRemessa(imprimir, suprimirImpressao, resultado)
    impressao := ImprimirRelatorioDaRemessa(janela, deveImprimir)
    if deveImprimir
        VoltarParaTelaRemessa(janela, assinaturaTelaRemessa, IMPRESSAO_JANELA_RELATORIO)

    resultado["remessa"] := numeroRemessa
    resultado["competencia_criada"] := preparo.Get("competencia_criada", false)
    resultado["eventos"] := impressao["eventos"]
    ; Quem decide se a tela fecha e o macro que chamou (politica podeFechar).
    ; Default = fecha sempre, para nao mudar o comportamento dos chamadores
    ; existentes. Quando a politica devolver falso, a tela fica aberta com o
    ; estado que o operador precisa conferir.
    if (podeFechar = "" || (IsObject(podeFechar) && podeFechar(resultado)))
        FecharTelaRemessa(janela, assinaturaAnterior)
    else
        Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: tela mantida aberta; a politica podeFechar recusou.")
    Registrar(Configuracao.NivelRegistroDetalhe, "FFCV: insercao concluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. aceitas=" resultado["aceitas"].Length ", recusadas=" resultado["recusadas"].Length ".")
    RegistrarFimFluxo("Inserir Contas na Remessa FFCV", ((A_TickCount - inicio) & 0xFFFFFFFF), "remessa=" numeroRemessa ", aceitas=" resultado["aceitas"].Length ", recusadas=" resultado["recusadas"].Length)
    return resultado
}
