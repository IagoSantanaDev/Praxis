; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

AbrirConsultaRemessa(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Impressão de relatório: abrindo a consulta (Alt+c c, Enter, f).")
    if !EnviarAtalho(janela, IMPRIMIR_RELATORIO_ATALHO_CONSULTA)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes de abrir a consulta de remessa."
            , "AbrirConsultaRemessa")

    EsperarTelaPronta(() => InStr(WinGetTitle(janela), IMPRIMIR_RELATORIO_TITULO_CONSULTA) != 0
        , janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    if !AguardarImagem(janela, [CaminhoImagemMv("consulta_habilitada")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("A tela de consulta de remessa não mostrou a consulta habilitada."
            , "AbrirConsultaRemessa")

    Registrar(Configuracao.NivelRegistroDetalhe, "Impressão de relatório: consulta pronta em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

InformarRemessaNaConsulta(janela, remessa) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Impressão de relatório: informando " remessa ".")
    if !EscreverTexto(janela, IMPRIMIR_RELATORIO_CAMPO_REMESSA, remessa)
        throw ErroFatal("Não consegui escrever a remessa " remessa " no campo "
            IMPRIMIR_RELATORIO_CAMPO_REMESSA ".", "InformarRemessaNaConsulta")
    if !ClicarEConferir(janela
        , () => ClicarBotao(janela, IMPRIMIR_RELATORIO_BOTAO_CONSULTA)
        , [CaminhoImagemMv("consulta")]
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("A consulta da remessa " remessa " não ficou disponível."
            , "InformarRemessaNaConsulta")

    Registrar(Configuracao.NivelRegistroDetalhe, "Impressão de relatório: " remessa
        " carregada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

AbrirRelatorioDaRemessa(janela) {
    if !ClicarBotao(janela, IMPRIMIR_RELATORIO_BOTAO_RELATORIO)
        throw ErroFatal("Não consegui abrir o relatório de atendimentos da remessa."
            , "AbrirRelatorioDaRemessa")
    return ImprimirRelatorioAtendimentos()
}
