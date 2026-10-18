; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Composição dos itens que os macros fazem a partir dos eventos das telas. O
; fluxo de tela devolve o fato e não fala com a interface (1.89); quem decide o
; nível, o rótulo e o texto é o macro. Estas peças existem porque três macros
; recebem o mesmo evento da tela de impressão e mostram a mesma frase: escrevê-la
; três vezes seria três lugares para errar.

ItemDaImpressao(evento) {
    if evento["tipo"] != "impressao_andamento_ausente"
        throw ValueError("Evento de impressão fora do contrato", "ItemDaImpressao", evento["tipo"])

    return Map(
        "nivel", Configuracao.NivelItemAviso,
        "rotulo", Configuracao.TextoImpressaoRotuloItem,
        "mensagem", StrReplace(Configuracao.TextoImpressaoAndamentoNaoApareceu
            , "{timeout}", evento["timeoutSegundos"])
    )
}

; Devolve o número de itens que entrou. Um evento que o macro não reconhece não
; vira item nem erro: o macro decidiu calar sobre ele, que é o que a regra
; permite.
AdicionarItensDeImpressao(eventos) {
    itens := 0
    for evento in eventos {
        if evento["tipo"] != "impressao_andamento_ausente"
            continue
        item := ItemDaImpressao(evento)
        AdicionarItem(item["nivel"], item["rotulo"], item["mensagem"])
        itens += 1
    }
    return itens
}