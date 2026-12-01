; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; O formulario deste macro tem quatro relacoes entre campos, todas declaradas
; aqui: o par de datas, a forca do Imprimir por qualquer um dos regentes
; (checkboxes ou datas), o desligamento de Remessa e Competencia pelos checkboxes
; e a hierarquia entre os dois checkboxes: marcar "Uma conta" trava "Um protocolo".
; Quem aplica e a tela (lib/ui/index.html), e quem valida alem do formulario e o
; proprio AutoHotkey, em ValidarManifestoMacro.

ManifestoMacroRemessaProtocolo() {
    return Map(
        "id", "remessa_protocolo",
        "nome", "Remessa por Protocolo",
        "categoria", "Faturamento",
        "descricao", "Baixar as contas dos protocolos, montar a remessa no FFCV e, com data de entrega, fecha a remessa e gera o XML.",
        "entrada", ExecutarMacroRemessaProtocolo,
        "registro", Map(
            "cabeçalho", "Remessa | Protocolo | Descrição",
            "principal", "Remessa"
        ),
        "parametros", [
            ParametroListaNumericaManifesto(
                "protocolos", "Protocolos", Configuracao.DigitosProtocoloMin, "protocolo"),
            Map(
                "id", "tipo",
                "tipo", Configuracao.TipoParametroSelect,
                "rotulo", "Tipo de conta",
                "obrigatorio", true,
                "opcoes", ["Ambulatório", "Emergência", "Internamento"]
            ),
            Map(
                "id", "remessa", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Remessa existente",
                "dica", "Vazio cria uma remessa nova.",
                "obrigatorio", false,
                "desligado_quando", ["uma_por_protocolo", "uma_por_conta"]
            ),
            Map(
                "id", "competencia", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroMes,
                "rotulo", "Competência",
                "dica", "mm/aaaa.",
                "obrigatorio", false,
                "desligado_quando", ["uma_por_protocolo", "uma_por_conta"]
            ),
            ParametroDataCondicionalManifesto(
                "data_entrega", "Data de entrega", "exige_quando", ["data_vencimento"]),
            ParametroDataCondicionalManifesto(
                "data_vencimento", "Data de vencimento", "exige_quando", ["data_entrega"]),
            Map(
                "id", "imprimir",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Imprimir relatório de remessa",
                "obrigatorio", false,
                "padrao", 1,
                ; Qualquer um dos regentes marca e trava o Imprimir: com uma
                ; remessa por protocolo ou por conta o relatorio acompanha a
                ; remessa, e com data a remessa vai ser fechada.
                "ligado_quando", ["uma_por_protocolo", "uma_por_conta", "data_entrega", "data_vencimento"]
            ),
            Map(
                "id", "uma_por_protocolo",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Um protocolo = uma remessa",
                "obrigatorio", false,
                "padrao", 0,
                ; Marcar "Uma conta" trava este checkbox ligado: a unidade da
                ; remessa passa a ser a conta, e o macro da precedencia a ela.
                "ligado_quando", ["uma_por_conta"]
            ),
            Map(
                "id", "uma_por_conta",
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Uma conta = uma remessa",
                "obrigatorio", false,
                "padrao", 0
            )
        ]
    )
}

; Os três pares levam `mesma_linha` nos **dois** campos: a tela só monta a
; linha de duas colunas quando encontra dois seguidos marcados, e um par com a
; chave só de um lado renderiza os dois em linhas separadas. Os tres checkbox
; não usam a chave porque a tela agrupa checkbox por conta própria.
