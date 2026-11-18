; Dubles dos manifestos de macro para os probes que incluem partida.ahk.
; A partida monta o catalogo com os oito manifestos, e estes probes medem a
; ponte e o encerramento, nao os manifestos, que tem probes proprios.

ManifestoMacroRemessaProtocolo() {
    return Map("id", "remessa_protocolo", "nome", "Remessa por protocolo"
        , "categoria", "Movimentação", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ManifestoMacroUnirRemessas() {
    return Map("id", "unir_remessas", "nome", "Unir remessas"
        , "categoria", "Faturamento", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ManifestoMacroFecharEGerarXml() {
    return Map("id", "fechar_e_xml", "nome", "Fechar & Gerar XML"
        , "categoria", "Faturamento", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ManifestoMacroCancelarEAbrirRemessa() {
    return Map("id", "cancelar_abrir_remessa", "nome", "Cancelar & Abrir Remessa"
        , "categoria", "Faturamento", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ManifestoMacroImprimirRelatorioRemessa() {
    return Map("id", "imprimir_relatorio_remessa", "nome", "Imprimir Relatório da Remessa"
        , "categoria", "Faturamento", "descricao", "duble"
        , "entrada", ExecutarMacroRemessaProtocoloProbe
        , "parametros", [])
}

ExecutarMacroRemessaProtocoloProbe(parametros) {
    return Map("categoria", "", "resumo", "")
}

ManifestoMacroBaixaDocumentos() {
    return Map()
}

ManifestoMacroProtocolacaoDocumentos() {
    return Map()
}
