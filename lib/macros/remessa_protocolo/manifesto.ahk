; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; O formulario deste macro tem quatro relacoes entre campos, todas declaradas
; aqui: o par de datas, o desligamento do Imprimir por data, a forca do Imprimir
; pelo checkbox e o desligamento de Remessa e Competencia pelo mesmo checkbox.
; Quem aplica e a tela (lib/ui/index.html), e quem valida alem do formulario e o
; proprio AutoHotkey, em ValidarManifestoMacro.

ManifestoMacroRemessaProtocolo() {
    return Map(
        "id", "remessa_protocolo",
        "nome", "Remessa por protocolo",
        "categoria", "Movimentação",
        "descricao", "Dá baixa nas contas dos protocolos informados, monta a remessa no FFCV pelo convênio predominante e, com data de entrega, fecha a remessa e gera o XML.",
        "entrada", ExecutarMacroRemessaProtocolo,
        "registro", Map(
            "cabeçalho", "Remessa | Protocolo | Descrição"
        ),
        "parametros", [
            Map(
                "id", "protocolos",
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Protocolos",
                "dica", "Mínimo 7 dígitos por protocolo; separe por vírgula.",
                "obrigatorio", true
            ),
            Map(
                "id", "tipo",
                "tipo", Configuracao.TipoParametroSelect,
                "rotulo", "Tipo de conta",
                "obrigatorio", true,
                "opcoes", ["Ambulatório", "Emergência", "Internamento"]
            ),
            Map(
                "id", "remessa",
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Remessa existente",
                "dica", "Mínimo 6 dígitos. Vazio cria uma remessa nova.",
                "obrigatorio", false,
                "desligado_quando", ["uma_por_protocolo"]
            ),
            Map(
                "id", "competencia",
                "tipo", Configuracao.TipoParametroData,
                "rotulo", "Competência",
                "dica", "mm/aaaa.",
                "obrigatorio", false,
                "desligado_quando", ["uma_por_protocolo"]
            ),
            Map(
                "id", "data_entrega",
                "tipo", Configuracao.TipoParametroData,
                "rotulo", "Data de entrega",
                "dica", "dd/mm/aaaa.",
                "obrigatorio", false,
                "exige_quando", ["data_vencimento"]
            ),
            Map(
                "id", "data_vencimento", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroData,
                "rotulo", "Data de vencimento",
                "dica", "dd/mm/aaaa.",
                "obrigatorio", false,
                "exige_quando", ["data_entrega"]
            ),
            Map(
                "id", "imprimir",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Imprimir",
                "obrigatorio", false,
                "padrao", 0,
                ; O mesmo campo e desligado por data e forcado pelo checkbox. O
                ; conflito e resolvido pela ordem de aplicacao: forcado vence.
                "desligado_quando", ["data_entrega", "data_vencimento"],
                "ligado_quando", "uma_por_protocolo"
            ),
            Map(
                "id", "uma_por_protocolo", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Um protocolo = uma remessa",
                "obrigatorio", false,
                "padrao", 0
            )
        ]
    )
}