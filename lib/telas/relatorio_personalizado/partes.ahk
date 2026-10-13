; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Todo passo é fatal: a tela não abriu, não estabilizou ou o item escolhido não
; é o que o macro pediu interrompe a execução, porque um relatório errado é
; falha silenciosa (referência V2: "falha silenciosa — não ignore").

AbrirRelatorioPersonalizado(ffcv, modalAnterior) {
    if !TrazerAFrente(ffcv, Configuracao.TimeoutTela)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes de abrir Relatórios Personalizado.", "AbrirRelatorioPersonalizado")
    Send(RELATORIO_ALTALHO)
    Sleep(Configuracao.AssentamentoTecla)

    ; O fluxo abre uma nova instância e não fecha a que o operador deixou
    ; aberta, então o hwnd precisa ser diferente do anterior.
    hwnd := 0
    chegada := () => (hwnd := WinExist(RELATORIO_JANELA_MODAL)) != 0 && hwnd != modalAnterior
    resultado := EsperarTelaPronta(chegada, RELATORIO_JANELA_MODAL
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    if (resultado["estado"] = "nao_apareceu")
        throw ErroFatal("O modal Relatórios Personalizado não abriu.", "AbrirRelatorioPersonalizado")
    if (resultado["estado"] = "nao_ativou")
        throw ErroFatal("O modal Relatórios Personalizado abriu, mas o Windows recusou o foco.", "AbrirRelatorioPersonalizado")
    if (resultado["estado"] = "nao_estabilizou")
        throw ErroFatal("O modal Relatórios Personalizado apareceu, mas não estabilizou. Hwnd: "
            resultado["hwnd"], "AbrirRelatorioPersonalizado")
    return "ahk_id " resultado["hwnd"]
}

SelecionarRelatorio(modal, quantidadeDowns, rotuloRelatorio) {
    Send("{Down " quantidadeDowns "}")
    atualizado := Aguardar(() => StrCompare(
        LerTexto(modal, RELATORIO_CAMPO_ROTULO), rotuloRelatorio, "On") = 0
        , Configuracao.TimeoutControle, Configuracao.PollControle)
    if !atualizado {
        rotuloLido := LerTexto(modal, RELATORIO_CAMPO_ROTULO)
        throw ErroFatal("O item selecionado não foi atualizado para o relatório pedido no prazo. Esperado: "
            rotuloRelatorio "; lido: " rotuloLido, "SelecionarRelatorio")
    }
}

ExecutarRelatorio(modal) {
    if !ClicarBotao(modal, RELATORIO_BOTAO_EXECUTAR)
        throw ErroFatal("Não consegui acionar Executar no modal Relatórios Personalizado.", "ExecutarRelatorio")
    resultadoJanela := EsperarTelaPronta(() => WinExist(RELATORIO_JANELA_GERADOR) != 0
        , RELATORIO_JANELA_GERADOR, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    if (resultadoJanela["estado"] = "nao_apareceu")
        throw ErroFatal("A tela do gerador (EXECUTASQL.EXE) não apareceu.", "ExecutarRelatorio")
    if (resultadoJanela["estado"] = "nao_ativou")
        throw ErroFatal("A tela do gerador (EXECUTASQL.EXE) apareceu, mas o Windows recusou o foco. Hwnd: "
            resultadoJanela["hwnd"], "ExecutarRelatorio")
    if (resultadoJanela["estado"] = "nao_estabilizou")
        throw ErroFatal("A tela do gerador (EXECUTASQL.EXE) apareceu, mas não estabilizou. Hwnd: "
            resultadoJanela["hwnd"], "ExecutarRelatorio")
}

SalvarRelatorioCsv(textoGerador, caminhoCsv) {
    if !EscreverTexto(RELATORIO_JANELA_GERADOR, RELATORIO_CAMPO_TEXTO, textoGerador)
        throw ErroFatal("Não consegui escrever o texto do relatório na tela do gerador.", "SalvarRelatorioCsv")
    if !ClicarBotao(RELATORIO_JANELA_GERADOR, RELATORIO_BOTAO_GERAR)
        throw ErroFatal("Não consegui acionar Gerar Arquivo na tela do gerador.", "SalvarRelatorioCsv")
    resultadoJanela := EsperarTelaPronta(() => WinExist(RELATORIO_JANELA_SALVAR) != 0
        , RELATORIO_JANELA_SALVAR, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    if (resultadoJanela["estado"] = "nao_apareceu")
        throw ErroFatal("A janela Salvar como não apareceu.", "SalvarRelatorioCsv")
    if (resultadoJanela["estado"] = "nao_ativou")
        throw ErroFatal("A janela Salvar como apareceu, mas o Windows recusou o foco. Hwnd: "
            resultadoJanela["hwnd"], "SalvarRelatorioCsv")
    if (resultadoJanela["estado"] = "nao_estabilizou")
        throw ErroFatal("A janela Salvar como apareceu, mas não estabilizou. Hwnd: "
            resultadoJanela["hwnd"], "SalvarRelatorioCsv")

    ; Medido antes do Salvar: o Windows substitui o arquivo sem confirmar, e
    ; só a data de gravação prova que o .csv é desta rodada.
    dataAnterior := DataGravacaoCsv(caminhoCsv)
    caminhoParaSalvar := CaminhoRelatorioCsvParaSalvar(caminhoCsv)
    if !EscreverTexto(RELATORIO_JANELA_SALVAR, RELATORIO_CAMPO_CAMINHO, caminhoParaSalvar)
        throw ErroFatal("Não consegui escrever o caminho do .csv na janela Salvar como.", "SalvarRelatorioCsv")
    if !ClicarBotao(RELATORIO_JANELA_SALVAR, RELATORIO_BOTAO_SALVAR)
        throw ErroFatal("Não consegui acionar Salvar na janela Salvar como.", "SalvarRelatorioCsv")
    resultadoJanela := EsperarTelaPronta(() => WinExist(RELATORIO_JANELA_CONCLUSAO) != 0
        , RELATORIO_JANELA_CONCLUSAO, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    if (resultadoJanela["estado"] = "nao_apareceu")
        throw ErroFatal("A confirmação de conclusão do EXECUTASQL.EXE não apareceu.", "SalvarRelatorioCsv")
    if (resultadoJanela["estado"] = "nao_ativou")
        throw ErroFatal("A confirmação de conclusão do EXECUTASQL.EXE apareceu, mas o Windows recusou o foco. Hwnd: "
            resultadoJanela["hwnd"], "SalvarRelatorioCsv")
    if (resultadoJanela["estado"] = "nao_estabilizou")
        throw ErroFatal("A confirmação de conclusão do EXECUTASQL.EXE apareceu, mas não estabilizou. Hwnd: "
            resultadoJanela["hwnd"], "SalvarRelatorioCsv")
    if !ClicarBotao(RELATORIO_JANELA_CONCLUSAO, RELATORIO_BOTAO_OK)
        throw ErroFatal("Não consegui acionar OK na confirmação do EXECUTASQL.EXE.", "SalvarRelatorioCsv")
    if !GravacaoConfirmada(caminhoCsv, dataAnterior, Configuracao.TimeoutControle)
        throw ErroFatal("O arquivo " caminhoCsv " não foi gravado.", "SalvarRelatorioCsv")
}

; O fechamento é conferido pelo hwnd desta instância, não pelo critério global:
; com um modal antigo aberto, o critério global nunca fica vazio e o fluxo
; declararia falha tendo fechado o que era dele.
SairDoRelatorioPersonalizado(modal, ffcv, assinaturaAntes) {
    ; WinExist e nao WinGetID: este lanca "Target window not found" quando a
    ; janela ja foi, e ai a falha do ultimo passo sairia como erro qualquer.
    hwnd := WinExist(modal)
    if !hwnd
        throw ErroFatal("O modal Relatórios Personalizado não está mais na tela.", "SairDoRelatorioPersonalizado")
    janela := "ahk_id " hwnd
    ; Passo 16 do arquivo de fluxo: depois do OK o modal continua aberto, e o
    ; fluxo espera a tela pronta e estavel antes de acionar Sair.
    resultado := EsperarTelaPronta(() => WinExist(janela) != 0, janela
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    if (resultado["estado"] != "estabilizou")
        throw ErroFatal("A janela Relatórios Personalizado não ficou pronta antes de acionar Sair: "
            resultado["estado"], "SairDoRelatorioPersonalizado")
    if !ClicarBotao(janela, RELATORIO_BOTAO_SAIR)
        throw ErroFatal("Não consegui acionar Sair no modal Relatórios Personalizado.", "SairDoRelatorioPersonalizado")
    if !Aguardar(() => !WinExist("ahk_id " hwnd), Configuracao.TimeoutTela)
        throw ErroFatal("O modal Relatórios Personalizado não fechou.", "SairDoRelatorioPersonalizado")
    if !AguardarAssinatura(ffcv, assinaturaAntes, Configuracao.TimeoutTela)
        throw ErroFatal("O FFCV não voltou ao estado anterior.", "SairDoRelatorioPersonalizado")
}