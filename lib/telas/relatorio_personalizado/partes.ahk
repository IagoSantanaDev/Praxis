; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Todo passo é fatal: a tela não abriu, não estabilizou ou o item escolhido não
; é o que o macro pediu interrompe a execução, porque um relatório errado é
; falha silenciosa.

AbrirRelatorioPersonalizado(ffcv, modalAnterior) {
    inicio := A_TickCount
    if !EnviarAtalho(ffcv, RELATORIO_ALTALHO)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes de abrir Relatórios Personalizado.", "AbrirRelatorioPersonalizado")

    Registrar(Configuracao.NivelRegistroEtapa, "Relatorio: abrindo o modal (Alt+E, 2 Enter). modal anterior="
        (modalAnterior ? modalAnterior : "nenhum") ".")

    ; O fluxo abre uma nova instância e não fecha a que o operador deixou
    ; aberta, então o hwnd precisa ser diferente do anterior.
    hwnd := 0
    chegada := () => (hwnd := WinExist(RELATORIO_JANELA_MODAL)) != 0 && hwnd != modalAnterior
    hwnd := EsperarTelaPronta(chegada, RELATORIO_JANELA_MODAL
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "Relatorio: modal aberto em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. hwnd=" hwnd ".")
    return "ahk_id " hwnd
}

SelecionarRelatorio(modal, quantidadeDowns, rotuloRelatorio) {
    inicio := A_TickCount
    ; O `Send` era cru. Sem `EnviarAtalho` não havia `TrazerAFrente`: as teclas
    ; iam para a janela que estivesse na frente, e um modal atrás de outra
    ; janela recebia a seleção **na janela errada** — o `Aguardar` abaixo só
    ; então acusava, depois de esperar `TimeoutControle`, sem nomear a causa.
    ;
    ; Não há retry aqui, e a razão é o `{Down N}` ser **relativo**: ele anda N a
    ; partir de onde o cursor está. Se o MV engolir parte das teclas, cada
    ; reenvio empurra mais e mais. Tornar o reenvio inofensivo exigiria
    ; `{Home}{Down N}`, recomeçando do topo, e **`{Home}` não foi verificado
    ; neste controle**. Os outros quatro que ganharam retry aplicam um valor, e
    ; aplicar o mesmo valor duas vezes é idempotente; navegar duas vezes não
    ; é. O retry fica pendente de `{Home}` ser medido no MV.
    Registrar(Configuracao.NivelRegistroEtapa, "Relatorio: selecionando o item "
        quantidadeDowns " (esperado: " rotuloRelatorio ").")
    if !EnviarAtalho(modal, "{Down " quantidadeDowns "}")
        throw ErroFatal("Não consegui trazer o modal Relatórios Personalizado para frente antes de escolher o relatório.", "SelecionarRelatorio")
    atualizado := Aguardar(() => StrCompare(
        LerTexto(modal, RELATORIO_CAMPO_ROTULO), rotuloRelatorio, "On") = 0
        , Configuracao.TimeoutControleMs, Configuracao.PollControleMs)
    if !atualizado {
        ; `LerTexto` devolve "" quando a leitura falha, não só quando o campo
        ; está vazio: neste ponto a mensagem pode dizer "lido: " sem que o
        ; operador saiba que o texto não foi lido. É só diagnóstico — a
        ; decisão já foi tomada na espera acima, e ela não depende deste valor.
        rotuloLido := LerTexto(modal, RELATORIO_CAMPO_ROTULO)
        throw ErroFatal("O item selecionado não foi atualizado para o relatório pedido no prazo. Esperado: "
            rotuloRelatorio "; lido: " rotuloLido, "SelecionarRelatorio")
    }
    Registrar(Configuracao.NivelRegistroDetalhe, "Relatorio: item selecionado em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms; rotulo lido="
        LerTexto(modal, RELATORIO_CAMPO_ROTULO) ".")
}

ExecutarRelatorio(modal) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Relatorio: acionando Executar.")
    if !ClicarBotao(modal, RELATORIO_BOTAO_EXECUTAR)
        throw ErroFatal("Não consegui acionar Executar no modal Relatórios Personalizado.", "ExecutarRelatorio")
    hwnd := EsperarTelaPronta(() => WinExist(RELATORIO_JANELA_GERADOR) != 0
        , RELATORIO_JANELA_GERADOR, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "Relatorio: gerador aberto em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. hwnd=" hwnd ".")
}

SalvarRelatorioCsv(textoGerador, caminhoCsv) {
    Registrar(Configuracao.NivelRegistroEtapa, "Relatorio: escrevendo o texto e acionando Gerar Arquivo.")
    if !EscreverTexto(RELATORIO_JANELA_GERADOR, RELATORIO_CAMPO_TEXTO, textoGerador)
        throw ErroFatal("Não consegui escrever o texto do relatório na tela do gerador.", "SalvarRelatorioCsv")
    if !ClicarBotao(RELATORIO_JANELA_GERADOR, RELATORIO_BOTAO_GERAR)
        throw ErroFatal("Não consegui acionar Gerar Arquivo na tela do gerador.", "SalvarRelatorioCsv")
    inicioSalvar := A_TickCount
    hwndSalvar := EsperarTelaPronta(() => WinExist(RELATORIO_JANELA_SALVAR) != 0
        , RELATORIO_JANELA_SALVAR, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "Relatorio: janela Salvar como aberta em "
        ((A_TickCount - inicioSalvar) & 0xFFFFFFFF) " ms. hwnd=" hwndSalvar ".")

    ; Medido antes do Salvar: o Windows substitui o arquivo sem confirmar, e
    ; só a hora de escrita prova que o .csv é desta rodada.
    dataAnterior := DataGravacaoPrecisa(caminhoCsv)
    caminhoParaSalvar := CaminhoRelatorioCsvParaSalvar(caminhoCsv)
    Registrar(Configuracao.NivelRegistroEtapa, "Relatorio: salvando o CSV em " caminhoCsv
        " (data anterior=" (dataAnterior = "" ? "nenhuma" : dataAnterior) ").")
    if !EscreverTexto(RELATORIO_JANELA_SALVAR, RELATORIO_CAMPO_CAMINHO, caminhoParaSalvar)
        throw ErroFatal("Não consegui escrever o caminho do .csv na janela Salvar como.", "SalvarRelatorioCsv")
    if !ClicarBotao(RELATORIO_JANELA_SALVAR, RELATORIO_BOTAO_SALVAR)
        throw ErroFatal("Não consegui acionar Salvar na janela Salvar como.", "SalvarRelatorioCsv")
    EsperarTelaPronta(() => WinExist(RELATORIO_JANELA_CONCLUSAO) != 0
        , RELATORIO_JANELA_CONCLUSAO, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    if !ClicarBotao(RELATORIO_JANELA_CONCLUSAO, RELATORIO_BOTAO_OK)
        throw ErroFatal("Não consegui acionar OK na confirmação do EXECUTASQL.EXE.", "SalvarRelatorioCsv")
    inicioGravacao := A_TickCount
    if !Aguardar(() => GravacaoAtualizada(caminhoCsv, dataAnterior), Configuracao.TimeoutControleMs)
        throw ErroFatal("O arquivo " caminhoCsv " não foi gravado.", "SalvarRelatorioCsv")
    Registrar(Configuracao.NivelRegistroDetalhe, "Relatorio: EXECUTASQL confirmou; arquivo atualizado em "
        ((A_TickCount - inicioGravacao) & 0xFFFFFFFF) " ms.")
}

; O fechamento é conferido pelo hwnd desta instância, não pelo critério global:
; com um modal antigo aberto, o critério global nunca fica vazio e o fluxo
; declararia falha tendo fechado o que era dele.
SairDoRelatorioPersonalizado(modal, ffcv, assinaturaAntes) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Relatorio: saindo do modal e devolvendo o FFCV.")
    ; WinExist e nao WinGetID: este lanca "Target window not found" quando a
    ; janela ja foi, e ai a falha do ultimo passo sairia como erro qualquer.
    hwnd := WinExist(modal)
    if !hwnd
        throw ErroFatal("O modal Relatórios Personalizado não está mais na tela.", "SairDoRelatorioPersonalizado")
    janela := "ahk_id " hwnd
    ; Passo 16 do arquivo de fluxo: depois do OK o modal continua aberto, e o
    ; fluxo espera a tela pronta e estavel antes de acionar Sair.
    EsperarTelaPronta(() => WinExist(janela) != 0, janela
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    if !ClicarBotao(janela, RELATORIO_BOTAO_SAIR)
        throw ErroFatal("Não consegui acionar Sair no modal Relatórios Personalizado.", "SairDoRelatorioPersonalizado")
    if !Aguardar(() => !WinExist("ahk_id " hwnd), Configuracao.TimeoutTelaMs)
        throw ErroFatal("O modal Relatórios Personalizado não fechou.", "SairDoRelatorioPersonalizado")
    if !AguardarAssinatura(ffcv, assinaturaAntes, Configuracao.TimeoutTelaMs)
        throw ErroFatal("O FFCV não voltou ao estado anterior.", "SairDoRelatorioPersonalizado")
    Registrar(Configuracao.NivelRegistroDetalhe, "Relatorio: modal fechado e FFCV restaurado em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}