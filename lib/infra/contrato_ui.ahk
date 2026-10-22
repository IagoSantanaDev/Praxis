; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Despacho puro do contrato com a interface: dado o envelope, o estado e o
; catalogo, decide respostas e uma acao opcional, sem consultar nem alterar
; estado global. Entrada de mensagens fica em recepcao_ui.ahk; aplicacao da
; acao, em aplicacao_ui.ahk.

; Decide respostas e acao sem consultar ou alterar estado global.
ProcessarMensagemUI(dados, estado, catalogo) {
    if !(dados is Map)
        return Map("respostas", [FormarRegistro(Configuracao.NivelRegistroErro, "Mensagem da interface sem envelope valido")])

    ; Map sem a chave lanca em v2; ausencia de tipo e defeito de contrato e
    ; precisa virar recusa, nao excecao.
    if !dados.Has("tipo")
        return Map("respostas", [FormarRegistro(Configuracao.NivelRegistroErro, 'Mensagem sem a chave "tipo"')])

    tipo := dados["tipo"]
    if tipo = Configuracao.MensagemExecutarMacro
        return ProcessarExecutarMacro(dados, estado, catalogo)
    if tipo = Configuracao.MensagemPararMacro
        return Map("respostas", [], "acao", Map("tipo", "parar"))
    ; Comandos de janela nao alteram estado de execucao e nao tem envelope de
    ; retorno: o efeito e a propria janela do Windows.
    if tipo = Configuracao.MensagemArrastarJanela
        return Map("respostas", [], "acao", Map("tipo", "arrastar"))
    if tipo = Configuracao.MensagemMinimizarJanela
        return Map("respostas", [], "acao", Map("tipo", "minimizar"))
    if tipo = Configuracao.MensagemFecharJanela
        return Map("respostas", [], "acao", Map("tipo", "fechar"))
    return Map("respostas", [FormarRegistro(Configuracao.NivelRegistroErro, "Mensagem fora do contrato: " tipo)])
}

ProcessarExecutarMacro(dados, estado, catalogo) {
    if (estado = Configuracao.EstadoRodando || estado = Configuracao.EstadoParando)
        return Map("respostas", [
            FormarRegistro(Configuracao.NivelRegistroErro, TextoExecucaoEmAndamento()),
            FormarEstado(estado)
        ])

    macroId := dados.Has("macro_id") ? dados["macro_id"] : ""
    parametros := dados.Has("parametros") ? dados["parametros"] : Map()
    if Type(macroId) != "String" || !(parametros is Map)
        return RecusarExecucao("Pedido de execucao invalido")
    if !catalogo.Has(macroId)
        return RecusarExecucao("Macro desconhecido no catalogo: " macroId)

    try entrada := PrepararEntradaValidadaMacro(catalogo[macroId], parametros)
    catch as erro
        return RecusarExecucao(erro.Message)

    return Map(
        "respostas", [],
        "acao", Map(
            "tipo", "executar",
            "macro_id", macroId,
            "entrada", entrada,
            "manifesto", catalogo[macroId],
            "parametros", parametros
        )
    )
}

TextoExecucaoEmAndamento() {
    return "Ja existe uma execucao em andamento"
}

RecusarExecucao(mensagem) {
    ; A UI trava no clique em executar_macro e so destrava com fim + estado,
    ; porque postMessage nao devolve nada nos dois sentidos.
    return Map("respostas", [
        FormarFim(Configuracao.CategoriaErro, mensagem, []),
        FormarEstado(Configuracao.EstadoOciosa)
    ])
}
