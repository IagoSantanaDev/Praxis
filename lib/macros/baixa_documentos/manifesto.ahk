; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
ManifestoMacroBaixaDocumentos() {
    return Map(
        "id", "baixa_documentos",
        "nome", "Baixa de documentos",
        "categoria", "Movimentação",
        "descricao", "Marca como Recebidas as contas pendentes dos protocolos informados no MOV DOC.",
        "entrada", ExecutarMacroBaixaDocumentos,
        "parametros", [
            Map(
                "id", "protocolos",
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Protocolos",
                "dica", "Mínimo " Configuracao.DigitosProtocoloMin " dígitos por protocolo; separe por vírgula.",
                "obrigatorio", true
            )
        ]
    )
}
