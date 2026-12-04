; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Passos do roteiro de fechamento de remessa: abrir a tela, configurar, confirmar
; a entrega, esperar o MV concluir e imprimir o relatório. Todo passo é fatal —
; uma data errada, uma remessa errada ou um fechamento que não conclui deixam
; a remessa em estado intermediário sem qualquer sinal na tela.

; No MV a troca de tela acontece no mesmo HWND: o que muda é o título e a
; contagem de controles, não a existência da janela.
AbrirTelaFechamento(janela) {
    inicio := A_TickCount
    controlesAntes := WinGetControlsHwnd(janela).Length
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: abrindo tela de fechamento (Alt+l e). controles antes=" controlesAntes ".")
    if !EnviarAtalho(janela, FECHAMENTO_ATALHO)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes do Alt+l e.", "AbrirTelaFechamento")
    chegada := () => InStr(WinGetTitle(janela), FECHAMENTO_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    resultado := EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    ; Estabilizar prova que a tela parou de mudar, não que ela já espera a
    ; remessa: sem o texto do campo, a escrita cairia antes de o MV montar a
    ; tela de fechamento.
    if (AguardarImagem(janela, [CaminhoImagemFechamento("campo_remessa")]
        , Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela de fechamento não mostrou o campo da remessa depois de abrir."
            , "AbrirTelaFechamento")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: tela de fechamento pronta em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return resultado
}

InformarRemessa(janela, remessa) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: informando remessa " remessa ".")
    if !EscreverTexto(janela, FECHAMENTO_CAMPO_REMESSA_ABERTA, remessa)
        throw ErroFatal("Não consegui escrever a remessa " remessa " na tela de fechamento.", "InformarRemessa")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar a remessa " remessa " com Enter.", "InformarRemessa")
    if !AguardarImagem(janela, [CaminhoImagemFechamento("data_entrega")]
        , Configuracao.TimeoutControleMs)
        throw ErroFatal("A tela de fechamento não mostrou o campo de data de entrega.", "InformarRemessa")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: remessa " remessa " informada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; As duas datas vão no mesmo ClassNN: depois do Enter o MV avança e o campo de
; vencimento volta a ser Edit1. Cada escrita se prova pela releitura que
; EscreverTexto faz do mesmo campo que acabou de ser escrito.
InformarDatas(janela, dataEntrega, dataVencimento) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: informando datas de entrega e vencimento.")
    if !EscreverTexto(janela, FECHAMENTO_CAMPO_DATA, dataEntrega)
        throw ErroFatal("Não consegui escrever a data de entrega " dataEntrega
            " na tela de fechamento.", "InformarDatas")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar a data de entrega com Enter.", "InformarDatas")
    if !AguardarCampoFechamento(janela, CaminhoImagemFechamento("data_vencimento")
        , DataForaDoAnoVigente(dataEntrega), "InformarDatas")
        throw ErroFatal("A tela de fechamento não mostrou o campo de data de vencimento.", "InformarDatas")
    if !EscreverTexto(janela, FECHAMENTO_CAMPO_DATA, dataVencimento)
        throw ErroFatal("Não consegui escrever a data de vencimento " dataVencimento
            " na tela de fechamento.", "InformarDatas")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui confirmar a data de vencimento com Enter.", "InformarDatas")
    if !AguardarCampoFechamento(janela, CaminhoImagemFechamento("lote_referencia")
        , DataForaDoAnoVigente(dataVencimento), "InformarDatas")
        throw ErroFatal("A tela de fechamento não mostrou o campo de lote da remessa em referência.", "InformarDatas")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: datas informadas em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; "Fechar contas sem imprimir faturas" é checkbox: ControlSetChecked e
; releitura, não clique.
MarcarSemFaturas(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: marcando fechar contas sem imprimir faturas.")
    if !MarcarCheckbox(janela, FECHAMENTO_CHECK_SEM_FATURAS, true)
        throw ErroFatal("Não consegui marcar Fechar contas sem imprimir faturas na tela de fechamento.", "MarcarSemFaturas")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: checkbox de sem faturas marcado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

ConfirmarEntrega(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: confirmando entrega.")
    if !ClicarBotao(janela, FECHAMENTO_BOTAO_CONFIRMAR)
        throw ErroFatal("Não consegui confirmar a entrega da remessa.", "ConfirmarEntrega")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: entrega confirmada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

FecharPopupFechamento(hwnd) {
    popup := "ahk_id " hwnd
    texto := TextoPopupFechamento(popup)
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: popup do fechamento classificado. tipo=" texto ".")
    if !ClicarBotaoPorTexto(popup, MV_MODAL_BOTAO_OK)
        throw ErroFatal("Não consegui clicar no OK do popup do fechamento.", "FecharPopupFechamento")
    if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControleMs)
        throw ErroFatal("O popup do fechamento não fechou.", "FecharPopupFechamento")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: popup do fechamento fechado.")
    return texto
}

; Confirmar a entrega sempre abre o popup do fechamento. Aviso exige dois OKs;
; informação exige um. O tipo do popup identifica o resultado do fechamento.
AguardarConclusaoFechamento(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: aguardando conclusao do fechamento.")
    hwndModal := 0
    if !Aguardar(() => (hwndModal := WinExist(MV_MODAL_FECHAMENTO)) != 0
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("O popup do fechamento não apareceu depois de confirmar a entrega.", "AguardarConclusaoFechamento")

    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: popup detectado. hwnd=" hwndModal ".")
    resultado := FecharPopupFechamento(hwndModal)
    if (resultado = "aviso") {
        hwndModal := 0
        if !Aguardar(() => (hwndModal := WinExist(MV_MODAL_FECHAMENTO)) != 0
            , Configuracao.TimeoutTelaMs)
            throw ErroFatal("O popup de aviso do fechamento não reapareceu depois do primeiro OK.", "AguardarConclusaoFechamento")
        if (TextoPopupFechamento("ahk_id " hwndModal) != "aviso")
            throw ErroFatal("O segundo popup do fechamento não mostrou a imagem de aviso.", "AguardarConclusaoFechamento")
        FecharPopupFechamento(hwndModal)
    }

    if !Aguardar(() => WinExist(IMPRESSAO_JANELA_RELATORIO) || WinActive(janela)
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("A tela de fechamento não voltou depois do popup.", "AguardarConclusaoFechamento")
    if WinExist(IMPRESSAO_JANELA_RELATORIO)
        return resultado
    if !AguardarTelaEstavel(janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
        throw ErroFatal("A tela de fechamento não estabilizou depois do popup.", "AguardarConclusaoFechamento")
    if WinExist(IMPRESSAO_JANELA_RELATORIO)
        return resultado
    if !TrazerAFrente(janela, Configuracao.TimeoutTelaMs)
        throw ErroFatal("Não consegui trazer a tela de fechamento para frente depois do popup.", "AguardarConclusaoFechamento")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: popup tratado; retorno aguardado em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return resultado
}

; A imagem de log aparece na tela de fechamento quando o MV recusa a operação
; anterior. O Retorna limpa o estado antes de Atendimentos ou da consulta.
; `nomeFuncao` mantém o `Error.What` do passo que chamou, como em FecharTelaDoMv.
TratarLogDeErroFechamento(janela, nomeFuncao := "TratarLogDeErroFechamento") {
    inicio := A_TickCount
    if !TrazerAFrente(janela, Configuracao.TimeoutControleMs)
        throw ErroFatal("Não consegui trazer a tela de fechamento para frente.", nomeFuncao)
    imagem := CaminhoImagemLogErro()
    if !LogDeErroVisivel(janela, imagem)
        return false
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: log de erro visivel; acionando Retorna.")
    if !ClicarBotao(janela, FECHAMENTO_BOTAO_RETORNA)
        throw ErroFatal("Não consegui acionar Retorna na tela de fechamento.", nomeFuncao)
    if !AguardarAusenciaEstavel(() => LogDeErroVisivel(janela, imagem)
        , Configuracao.AusenciaEstavelMs, Configuracao.TimeoutTelaMs)
        throw ErroFatal("A tela de fechamento não voltou depois de Retorna.", nomeFuncao)
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: log de erro tratado em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

AbrirAtendimentos(janela) {
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: abrindo atendimentos da remessa.")
    if WinExist(IMPRESSAO_JANELA_RELATORIO) {
        Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: relatorio de atendimentos ja estava aberto.")
        return true
    }
    if WinExist(MV_MODAL_FECHAMENTO)
        throw ErroFatal("O popup do fechamento ainda está aberto antes de Atendimentos da Remessa.", "AbrirAtendimentos")
    TratarLogDeErroFechamento(janela, "AbrirAtendimentos")

    if WinExist(IMPRESSAO_JANELA_RELATORIO)
        return true
    estadoBotao := EstadoBotaoAtendimentosEstavel(janela)
    if (estadoBotao = "")
        throw ErroFatal("Não consegui confirmar de forma estável se Atendimentos da Remessa está habilitado.", "AbrirAtendimentos")
    if WinExist(IMPRESSAO_JANELA_RELATORIO)
        return true
    if (estadoBotao = "desabilitado") {
        throw ErroFatal("Atendimentos da Remessa está desabilitado após um popup de informação."
            , "AbrirAtendimentos")
    }
    if !ClicarBotaoPorTexto(janela, FECHAMENTO_ROTULO_ATENDIMENTOS) {
        estadoBotao := EstadoBotaoAtendimentosEstavel(janela)
        if (estadoBotao = "desabilitado")
            throw ErroFatal("Atendimentos da Remessa ficou desabilitado antes de abrir o relatório."
                , "AbrirAtendimentos")
        throw ErroFatal("Não consegui abrir Atendimentos da Remessa.", "AbrirAtendimentos")
    }
    if !Aguardar(() => WinExist(IMPRESSAO_JANELA_RELATORIO) || WinExist(MV_MODAL_FECHAMENTO)
        , Configuracao.TimeoutTelaMs)
        throw ErroFatal("Atendimentos da Remessa não abriu o relatório de impressão.", "AbrirAtendimentos")
    if WinExist(MV_MODAL_FECHAMENTO)
        throw ErroFatal("O popup do fechamento apareceu ao abrir Atendimentos da Remessa.", "AbrirAtendimentos")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: atendimentos abertos.")
    return true
}

FecharTelaFechamento(janela, assinaturaAntes) {
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: fechando a tela de fechamento.")
    FecharTelaDoMv(janela, FECHAMENTO_BOTAO_FECHAR, assinaturaAntes, "Fechamento de remessa", "FecharTelaFechamento")
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: tela de fechamento fechada.")
}

; O caminho da entrada, passo a passo. O que muda por execução — remessa e
; datas — vem do macro. O popup de aviso identifica remessa já fechada e leva
; à consulta dedicada; o popup de informação mantém a impressão por Atendimentos.
FecharRemessaNaTela(janela, remessa, dataEntrega, dataVencimento, assinaturaAntes, eventos) {
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: informando datas, marcando sem faturas e confirmando entrega.")
    InformarDatas(janela, dataEntrega, dataVencimento)
    MarcarSemFaturas(janela)
    ConfirmarEntrega(janela)
    resultadoFechamento := AguardarConclusaoFechamento(janela)
    Registrar(Configuracao.NivelRegistroEtapa, "Fechamento: conclusao do fechamento confirmada.")
    if (resultadoFechamento = "aviso") {
        RegistrarEvento(eventos, "Fechamento", "remessa_ja_fechada")
        TratarLogDeErroFechamento(janela)
        ; A consulta abre a tela de consulta a partir da tela principal do FFCV
        ; e usa a assinatura dela como retorno. Com o fechamento aberto, o
        ; retorno seria a própria tela de fechamento.
        FecharTelaFechamento(janela, assinaturaAntes)
        consulta := ConsultarEImprimirRelatorioDaRemessa(remessa)
        for evento in consulta["eventos"]
            eventos.Push(evento)
    } else {
        AbrirAtendimentos(janela)
        ; A confirmação da impressão e o aviso de andamento ausente são do
        ; fluxo de impressão, que já trata tela, instância de fundo e processo.
        impressao := ImprimirRelatorioAtendimentos()
        for evento in impressao["eventos"]
            eventos.Push(evento)
        ; O título da tela atual é estável neste caminho, então a volta mantém
        ; a conferência de tela já usada pelo fluxo.
        EsperarTelaVoltar(janela, IMPRESSAO_JANELA_RELATORIO
            , () => InStr(WinGetTitle(janela), FECHAMENTO_TITULO)
            , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
        FecharTelaFechamento(janela, assinaturaAntes)
    }
    return true
}
