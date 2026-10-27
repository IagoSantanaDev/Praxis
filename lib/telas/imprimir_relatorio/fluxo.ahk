; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Consulta uma remessa, imprime o relatório de atendimentos e fecha a tela
; própria, mantendo o módulo FFCV aberto.

ConsultarEImprimirRelatorioDaRemessa(remessa) {
    if !RemessaValida(remessa)
        throw ValueError("Remessa inválida: use somente dígitos e no mínimo "
            Configuracao.DigitosRemessaMin " dígitos (recebido: "
            DescreverValorRecusado(remessa) ")", "ConsultarEImprimirRelatorioDaRemessa", remessa)

    inicio := A_TickCount
    RegistrarInicioFluxo("Imprimir Relatório da Remessa", "remessa=" remessa)
    janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])

    AbrirConsultaRemessa(janela)
    InformarRemessaNaConsulta(janela, remessa)
    resultado := AbrirRelatorioDaRemessa(janela)
    EsperarTelaVoltar(janela, IMPRESSAO_JANELA_RELATORIO
        , () => InStr(WinGetTitle(janela), IMPRIMIR_RELATORIO_TITULO_CONSULTA) != 0
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    FecharTelaDoMv(janela, IMPRIMIR_RELATORIO_BOTAO_SAIR, assinaturaAntes
        , IMPRIMIR_RELATORIO_TITULO_CONSULTA, "ConsultarEImprimirRelatorioDaRemessa")

    confirmado := resultado["confirmada"]
    Registrar(Configuracao.NivelRegistroDetalhe, "Impressão de relatório: "
        (confirmado ? "confirmado" : "não confirmado") " para " remessa ".")
    RegistrarFimFluxo("Imprimir Relatório da Remessa"
        , ((A_TickCount - inicio) & 0xFFFFFFFF)
        , "remessa=" remessa ", confirmado=" (confirmado ? "sim" : "nao"))
    return resultado
}
