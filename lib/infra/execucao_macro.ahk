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
    ; O Call do macro e sincrono e segura a thread; por isso a execucao roda
    ; via SetTimer, e a thread da macro fica interrompivel pelo atalho F3 e
    ; pela mensagem parar_macro. O atalho so fica ativo durante a execucao.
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
    ; A thread da macro e interrompivel pelo atalho de parada e pela
    ; mensagem parar_macro enquanto executa, para que F3 tenha efeito.
    ; Mutacoes de estado da finalizacao ficam sob Critical.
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

        Critical
        try {
            resultadoFinal := ""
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
}
