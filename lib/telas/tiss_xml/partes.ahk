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
    resultado := EsperarTelaPronta(chegada, janela, Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: tela TISS aberta em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return resultado
}

InformarRemessaTiss(janela, remessa) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: informando remessa " remessa ".")
    if !EnviarAtalho(janela, "{Tab " TISS_TABS_CAMPO_REMESSA "}")
        throw ErroFatal("Não consegui levar o foco ao campo da remessa.", "InformarRemessaTiss")
    if !EscreverTexto(janela, TISS_CAMPO_REMESSA, remessa)
        throw ErroFatal("Não consegui escrever a remessa " remessa " na tela de XML.", "InformarRemessaTiss")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: remessa " remessa " informada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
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
        throw ErroFatal("Não consegui acionar a consulta da remessa.", "ConsultarRemessa")

    if (AguardarImagem(janela, [CaminhoImagemTiss("lista_valores")], AreaCliente(janela)
        , Configuracao.TimeoutTissXmlMs) = 0)
        throw ErroFatal("A tela de XML não mostrou a lista de valores depois de consultar a remessa."
            , "ConsultarRemessa")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: consulta concluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

AbrirPainelXml(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: abrindo painel XML.")
    if !ClicarBotao(janela, TISS_BOTAO_FATURAMENTO)
        throw ErroFatal("Não consegui acionar &1 Faturamento.", "AbrirPainelXml")

    imagens := [
        CaminhoImagemTiss("tela_tiss"),
        CaminhoImagemTiss("log_evento"),
        CaminhoImagemTiss("painel_gerado")
    ]
    visualizarXmlClicado := false
    erroMv := false
    regerarLotes := []
    Loop {
        VerificarParada()
        decorrido := (A_TickCount - inicio) & 0xFFFFFFFF
        restante := Configuracao.TimeoutTelaMs - decorrido
        if (restante <= 0)
            throw ErroFatal("O MV não mostrou um estado conhecido após &1 Faturamento em "
                Configuracao.TimeoutTelaMs " ms.", "AbrirPainelXml")

        hwndPopup := WinExist(TISS_MODAL_FATURAMENTO)
        if (hwndPopup && EhPopupFaturamento(hwndPopup)) {
            tipoPopup := TratarPopupFaturamento(hwndPopup, inicio)
            if (tipoPopup = "regerar")
                regerarLotes.Push(true)
            continue
        }

        if !TrazerAFrente(janela, restante)
            throw ErroFatal("Não consegui trazer a tela TISS para frente após &1 Faturamento."
                , "AbrirPainelXml")

        if visualizarXmlClicado {
            if (AguardarImagem(janela, [imagens[3]], AreaCliente(janela), 0) = 1) {
                resultado := EsperarTelaPronta(() => WinExist(janela) != 0, janela
                    , Configuracao.EstabilidadeTelaMs, restante)
                Registrar(Configuracao.NivelRegistroDetalhe
                    , "TISS: XML gerado confirmado após Visualizar XML em "
                    ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
                return Map("janela", resultado, "erro_mv", erroMv, "regerar_lotes", regerarLotes)
            }
        } else {
            indice := AguardarImagem(janela, imagens, AreaCliente(janela), 0)
            resultadoTela := ResultadoTelaFaturamento(indice)
            estado := resultadoTela["estado"]
            switch estado {
                case "tela_tiss":
                    if !AguardarImagemTissEstavel(janela, imagens[1], inicio)
                        continue
                    if WinExist(TISS_MODAL_FATURAMENTO)
                        continue
                    if !ClicarBotao(janela, TISS_BOTAO_FATURAMENTO)
                        throw ErroFatal("Não consegui repetir o clique em &1 Faturamento."
                            , "AbrirPainelXml")
                    Registrar(Configuracao.NivelRegistroDetalhe
                        , "TISS: tela permaneceu em TISS após os popups; Button7 acionado novamente.")
                case "log_evento":
                    if resultadoTela["erro_mv"]
                        erroMv := true
                    if !ClicarBotao(janela, TISS_BOTAO_VISUALIZAR_LOG)
                        throw ErroFatal("Não consegui acionar Visualizar XML no Log do Evento."
                            , "AbrirPainelXml")
                    visualizarXmlClicado := true
                    Registrar(Configuracao.NivelRegistroDetalhe
                        , "TISS: Visualizar XML acionado no Log do Evento.")
                case "xml_gerado":
                    resultado := EsperarTelaPronta(() => WinExist(janela) != 0, janela
                        , Configuracao.EstabilidadeTelaMs, restante)
                    Registrar(Configuracao.NivelRegistroDetalhe
                        , "TISS: painel XML aberto em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
                    return Map("janela", resultado, "erro_mv", erroMv, "regerar_lotes", regerarLotes)
            }
        }

        Sleep(Configuracao.PollImagemMs)
    }
}

ResultadoTelaFaturamento(indice) {
    switch indice {
        case 1: return Map("estado", "tela_tiss", "erro_mv", false)
        case 2: return Map("estado", "log_evento", "erro_mv", true)
        case 3: return Map("estado", "xml_gerado", "erro_mv", false)
        default: return Map("estado", "", "erro_mv", false)
    }
}

TratarPopupFaturamento(hwnd, inicio) {
    popup := "ahk_id " hwnd
    restante := Configuracao.TimeoutTelaMs - ((A_TickCount - inicio) & 0xFFFFFFFF)
    if (restante <= 0)
        throw ErroFatal("O prazo para tratar mensagens após &1 Faturamento terminou."
            , "TratarPopupFaturamento")
    ; O popup precisa aparecer, receber foco e estabilizar antes da leitura:
    ; a varredura unica da imagem nao acha um popup que acabou de aparecer.
    if !EsperarTelaPronta(() => WinExist(popup), popup
            , Configuracao.EstabilidadeTelaMs, restante)
        throw ErroFatal("Não consegui trazer a mensagem do MV para frente. Hwnd: " hwnd
            , "TratarPopupFaturamento")
    titulo := WinGetTitle(popup)
    imagemRegerar := CaminhoImagemTiss("regerar_lotes")
    indiceImagem := AguardarImagem(popup, [imagemRegerar], AreaCliente(popup), 0)
    tipoPopup := ClassificarPopupFaturamento(titulo, indiceImagem)
    if (tipoPopup = "mensagem") {
        texto := LerTexto(popup, "Edit1")
        if (Trim(texto) = "")
            throw ErroFatal("A Mensagem ao Usuário do MV 2000 não expôs texto em Edit1. Hwnd: " hwnd
                , "TratarPopupFaturamento")
        Registrar(Configuracao.NivelRegistroDetalhe, "TISS: Mensagem ao Usuário do MV 2000: " texto)
        if !ClicarBotao(popup, TISS_BOTAO_OK_FATURAMENTO)
            throw ErroFatal("Não consegui fechar a Mensagem ao Usuário do MV 2000. Hwnd: " hwnd
                , "TratarPopupFaturamento")
    } else if (tipoPopup = "regerar") {
        if !ClicarBotaoPorTexto(popup, TISS_ROTULO_SIM_REGERAR)
            throw ErroFatal("Não consegui responder Sim à Mensagem ao Usuário. Hwnd: " hwnd
                , "TratarPopupFaturamento")
    } else {
        if (tipoPopup = "imagem_desconhecida")
            mensagem := "A Mensagem ao Usuário não corresponde à imagem para regerar lotes."
        else
            mensagem := "Popup desconhecido após &1 Faturamento. Título: " titulo
        throw ErroFatal(mensagem " Hwnd: " hwnd, "TratarPopupFaturamento")
    }

    restante := Configuracao.TimeoutTelaMs - ((A_TickCount - inicio) & 0xFFFFFFFF)
    if (restante <= 0 || !Aguardar(() => !WinExist(popup), restante))
        throw ErroFatal("A mensagem do MV não fechou após a resposta. Hwnd: " hwnd
            , "TratarPopupFaturamento")
    return tipoPopup
}
 
ResultadoPopupFaturamento(indice) {
    return indice = 1 ? "regerar" : ""
}

ClassificarPopupFaturamento(titulo, indiceImagem) {
    if RegExMatch(titulo, "i)Mensagem ao Usuário do MV\s*2000")
        return "mensagem"
    if InStr(titulo, "Mensagem ao Usuário")
        return ResultadoPopupFaturamento(indiceImagem) = "regerar" ? "regerar" : "imagem_desconhecida"
    return ""
}

EhPopupFaturamento(hwnd) {
    return ClassificarPopupFaturamento(WinGetTitle("ahk_id " hwnd), 0) != ""
}

AguardarImagemTissEstavel(janela, imagem, inicio) {
    inicioEstavel := 0
    Loop {
        VerificarParada()
        hwndPopup := WinExist(TISS_MODAL_FATURAMENTO)
        if ((hwndPopup && EhPopupFaturamento(hwndPopup)) || !WinActive(janela))
            return false
        if (AguardarImagem(janela, [imagem], AreaCliente(janela), 0) != 1)
            return false
        if !inicioEstavel
            inicioEstavel := A_TickCount
        if (((A_TickCount - inicioEstavel) & 0xFFFFFFFF) >= Configuracao.EstabilidadeTelaMs)
            return true
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= Configuracao.TimeoutTelaMs)
            return false
        Sleep(Configuracao.PollImagemMs)
    }
}

GravarXml(janela, caminhoXml) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: gravando XML em " caminhoXml ".")
    if !EnviarAtalho(janela, "{Tab}")
        throw ErroFatal("Não consegui enviar Tab antes de informar o caminho do XML.", "GravarXml")
    if !EscreverTexto(janela, TISS_CAMPO_CAMINHO, caminhoXml)
        throw ErroFatal("Não consegui escrever o caminho do XML em " caminhoXml ".", "GravarXml")
    if !EnviarAtalho(janela, "{Enter}")
        throw ErroFatal("Não consegui enviar Enter após informar o caminho do XML.", "GravarXml")
    if !ClicarBotaoPorTexto(janela, TISS_ROTULO_VISUALIZAR_XML)
        throw ErroFatal("Não consegui acionar Visualizar XML no painel.", "GravarXml")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: comando Visualizar XML acionado em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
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
    if !Aguardar(() => (hwnd := WinExist(MV_MODAL_MENSAGEM)) != 0, Configuracao.TimeoutTelaMs)
        throw ErroFatal("O MV não abriu popup depois de Visualizar XML.", "TratarPopupDoXml")
    popup := "ahk_id " hwnd
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: popup do XML aberto. hwnd=" hwnd ".")
    ; O popup precisa aparecer, receber foco e estabilizar antes da leitura:
    ; a varredura unica da imagem nao acha um popup que acabou de aparecer.
    if !EsperarTelaPronta(() => WinExist(popup), popup
            , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutControleMs)
        throw ErroFatal("O popup do MV apareceu, mas o Windows recusou o foco. Hwnd: " hwnd
            , "TratarPopupDoXml")

    ; "Substitui-lo?" primeiro: quando o arquivo já existe, o MV pergunta antes
    ; de gravar e só depois confirma. Os dois popups podem ter qualquer um dos
    ; dois ícones, então a área é o Client inteiro do modal.
    resultado := ResultadoPopupXml(AguardarImagem(popup
        , [CaminhoImagemTiss("substituir"), CaminhoImagemTiss("gerado_sucesso")]
        , AreaCliente(popup), Configuracao.TimeoutTelaMs))
    if resultado = ""
        throw ErroFatal("O popup do MV apareceu sem nenhuma das imagens conhecidas de resultado do XML."
            " Hwnd: " hwnd, "TratarPopupDoXml")

    if resultado = "sobrescrever" {
        ; A resposta é Sim: o roteiro manda sobrescrever o .xml anterior.
        if !ClicarBotaoPorTexto(popup, TISS_ROTULO_SUBSTITUIR)
            throw ErroFatal("Não consegui responder Sim ao popup de substituição do XML.", "TratarPopupDoXml")
        if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControleMs)
            throw ErroFatal("O popup de substituição do XML não fechou.", "TratarPopupDoXml")
        if !Aguardar(() => (hwnd := WinExist(MV_MODAL_MENSAGEM)) != 0, Configuracao.TimeoutTelaMs)
            throw ErroFatal("O MV não confirmou a gravação depois de sobrescrever o XML.", "TratarPopupDoXml")
        popup := "ahk_id " hwnd
    }

    ; O popup de sucesso pergunta se o .xml deve ser aberto; a resposta é Não,
    ; porque abrir o arquivo é trabalho do macro consumidor, se ele quiser.
    if !ClicarBotaoPorTexto(popup, TISS_ROTULO_NAO_ABRIR)
        throw ErroFatal("Não consegui responder Não ao popup de sucesso do XML.", "TratarPopupDoXml")
    if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControleMs)
        throw ErroFatal("O popup de sucesso do XML não fechou.", "TratarPopupDoXml")
    return true
}

; O popup prova que o MV gerou o XML; o disco é quem prova que o arquivo
; existe e é desta rodada.
ConfirmarGravacaoDoXml(caminhoXml, dataAnterior) {
    inicio := A_TickCount
    if !Aguardar(() => GravacaoAtualizada(caminhoXml, dataAnterior), Configuracao.TimeoutControleMs)
        throw ErroFatal("O MV confirmou o XML, mas o arquivo " caminhoXml " não foi gravado nesta rodada."
            , "ConfirmarGravacaoDoXml")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: gravacao confirmada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; A ausência do painel é o sinal de que o Voltar agiu. Ela só conta depois de
; Configuracao.AusenciaEstavelMs sem a imagem, porque o painel some e volta no
; redraw; e o prazo total é o de tela do projeto, para um painel que nunca sai
; virar erro nomeado em vez de espera infinita.
VoltarDoPainelXml(janela) {
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: voltando do painel XML.")
    if !ClicarBotao(janela, TISS_BOTAO_FECHAR)
        throw ErroFatal("Não consegui acionar o Voltar do painel XML.", "VoltarDoPainelXml")
    imagem := CaminhoImagemTiss("painel_gerado")
    if !AguardarAusenciaEstavel(
        () => AguardarImagem(janela, [imagem], AreaCliente(janela), 0)
        , Configuracao.AusenciaEstavelMs, Configuracao.TimeoutTelaMs)
        throw ErroFatal("A tela de XML não voltou da tela embarcada depois do Voltar.", "VoltarDoPainelXml")
    return true
}

SairDaTelaTiss(janela, assinaturaAntes) {
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: saindo da tela XML.")
    FecharTelaDoMv(janela, TISS_BOTAO_FECHAR, assinaturaAntes, "XML", "SairDaTelaTiss")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: tela XML fechada.")
}