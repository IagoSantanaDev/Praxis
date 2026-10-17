; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; O formulario deste macro tem uma relacao por valor de select, a primeira do
; contrato: o convenio so vale — e so e obrigatorio — quando o tipo de conta e
; o Internamento, porque o relatorio do FFCV desse tipo nao tem coluna de
; convenio (1.37). Quem aplica e a tela (lib/ui/index.html) e quem valida alem
; do formulario e o proprio AutoHotkey, em ValidarManifestoMacro.

ManifestoMacroUnirRemessas() {
    return Map(
        "id", "unir_remessas",
        "nome", "Unir remessas",
        "categoria", "Faturamento",
        "descricao", "Desvincular as contas das remessas, montar uma remessa única com todas, fechá com as datas e gerar o XML.",
        "entrada", ExecutarMacroUnirRemessas,
        "registro", Map(
            "cabeçalho", "Remessa | Origem | Descrição"
        ),
        "parametros", [
            Map(
                "id", "remessas",
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Remessas de origem",
                "dica", "Mínimo " Configuracao.DigitosRemessaMin " dígitos por remessa; separe por vírgula.",
                "obrigatorio", true
            ),
            Map(
                "id", "tipo", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroSelect,
                "rotulo", "Tipo de conta",
                "obrigatorio", true,
                "opcoes", ["Ambulatório", "Emergência", "Internamento"]
            ),
            Map(
                "id", "competencia", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroMes,
                "rotulo", "Competência",
                "dica", "mm/aaaa.",
                "obrigatorio", true
            ),
            Map(
                "id", "remessa", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Remessa de destino",
                "dica", "Vazio cria uma remessa nova.",
                "obrigatorio", false
            ),
            Map(
                "id", "convenio", "mesma_linha", true,
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Convênio",
                "dica", "Ex: 930. Só vale para Internamento.",
                "obrigatorio", false,
                "so_quando_valor", "tipo:Internamento",
                "obrigatorio_quando_valor", "tipo:Internamento"
            ),
            Map(
                "id", "data_entrega", "mesma_linha", true,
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
            )
        ]
    )
}

; O par de datas leva `mesma_linha` nos **dois** campos: a tela so monta a
; linha de duas colunas quando encontra dois seguidos marcados, e um par com a
; chave so de um lado renderiza os dois em linhas separadas.
;
; O campo do convenio nao usa checkbox `imprimir`: o macro imprime sempre, e o
; roteiro (Para macro de unir remessa.txt:15) diz "sempre imprimindo e sempre
; sem competencia".
