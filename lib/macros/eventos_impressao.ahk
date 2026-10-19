; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Composição dos itens que os macros fazem a partir dos eventos das telas. O
; fluxo de tela devolve o fato e não fala com a interface (1.89); quem decide o
; nível, o rótulo e o texto é o macro. Estas peças existem porque três macros
; compõem os mesmos fatos de impressão e fechamento: escrever cada aviso três
; vezes seria três lugares para errar.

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
; O rotulo vem de quem chamou: a impressao pertence a uma remessa, e o item
; precisa carregar o numero dela para não ficar solto na tela. Sem rotulo, cai
; no rótulo generico da configuracao.
AdicionarItensDeImpressao(eventos, rotulo := "") {
    if (rotulo = "")
        rotulo := Configuracao.TextoImpressaoRotuloItem
    itens := 0
    for evento in eventos {
        if evento["tipo"] != "impressao_andamento_ausente"
            continue
        item := ItemDaImpressao(evento)
        AdicionarItem(item["nivel"], rotulo, item["mensagem"])
        itens += 1
    }
    return itens
}

AdicionarAvisoRemessaJaFechada(eventos, rotulo) {
    for evento in eventos {
        if (evento["tipo"] != "remessa_ja_fechada")
            continue
        AdicionarItem(Configuracao.NivelItemAviso, rotulo
            , Configuracao.TextoRemessaJaFechadaAntesDaTentativa)
        return true
    }
    return false
}