; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Agenda a execucao e converte suas excecoes no resultado interno.

ExecutarMacro(entrada, parametros) {
    try {
        VerificarParada()
        return entrada.Call(parametros)
    } catch ParadaSolicitada {
        return Map("categoria", Configuracao.CategoriaParado, "resumo", "Execucao parada a pedido")
    } catch as erro {
        return Map(
            "categoria", Configuracao.CategoriaErro,
            "resumo", DescreverErro(erro, "Falha inesperada na execucao do macro")
        )
    }
}

AgendarExecucao(entrada, parametros, manifesto, callbackParada, callbackConclusao) {
    ; O Call do macro e sincrono e segura a thread; chamado direto no callback
    ; do WebView2, o Sleep do macro impediria parar_macro de chegar.
    AtivarAtalhoParada(callbackParada)
    SetTimer(ExecutarMacroAgendado.Bind(
        entrada,
        parametros,
        manifesto,
        callbackParada,
        callbackConclusao
    ), -1)
}

AtivarAtalhoParada(callbackParada) {
    Hotkey(Configuracao.TeclaPararMacro, callbackParada, "On")
}

DesativarAtalhoParada(callbackParada) {
    ; Off cria o atalho desligado se ele ainda nao existe, entao nao lanca
    ; TargetError quando a execucao nao passou por AgendarExecucao.
    Hotkey(Configuracao.TeclaPararMacro, callbackParada, "Off")
}

ExecutarMacroAgendado(entrada, parametros, manifesto, callbackParada, callbackConclusao) {
    ; A thread da macro nao deve ser interrompida no meio de mutacoes de
    ; estado (IniciarExecucao, AdicionarItem, EncerrarExecucao). Critical
    ; fica ativo ate o fim, inclusive em caminho de erro.
    Critical
    try {
        retorno := ""
        try {
            try retorno := ExecutarMacro(entrada, parametros)
            finally DesativarAtalhoParada(callbackParada)
        } catch as erro {
            retorno := Map(
                "categoria", Configuracao.CategoriaErro,
                "resumo", DescreverErro(erro, "Falha inesperada na execucao do macro")
            )
        }

        try {
            resultadoFinal := FinalizarMacro(retorno, manifesto)
        } catch as erroFinalizacao {
            RegistrarDetalheFinalizacao(DescreverErro(
                erroFinalizacao,
                "Falha ao finalizar o resultado do macro"
            ))
            resultadoFinal := Map(
                "categoria", Configuracao.CategoriaErro,
                "resumo", "Falha ao finalizar o resultado do macro",
                "itens", NormalizarItensFinalizacao(ItensAcumulados())["itens"]
            )
        }

        callbackConclusao.Call(resultadoFinal)
    } finally {
        Critical "Off"
    }
}
