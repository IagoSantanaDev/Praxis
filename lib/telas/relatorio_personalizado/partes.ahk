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
    Aguardar(() => (hwnd := WinExist(RELATORIO_JANELA_MODAL)) != 0
        && hwnd != modalAnterior, Configuracao.TimeoutTela)
    if (!hwnd || hwnd == modalAnterior)
        throw ErroFatal("O modal Relatórios Personalizado não abriu.", "AbrirRelatorioPersonalizado")

    janela := "ahk_id " hwnd
    if !AguardarTelaEstavel(janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
        throw ErroFatal("O modal Relatórios Personalizado não estabilizou.", "AbrirRelatorioPersonalizado")
    return janela
}

; Depois do OK as janelas do EXECUTASQL fecham e o modal volta a ser a tela da
; frente. A espera aceita o mesmo hwnd ou um novo, e sempre ignora a instância
; que o operador deixou aberta antes da rodada.
EsperarModalVoltar(modalAnterior) {
    hwnd := 0
    Aguardar(() => (hwnd := WinExist(RELATORIO_JANELA_MODAL)) != 0
        && hwnd != modalAnterior, Configuracao.TimeoutTela)
    if !hwnd
        throw ErroFatal("O modal Relatórios Personalizado não voltou depois da confirmação.", "EsperarModalVoltar")
    return "ahk_id " hwnd
}

SelecionarRelatorio(modal, quantidadeDowns, rotuloRelatorio) {
    Send("{Down " quantidadeDowns "}")
    Sleep(Configuracao.AssentamentoTecla)
    if StrCompare(LerTexto(modal, RELATORIO_CAMPO_ROTULO), rotuloRelatorio, "On") != 0
        throw ErroFatal("O item selecionado não é o relatório pedido: " rotuloRelatorio, "SelecionarRelatorio")
}

ExecutarRelatorio(modal) {
    if !ClicarBotao(modal, RELATORIO_BOTAO_EXECUTAR)
        throw ErroFatal("Não consegui acionar Executar no modal Relatórios Personalizado.", "ExecutarRelatorio")
    if !EsperarJanelaRelatorio(RELATORIO_JANELA_GERADOR, Configuracao.TimeoutTela)
        throw ErroFatal("A tela do gerador (EXECUTASQL.EXE) não apareceu.", "ExecutarRelatorio")
}

SalvarRelatorioCsv(textoGerador, caminhoCsv) {
    if !EscreverTexto(RELATORIO_JANELA_GERADOR, RELATORIO_CAMPO_TEXTO, textoGerador)
        throw ErroFatal("Não consegui escrever o texto do relatório na tela do gerador.", "SalvarRelatorioCsv")
    if !ClicarBotao(RELATORIO_JANELA_GERADOR, RELATORIO_BOTAO_GERAR)
        throw ErroFatal("Não consegui acionar Gerar Arquivo na tela do gerador.", "SalvarRelatorioCsv")
    if !EsperarJanelaRelatorio(RELATORIO_JANELA_SALVAR, Configuracao.TimeoutTela)
        throw ErroFatal("A janela Salvar como não apareceu.", "SalvarRelatorioCsv")

    ; Medido antes do Salvar: o Windows substitui o arquivo sem confirmar, e
    ; só a data de gravação prova que o .csv é desta rodada.
    dataAnterior := DataGravacaoCsv(caminhoCsv)
    if !EscreverTexto(RELATORIO_JANELA_SALVAR, RELATORIO_CAMPO_CAMINHO, caminhoCsv)
        throw ErroFatal("Não consegui escrever o caminho do .csv na janela Salvar como.", "SalvarRelatorioCsv")
    if !ClicarBotao(RELATORIO_JANELA_SALVAR, RELATORIO_BOTAO_SALVAR)
        throw ErroFatal("Não consegui acionar Salvar na janela Salvar como.", "SalvarRelatorioCsv")
    if !EsperarJanelaRelatorio(RELATORIO_JANELA_CONCLUSAO, Configuracao.TimeoutTela)
        throw ErroFatal("A confirmação de conclusão do EXECUTASQL.EXE não apareceu.", "SalvarRelatorioCsv")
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
    if !ClicarBotao(modal, RELATORIO_BOTAO_SAIR)
        throw ErroFatal("Não consegui acionar Sair no modal Relatórios Personalizado.", "SairDoRelatorioPersonalizado")
    if !Aguardar(() => !WinExist("ahk_id " hwnd), Configuracao.TimeoutTela)
        throw ErroFatal("O modal Relatórios Personalizado não fechou.", "SairDoRelatorioPersonalizado")
    if !AguardarAssinatura(ffcv, assinaturaAntes, Configuracao.TimeoutTela)
        throw ErroFatal("O FFCV não voltou ao estado anterior.", "SairDoRelatorioPersonalizado")
}