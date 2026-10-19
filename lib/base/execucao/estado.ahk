; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
estado_execucao := Map(
    "estado", Configuracao.EstadoOciosa,
    "macro_id", "",
    "itens", [],
    "notificador_estado", ""
)

EstadoAtual() {
    global estado_execucao
    return estado_execucao["estado"]
}

MacroAtual() {
    global estado_execucao
    return estado_execucao["macro_id"]
}

DefinirNotificadorEstado(funcao) {
    global estado_execucao
    estado_execucao["notificador_estado"] := funcao
}

NotificarMudancaEstado() {
    global estado_execucao

    notificador := estado_execucao["notificador_estado"]
    if IsObject(notificador)
        notificador(estado_execucao["estado"])
}

IniciarExecucao(id) {
    global estado_execucao

    estado := estado_execucao["estado"]
    if (estado = Configuracao.EstadoRodando || estado = Configuracao.EstadoParando)
        return false

    estado_execucao["itens"] := []
    estado_execucao["macro_id"] := id
    estado_execucao["estado"] := Configuracao.EstadoRodando
    ; O diario mora em outro modulo, incluido depois deste no carregamento.
    ; A chamada e dinamica para nao acusar nome nao resolvido no #Warn.
    nomeDiario := "ZerarDiario"
    try
        %nomeDiario%()
    catch
        ; Modulo de diario ausente: nao ha diario a zerar.
    NotificarMudancaEstado()
    return true
}

MarcarParando() {
    global estado_execucao

    if (estado_execucao["estado"] != Configuracao.EstadoRodando)
        return false

    estado_execucao["estado"] := Configuracao.EstadoParando
    NotificarMudancaEstado()
    return true
}

AdicionarItem(nivel, rotulo, mensagem) {
    global estado_execucao

    estado := estado_execucao["estado"]
    if (estado != Configuracao.EstadoRodando && estado != Configuracao.EstadoParando)
        throw ValueError("Execucao nao esta ativa", "AdicionarItem", estado)

    if (nivel != Configuracao.NivelItemInformativo
        && nivel != Configuracao.NivelItemAviso
        && nivel != Configuracao.NivelItemExigeAcao)
        throw ValueError("Nivel de item invalido", "AdicionarItem", nivel)

    estado_execucao["itens"].Push(Map(
        "nivel", nivel,
        "rotulo", rotulo,
        "mensagem", mensagem
    ))
}

ItensAcumulados() {
    global estado_execucao

    itens := []
    for item in estado_execucao["itens"]
        itens.Push(item.Clone())
    return itens
}

EncerrarExecucao(estadoFinal) {
    global estado_execucao

    if (estadoFinal != Configuracao.EstadoOciosa
        && estadoFinal != Configuracao.EstadoParado
        && estadoFinal != Configuracao.EstadoErro)
        throw ValueError("Estado final invalido", "EncerrarExecucao", estadoFinal)

    estado := estado_execucao["estado"]
    if (estado != Configuracao.EstadoRodando && estado != Configuracao.EstadoParando)
        throw ValueError("Execucao nao esta ativa", "EncerrarExecucao", estado)

    estado_execucao["estado"] := estadoFinal
    estado_execucao["macro_id"] := ""
    NotificarMudancaEstado()
}
