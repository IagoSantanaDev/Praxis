; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Passos do roteiro de gerar XML: abrir a tela, informar a remessa, consultar,
; abrir a tela embarcada, gravar o arquivo e sair. Todo passo é fatal: o XML
; não gravado e a remessa errada não dão nenhum sinal na tela do Praxis.

; A tela é um filho MDI do FFCV e o MV troca de tela no mesmo HWND: o que muda
; é o título e a contagem de controles, não a existência da janela.
AbrirTelaTiss(janela) {
    inicio := A_TickCount
    controlesAntes := WinGetControlsHwnd(janela).Length
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: abrindo tela TISS (Alt+lmm). controles antes=" controlesAntes ".")
    if !EnviarAtalho(janela, TISS_ATALHO)
        throw ErroFatal("Não consegui trazer o FFCV para frente antes do Alt+lmm.", "AbrirTelaTiss")
    chegada := () => InStr(WinGetTitle(janela), TISS_TITULO)
        && WinGetControlsHwnd(janela).Length != controlesAntes
    resultado := EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: tela TISS aberta em " (A_TickCount - inicio) " ms.")
    return resultado
}

InformarRemessaTiss(janela, remessa) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: informando remessa " remessa ".")
    if !EnviarAtalho(janela, "{Tab " TISS_TABS_CAMPO_REMESSA "}")
        throw ErroFatal("Não consegui levar o foco ao campo da remessa.", "InformarRemessaTiss")
    if !EscreverTexto(janela, TISS_CAMPO_REMESSA, remessa)
        throw ErroFatal("Não consegui escrever a remessa " remessa " na tela de XML.", "InformarRemessaTiss")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: remessa " remessa " informada em " (A_TickCount - inicio) " ms.")
}

; A lista de valores do MV é a prova de que a consulta terminou: sem ela o
; passo seguinte acionaria "&1 Faturamento" com a remessa ainda carregando, e
; um XML de outra remessa poderia nascer sem nenhum sinal na tela. O prazo é o
; mesmo da tela embarcada porque ninguém mediu quanto a consulta demora, e um
; prazo curto aqui viraria erro falso no meio do fluxo.
ConsultarRemessa(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: consultando remessa.")
    if !ClicarBotao(janela, TISS_BOTAO_EXECUTAR)
        throw ErroFatal("Não consegui executar a consulta (F8) da remessa.", "ConsultarRemessa")

    if (AguardarImagem(janela, [CaminhoImagemTiss("lista_valores")], AreaCliente(janela)
        , Configuracao.TimeoutTissXmlMs) = 0)
        throw ErroFatal("A tela de XML não mostrou a lista de valores depois de consultar a remessa."
            , "ConsultarRemessa")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: consulta concluida em " (A_TickCount - inicio) " ms.")
}

; "&1 Faturamento" abre a tela embarcada do XML. Qualquer modal aqui é erro
; inesperado: o MV pode abrir vários neste ponto e a reação de cada um ainda
; não foi decidida. Até lá, nenhum modal é tratado e todos são fatais.
AbrirPainelXml(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: abrindo painel XML.")
    if !ClicarBotao(janela, TISS_BOTAO_FATURAMENTO)
        throw ErroFatal("Não consegui acionar &1 Faturamento na tela de XML.", "AbrirPainelXml")
    if WinExist(MV_MODAL_MENSAGEM)
        throw ErroFatal("O MV abriu um popup inesperado depois de &1 Faturamento. Hwnd: "
            WinExist(MV_MODAL_MENSAGEM), "AbrirPainelXml")

    ; O prazo é desta tela e não o do projeto: a tela embarcada pode levar de
    ; alguns segundos a minutos.
    if (AguardarImagem(janela, [CaminhoImagemTiss("painel_gerado")], AreaCliente(janela)
        , Configuracao.TimeoutTissXmlMs) = 0)
        throw ErroFatal("A tela de XML não confirmou a abertura do painel em "
            Configuracao.TimeoutTissXmlMs " ms.", "AbrirPainelXml")
    resultado := EsperarTelaPronta(() => WinExist(janela) != 0, janela
        , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: painel XML aberto em " (A_TickCount - inicio) " ms.")
    return resultado
}

GravarXml(janela, caminhoXml) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: gravando XML em " caminhoXml ".")
    if !EscreverTexto(janela, TISS_CAMPO_CAMINHO, caminhoXml)
        throw ErroFatal("Não consegui escrever o caminho do XML em " caminhoXml ".", "GravarXml")
    if !ClicarBotao(janela, TISS_BOTAO_VISUALIZAR)
        throw ErroFatal("Não consegui acionar Visualizar XML no painel.", "GravarXml")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: comando Visualizar acionado em " (A_TickCount - inicio) " ms.")
}

; O popup é classificado pela imagem, não pelo texto nem pelo ClassNN: o
; Window Spy do mesmo popup mostra Button1 e Button2 trocados entre si. O
; botão é acionado pelo rótulo, que é o que o operador lê. A decisão fica
; separada do transporte para poder ser provada sem o MV.
ResultadoPopupXml(indice) {
    switch indice {
        case 1: return "sobrescrever"
        case 2: return "sucesso"
        default: return ""
    }
}

TratarPopupDoXml(janela) {
    inicio := A_TickCount
    hwnd := 0
    if !Aguardar(() => (hwnd := WinExist(MV_MODAL_MENSAGEM)) != 0, Configuracao.TimeoutTela)
        throw ErroFatal("O MV não abriu popup depois de Visualizar XML.", "TratarPopupDoXml")
    popup := "ahk_id " hwnd
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: popup do XML aberto. hwnd=" hwnd ".")
    if !TrazerAFrente(popup, Configuracao.TimeoutControle)
        throw ErroFatal("O popup do MV apareceu, mas o Windows recusou o foco. Hwnd: " hwnd
            , "TratarPopupDoXml")

    ; "Substitui-lo?" primeiro: quando o arquivo já existe, o MV pergunta antes
    ; de gravar e só depois confirma. Os dois popups podem ter qualquer um dos
    ; dois ícones, então a área é o Client inteiro do modal.
    resultado := ResultadoPopupXml(AguardarImagem(popup
        , [CaminhoImagemTiss("substituir"), CaminhoImagemTiss("gerado_sucesso")]
        , AreaCliente(popup), Configuracao.TimeoutTela))
    if resultado = ""
        throw ErroFatal("O popup do MV apareceu sem nenhuma das imagens conhecidas de resultado do XML."
            " Hwnd: " hwnd, "TratarPopupDoXml")

    if resultado = "sobrescrever" {
        ; A resposta é Sim: o roteiro manda sobrescrever o .xml anterior.
        if !ClicarBotaoPorTexto(popup, TISS_ROTULO_SUBSTITUIR)
            throw ErroFatal("Não consegui responder Sim ao popup de substituição do XML.", "TratarPopupDoXml")
        if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControle)
            throw ErroFatal("O popup de substituição do XML não fechou.", "TratarPopupDoXml")
        if !Aguardar(() => (hwnd := WinExist(MV_MODAL_MENSAGEM)) != 0, Configuracao.TimeoutTela)
            throw ErroFatal("O MV não confirmou a gravação depois de sobrescrever o XML.", "TratarPopupDoXml")
        popup := "ahk_id " hwnd
    }

    ; O popup de sucesso pergunta se o .xml deve ser aberto; a resposta é Não,
    ; porque abrir o arquivo é trabalho do macro consumidor, se ele quiser.
    if !ClicarBotaoPorTexto(popup, TISS_ROTULO_NAO_ABRIR)
        throw ErroFatal("Não consegui responder Não ao popup de sucesso do XML.", "TratarPopupDoXml")
    if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControle)
        throw ErroFatal("O popup de sucesso do XML não fechou.", "TratarPopupDoXml")
    return true
}

; O popup prova que o MV gerou o XML; o disco é quem prova que o arquivo
; existe e é desta rodada.
ConfirmarGravacaoDoXml(caminhoXml, dataAnterior) {
    inicio := A_TickCount
    if !Aguardar(() => GravacaoAtualizada(caminhoXml, dataAnterior), Configuracao.TimeoutControle)
        throw ErroFatal("O MV confirmou o XML, mas o arquivo " caminhoXml " não foi gravado nesta rodada."
            , "ConfirmarGravacaoDoXml")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: gravacao confirmada em " (A_TickCount - inicio) " ms.")
    return true
}

; A ausência do painel é o sinal de que o Voltar agiu. Ela só conta depois de
; Configuracao.AusenciaEstavelMs sem a imagem, porque o painel some e volta no
; redraw; e o prazo total é o de tela do projeto, para um painel que nunca sai
; virar erro nomeado em vez de espera infinita. Prazo por decorrido, nunca por
; soma com A_TickCount, que zera depois de ~49,7 dias.
VoltarDoPainelXml(janela) {
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: voltando do painel XML.")
    if !ClicarBotao(janela, TISS_BOTAO_VOLTAR)
        throw ErroFatal("Não consegui acionar Voltar no painel de XML.", "VoltarDoPainelXml")
    imagem := CaminhoImagemTiss("painel_gerado")
    inicio := A_TickCount
    ausenciaDesde := 0
    Loop {
        VerificarParada()
        if (AguardarImagem(janela, [imagem], AreaCliente(janela), 0) = 0) {
            if ausenciaDesde = 0
                ausenciaDesde := A_TickCount
            if (A_TickCount - ausenciaDesde >= Configuracao.AusenciaEstavelMs)
                return true
        } else {
            ; O painel voltou: a contagem de ausência recomeça.
            ausenciaDesde := 0
        }
        if (A_TickCount - inicio >= Configuracao.TimeoutTela)
            throw ErroFatal("A tela de XML não voltou da tela embarcada depois do Voltar.", "VoltarDoPainelXml")
        Sleep(Configuracao.PollEspera)
    }
}

SairDaTelaTiss(janela, assinaturaAntes) {
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: saindo da tela XML.")
    if !ClicarBotao(janela, TISS_BOTAO_FECHAR)
        throw ErroFatal("Não consegui acionar o fechamento (Ctrl+Q) da tela de XML.", "SairDaTelaTiss")
    if !AguardarAssinatura(janela, assinaturaAntes, Configuracao.TimeoutTela)
        throw ErroFatal("O FFCV não voltou ao estado anterior à geração do XML.", "SairDaTelaTiss")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: tela XML fechada.")
}