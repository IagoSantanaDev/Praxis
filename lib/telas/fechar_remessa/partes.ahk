; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Passos do roteiro de fechamento de remessa: abrir a tela, configurar, confirmar
; a entrega, esperar o MV concluir e imprimir o relatório. Todo passo é fatal —
; uma data errada, uma remessa errada ou um fechamento que não conclui deixam
; a remessa em estado intermediário sem qualquer sinal na tela.

; Esta tela tem duas entradas e o caminho comum começa aqui. Quando outro fluxo
; abriu a tela, quem chama garante que ela está aberta: o fluxo não navega e só
; espera que o FFCV apresente o título.
GarantirJanelaFechamento() {
    janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    EsperarTelaPronta(() => InStr(WinGetTitle(janela), FECHAMENTO_TITULO)
        , janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    return janela
}

; No MV a troca de tela acontece no mesmo HWND: o que muda é o título e a
; contagem de controles, não a existência da janela.
AbrirTelaFechamento(janela) {
    controlesAntes := WinGetControlsHwnd(janela).Length
    if !EnviarAtalho(janela, FECHAMENTO_ATALHO)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes do Alt+l e.", "AbrirTelaFechamento")
    chegada := () => InStr(WinGetTitle(janela), FECHAMENTO_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    return EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
}

InformarRemessa(janela, remessa) {
    if !EscreverTexto(janela, FECHAMENTO_CAMPO_REMESSA_ABERTA, remessa)
        throw ErroFatal("Não consegui escrever a remessa " remessa " na tela de fechamento.", "InformarRemessa")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar a remessa " remessa " com Enter.", "InformarRemessa")
}

; A tela que outro fluxo abriu vem com a remessa preenchida, e o número é lido
; do campo em vez de escrito: quem abriu já o conhece.
CopiarRemessaExistente(janela) {
    remessa := Trim(LerTexto(janela, FECHAMENTO_CAMPO_REMESSA_EXISTENTE))
    if !RemessaValida(remessa)
        throw ErroFatal("Não consegui ler a remessa que veio preenchida na tela de fechamento. Lido: "
            remessa, "CopiarRemessaExistente")
    return remessa
}

; As duas datas vão no mesmo ClassNN: depois do Enter o MV avança e o campo de
; vencimento volta a ser Edit1. Cada escrita se prova pela releitura que
; EscreverTexto faz do mesmo campo que acabou de ser escrito.
InformarDatas(janela, dataEntrega, dataVencimento) {
    if !EscreverTexto(janela, FECHAMENTO_CAMPO_DATA, dataEntrega)
        throw ErroFatal("Não consegui escrever a data de entrega " dataEntrega
            " na tela de fechamento.", "InformarDatas")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar a data de entrega com Enter.", "InformarDatas")
    if !EscreverTexto(janela, FECHAMENTO_CAMPO_DATA, dataVencimento)
        throw ErroFatal("Não consegui escrever a data de vencimento " dataVencimento
            " na tela de fechamento.", "InformarDatas")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar a data de vencimento com Enter.", "InformarDatas")
}

; "Fechar contas sem imprimir faturas" é checkbox: ControlSetChecked e
; releitura, não clique.
MarcarSemFaturas(janela) {
    if !MarcarCheckbox(janela, FECHAMENTO_CHECK_SEM_FATURAS, true)
        throw ErroFatal("Não consegui marcar Fechar contas sem imprimir faturas na tela de fechamento.", "MarcarSemFaturas")
}

ConfirmarEntrega(janela) {
    if !ClicarBotao(janela, FECHAMENTO_BOTAO_CONFIRMAR)
        throw ErroFatal("Não consegui confirmar a entrega da remessa.", "ConfirmarEntrega")
}

; O popup do fechamento e a mesma janela que confirma e que recusa: a V2 lia o
; texto dela e estourava quando havia "Erro" ou "Log de Erro"
; (fechar&xml.ahk:269-270). A divergencia do ClassificarModalEnvio
; (envio_documentos/partes.ahk:64-89) e justificada: aquele classifica pelo
; icone a janela "Mensagem ao Usuario do MV 2000", que e outra; nesta janela
; nenhum icone foi medido, so o texto, e so pela V2. Texto vazio nao e
; confirmacao: sem leitura nao ha como separar confirmacao de erro, e seguir
; seria engolir o erro em silencio, que e o defeito que este passo corrige.
; Devolve o texto do popup quando ele e confirmacao.
TextoPopupFechamento(popup) {
    texto := ""
    try texto := Trim(WinGetText(popup))
    catch
        throw ErroFatal("Não consegui ler o texto do popup do fechamento.", "TextoPopupFechamento")
    if texto = ""
        throw ErroFatal("O popup do fechamento apareceu sem texto legível.", "TextoPopupFechamento")
    if RegExMatch(texto, "i)erro")
        throw ErroFatal("O MV recusou o fechamento da remessa. Texto do popup: " texto, "TextoPopupFechamento")
    return texto
}

FecharPopupFechamento(hwnd) {
    popup := "ahk_id " hwnd
    TextoPopupFechamento(popup)
    if !ClicarBotao(popup, MV_MODAL_BOTAO_OK)
        throw ErroFatal("Não consegui clicar no OK do popup do fechamento.", "FecharPopupFechamento")
    if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControle)
        throw ErroFatal("O popup do fechamento não fechou.", "FecharPopupFechamento")
    return true
}

; Depois de confirmar a entrega, o MV escolhe entre três coisas: um popup que se
; fecha pelo OK, a tela de atendimentos que se abre sozinha, ou a própria tela de
; fechamento de novo. No terceiro caso a imagem do log de erro diz se ele ainda
; está fechando: enquanto ela estiver na tela o fluxo aciona Retorna e espera de
; novo, e quando ela sumir por tempo suficiente para não ser um redraw, o
; fechamento terminou.
AguardarConclusaoFechamento(janela) {
    imagem := CaminhoImagemLogErro()
    voltas := 0
    Loop {
        VerificarParada()
        hwndModal := WinExist(MV_MODAL_FECHAMENTO)
        if hwndModal {
            FecharPopupFechamento(hwndModal)
            voltas := ContarVolta(voltas)
            continue
        }

        if WinExist(IMPRESSAO_JANELA_RELATORIO)
            return true

        if LogDeErroVisivel(janela, imagem) {
            if !ClicarBotao(janela, FECHAMENTO_BOTAO_RETORNA)
                throw ErroFatal("Não consegui acionar Retorna na tela de fechamento.", "AguardarConclusaoFechamento")
            voltas := ContarVolta(voltas)
            continue
        }

        ; A ausência da imagem é o sinal de conclusão, e sumir também acontece
        ; durante o redraw. Só conta depois de FECHAMENTO_AUSENCIA_LOG_ERRO_MS
        ; sem ela e sem nenhum dos dois desfechos aparecer.
        if !Aguardar(() => WinExist(MV_MODAL_FECHAMENTO) || WinExist(IMPRESSAO_JANELA_RELATORIO)
            || LogDeErroVisivel(janela, imagem), FECHAMENTO_AUSENCIA_LOG_ERRO_MS)
            return true

        voltas := ContarVolta(voltas)
    }
}

; O teto limita quantas vezes o fluxo reage a um MV que não converge. Cada volta
; é um popup fechado, um Retorna acionado ou um segundo inteiro sem desfecho —
; e nada disso é prova de que a remessa foi fechada.
ContarVolta(voltas) {
    if (voltas >= FECHAMENTO_VOLTAS_CONFIRMACAO)
        throw ErroFatal("O MV não concluiu o fechamento da remessa em "
            FECHAMENTO_VOLTAS_CONFIRMACAO " voltas.", "ContarVolta")
    return voltas + 1
}

; Uma varredura só. O prazo zero do AguardarImagem devolve 0 logo na primeira
; passagem, e a área é o client inteiro porque a posição da imagem na tela não
; foi medida.
LogDeErroVisivel(janela, imagem) {
    return AguardarImagem(janela, [imagem], AreaCliente(janela), 0) != 0
}

AbrirAtendimentos(janela) {
    if !ClicarBotao(janela, FECHAMENTO_BOTAO_ATENDIMENTOS)
        throw ErroFatal("Não consegui abrir Atendimentos da Remessa.", "AbrirAtendimentos")
}

FecharTelaFechamento(janela) {
    if !ClicarBotao(janela, FECHAMENTO_BOTAO_FECHAR)
        throw ErroFatal("Não consegui acionar o fechamento da tela de fechamento de remessa.", "FecharTelaFechamento")
    if !Aguardar(() => !InStr(WinGetTitle(janela), FECHAMENTO_TITULO), Configuracao.TimeoutTela)
        throw ErroFatal("A tela de fechamento de remessa não fechou.", "FecharTelaFechamento")
}