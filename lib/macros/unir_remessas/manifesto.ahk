; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; O formulario deste macro tem uma relacao por valor de select, a primeira do
; contrato: o convenio so vale — e so e obrigatorio — quando o tipo de conta e
; o Internamento, porque o relatorio do FFCV desse tipo nao tem coluna de
; convenio. Quem aplica e a tela (lib/ui/index.html) e quem valida alem
; do formulario e o proprio AutoHotkey, em ValidarManifestoMacro.

ManifestoMacroUnirRemessas() {
    return Map(
        "id", "unir_remessas",
        "nome", "Unir Remessas",
        "categoria", "Faturamento",
        "descricao", "Desvincular as contas das remessas, montar uma remessa única com todas, fechá com as datas e gerar o XML.",
        "entrada", ExecutarMacroUnirRemessas,
        "registro", Map(
            "cabeçalho", "Atual | Origem | Descrição",
            "principal", "Remessa"
        ),
        "parametros", [
            Map(
                "id", "remessas",
                "tipo", Configuracao.TipoParametroNumeros,
                "rotulo", "Remessas de origem",
                "dica", "Mínimo " Configuracao.DigitosRemessaMin " dígitos por remessa; separe por vírgula.",
                "obrigatorio", true,
                "desligado_quando", ["usar_arquivo"]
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
            ParametroDataCondicionalManifesto(
                "data_entrega", "Data de entrega", "exige_quando", ["data_vencimento"]),
            ParametroDataCondicionalManifesto(
                "data_vencimento", "Data de vencimento", "exige_quando", ["data_entrega"]),
            Map(
                "id", "usar_arquivo", "mesma_linha", false,
                "tipo", Configuracao.TipoParametroCheckbox,
                "rotulo", "Usar arquivo de contas já gerado",
                "dica", "Pula gerar o relatório e a desvinculação; desvincular e apagar na mão.",
                "obrigatorio", false,
                "padrao", 0
            )
        ]
    )
}

; "Remessas de origem" nao leva `mesma_linha`: o campo fica sozinho na linha,
; sem dividir a linha com "Tipo de conta".
;
; Os pares de datas levam `mesma_linha` nos **dois** campos: a tela so monta a
; linha de duas colunas quando encontra dois seguidos marcados, e um par com a
; chave so de um lado renderiza os dois em linhas separadas.
;
; O campo do convenio nao usa checkbox `imprimir`: o macro imprime sempre, e o
; roteiro (Para macro de unir remessa.txt:15) diz "sempre imprimindo e sempre
; sem competencia".
