; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

ManifestoMacroFecharEGerarXml() {
    return Map(
        "id", "fechar_e_xml",
        "nome", "Fechar & Gerar XML",
        "categoria", "Faturamento",
        "descricao", "Fecha as remessas informadas no FFCV e gera o XML de cada uma, conforme os checkboxes.",
        "entrada", ExecutarMacroFecharEGerarXml,
        "registro", Map(
            "principal", "Remessa"
        ),
        ; Nenhum dos dois checkboxes decide sozinho o que fazer, mas o macro sem
        ; nenhum dos dois nao tem acao: a guarda do host e a mesma da tela.
        "exige_ao_menos_um", ["fechar_remessa", "gerar_xml"],
        "parametros", [
            ParametroListaNumericaManifesto(
                "remessas", "Remessas", Configuracao.DigitosRemessaMin, "remessa"),
            ParametroDataCondicionalManifesto(
                "data_entrega", "Data de entrega", "so_quando_marcado", "fechar_remessa"),
            ParametroDataCondicionalManifesto(
                "data_vencimento", "Data de vencimento", "so_quando_marcado", "fechar_remessa"),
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
