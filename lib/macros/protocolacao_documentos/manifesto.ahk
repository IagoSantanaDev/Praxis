; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ManifestoMacroProtocolacaoDocumentos() {
    return Map(
        "id", "protocolacao_documentos",
        "nome", "Protocolação de Documentos",
        "categoria", "Movimentação",
        "descricao", "Gera o relatório de contas no FFCV e envia ao protocolo as contas do MOV DOC das remessas informadas.",
        "entrada", ExecutarMacroProtocolacaoDocumentos,
        "registro", Map(
            "cabeçalho", "Protocolo | Remessa | Descrição",
            "principal", "Protocolo"
        ),
        "parametros", [
            ParametroListaNumericaManifesto(
                "remessas", "Remessas", Configuracao.DigitosRemessaMin, "remessa"),
            Map(
                "id", "setor_atual", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Setor atual",
                "dica", "Ex: 34",
                "obrigatorio", true
            ),
            Map(
                "id", "setor_envio", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Setor de envio",
                "dica", "Ex: 356",
                "obrigatorio", true
            ),
            Map(
                "id", "tipo",
                "tipo", Configuracao.TipoParametroSelect,
                "rotulo", "Tipo",
                "obrigatorio", true,
                "opcoes", ["Ambulatorial", "Hospitalar"]
            ),
            Map(
                "id", "quantidade_copias",
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Quantidade de cópias",
                "dica", "Vazio imprime duas cópias",
                "obrigatorio", false,
                "so_quando_marcado", "imprimir"
            ),
            Map(
                "id", "imprimir",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Imprimir registro de envio",
                "obrigatorio", false,
                "padrao", 1,
                ; Uma remessa por protocolo e um registro de envio por remessa: o
                ; campo fica marcado e travado, porque desmarcar aqui trocaria o
                ; que o operador pediu no checkbox de cima.
                "ligado_quando", ["uma_remessa_um_protocolo"]
            ),
            Map(
                "id", "uma_remessa_um_protocolo",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Uma remessa = um protocolo",
                "obrigatorio", false,
                "padrao", 0
            )
        ]
    )
}