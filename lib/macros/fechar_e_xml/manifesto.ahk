; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

ManifestoMacroFecharEGerarXml() {
    return Map(
        "id", "fechar_e_xml",
        "nome", "Fechar & Gerar XML",
        "categoria", "Faturamento",
        "descricao", "Fecha as remessas informadas no FFCV e gera o XML de cada uma, conforme os checkboxes.",
        "entrada", ExecutarMacroFecharEGerarXml,
        "parametros", [
            Map(
                "id", "remessas",
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Remessas",
                "dica", "Mínimo " Configuracao.DigitosRemessaMin " dígitos por remessa; separe por vírgula.",
                "obrigatorio", true
            ),
            Map(
                "id", "data_entrega", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroData,
                "rotulo", "Data de entrega",
                "dica", "dd/mm/aaaa.",
                "obrigatorio", false,
                "so_quando_marcado", "fechar_remessa"
            ),
            Map(
                "id", "data_vencimento", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroData,
                "rotulo", "Data de vencimento",
                "dica", "dd/mm/aaaa.",
                "obrigatorio", false,
                "so_quando_marcado", "fechar_remessa"
            ),
            Map(
                "id", "fechar_remessa",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Fechar Remessa",
                "obrigatorio", false,
                "padrao", 1
            ),
            Map(
                "id", "gerar_xml",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Gerar XML",
                "obrigatorio", false,
                "padrao", 1
            )
        ]
    )
}
