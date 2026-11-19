; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxos de tela da Monitoração de Faturamento - TISS.
; GerarXmlTiss consulta e grava o XML; ConsultarCancelarXmlTiss consulta e
; opcionalmente cancela o XML, devolvendo os dados da remessa.
;
; O número da remessa é do macro, e é também o nome do arquivo: quem chama já
; conhece o número, e é o único que pode dizer qual remessa é esta.
;
; Cada fluxo abre a tela TISS e a fecha no fim, devolvendo o FFCV ao estado em
; que o pegou. Consulta sem registros é resultado parcial, não falha.

GerarXmlTiss(remessa) {
    inicio := A_TickCount
    RegistrarInicioFluxo("Gerar XML TISS", "remessa=" remessa)
    ; O nome da variavel nao pode ser o da funcao: em AutoHotkey v2 os nomes nao
    ; diferenciam caixa, e a variavel local esconderia CaminhoXml.
    caminho := CaminhoXml(remessa)
    PrepararPastaXml()

    janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])

    AbrirTelaTiss(janela)
    InformarRemessaTiss(janela, remessa)
    estadoConsulta := ConsultarRemessa(janela)
    if (estadoConsulta = "sem_registros")
        return EncerrarXmlTissSemRegistros(janela, assinaturaAntes, remessa, inicio)

    resultadoPainel := AbrirPainelXml(janela)
    painel := resultadoPainel["janela"]

    ; Medido antes de o MV gravar: o Windows substitui o arquivo sem perguntar, e
    ; só a hora de escrita separa o .xml desta rodada do que sobrou da anterior.
    dataAnterior := DataGravacaoPrecisa(caminho)
    GravarXml(painel, caminho)
    TratarPopupDoXml(painel)
    ConfirmarGravacaoDoXml(caminho, dataAnterior)
    if resultadoPainel["erro_mv"]
        RegistrarFato("tiss_log_erro", Map("remessa", remessa, "caminho", caminho))
    if (resultadoPainel["regerar_lotes"].Length > 0)
        RegistrarFato("tiss_regerar_lotes", Map("remessa", remessa, "caminho", caminho
            , "quantidade", resultadoPainel["regerar_lotes"].Length))
    VoltarDoPainelXml(painel)
    SairDaTelaTiss(janela, assinaturaAntes)
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: XML da remessa " remessa " concluido em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. caminho=" caminho ".")
    RegistrarFimFluxo("Gerar XML TISS", ((A_TickCount - inicio) & 0xFFFFFFFF), "remessa=" remessa ", caminho=" caminho)
    return caminho
}

ConsultarCancelarXmlTiss(remessa, cancelarXml := true) {
    if !RemessaValida(remessa)
        throw ValueError("Remessa inválida para consultar o TISS."
            , "ConsultarCancelarXmlTiss", remessa)
    if !(cancelarXml is Integer) || !(cancelarXml = 0 || cancelarXml = 1)
        throw ValueError("A opção cancelarXml deve ser booleana."
            , "ConsultarCancelarXmlTiss", cancelarXml)

    inicio := A_TickCount
    fimRegistrado := false
    RegistrarInicioFluxo("Consultar Remessa TISS"
        , "remessa=" remessa ", cancelar_xml=" (cancelarXml ? "sim" : "nao"))
    try {
        janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
            , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
        assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
        AbrirTelaTiss(janela)

        try {
            InformarRemessaTiss(janela, remessa)
            estadoConsulta := ConsultarRemessa(janela)
            if !(estadoConsulta = "com_registros" || estadoConsulta = "sem_registros")
                throw ErroFatal("A consulta TISS retornou um estado desconhecido para a remessa "
                    remessa ".", "ConsultarCancelarXmlTiss", estadoConsulta)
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
        } finally {
            SairDaTelaTiss(janela, assinaturaAntes)
        }

        RegistrarFimFluxo("Consultar Remessa TISS"
            , (A_TickCount - inicio) & 0xFFFFFFFF
            , "remessa=" remessa ", estado=" resultado["estado_consulta"]
                ", cancelamento=" resultado["cancelamento"])
        fimRegistrado := true
        return resultado
    } finally {
        if !fimRegistrado
            RegistrarFimFluxo("Consultar Remessa TISS"
                , (A_TickCount - inicio) & 0xFFFFFFFF
                , "remessa=" remessa ", execução interrompida")
    }
}
