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
    if (AguardarImagem(janela, [CaminhoImagemMv("consulta_habilitada")]
        , Configuracao.TimeoutTelaMs) = 0)
        throw ErroFatal("A tela TISS não mostrou a consulta habilitada antes de informar a remessa."
            , "InformarRemessaTiss")
    if !EnviarAtalho(janela, "{Tab " TISS_TABS_CAMPO_REMESSA "}")
        throw ErroFatal("Não consegui levar o foco ao campo da remessa.", "InformarRemessaTiss")
    if !EscreverTexto(janela, TISS_CAMPO_REMESSA, remessa)
        throw ErroFatal("Não consegui escrever a remessa " remessa " na tela de XML.", "InformarRemessaTiss")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: remessa " remessa " informada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

; O código do convênio é a prova de que a consulta terminou: sem ele o passo
; seguinte acionaria "&1 Faturamento" com a remessa ainda carregando, e
; um XML de outra remessa poderia nascer sem nenhum sinal na tela. O prazo é o
; mesmo da tela embarcada porque ninguém mediu quanto a consulta demora, e um
; prazo curto aqui viraria erro falso no meio do fluxo.
ConsultarRemessa(janela) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: consultando remessa.")
    if !ClicarBotao(janela, TISS_BOTAO_EXECUTAR)
        throw ErroFatal("Não consegui acionar a consulta da remessa.", "ConsultarRemessa")

    indice := AguardarImagem(janela, [
        CaminhoImagemTiss("codigo_convenio"),
        CaminhoImagemMv("consulta_sem_registros")]
        , Configuracao.TimeoutTelaMs)
    if (indice = 0)
        throw ErroFatal("A tela de XML não mostrou o código do convênio nem o aviso de nenhum registro depois da consulta."
            , "ConsultarRemessa")

    estado := indice = 1 ? "com_registros" : "sem_registros"
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: consulta " estado " concluida em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return estado
}

; Trabalha sobre a consulta F8 já concluída. A remessa fica no mesmo resultado
; que os dados da tela; a saída e o fechamento da TISS continuam com o macro.
ConsultarEResolverCancelamentoTiss(janela, remessa, estadoConsulta, cancelarXml := true) {
    if !RemessaValida(remessa)
        throw ValueError("Remessa inválida para consultar o XML TISS.", "ConsultarEResolverCancelamentoTiss", remessa)
    if !(estadoConsulta = "com_registros" || estadoConsulta = "sem_registros")
        throw ErroFatal("A consulta TISS retornou um estado desconhecido: "
            DescreverValorRecusado(estadoConsulta) ".", "ConsultarEResolverCancelamentoTiss")
    if !(cancelarXml is Integer) || !(cancelarXml = 0 || cancelarXml = 1)
        throw ValueError("A opção cancelarXml deve ser booleana."
            , "ConsultarEResolverCancelamentoTiss", cancelarXml)

    if (estadoConsulta = "sem_registros") {
        RegistrarFato("tiss_sem_registros", Map("remessa", remessa))
        return Map("remessa", remessa, "convenio", "", "competencia", ""
            , "estado_consulta", estadoConsulta
            , "cancelamento", cancelarXml ? "sem_registros" : "nao_solicitado")
    }

    convenio := LerCampoResultadoTiss(janela)
    if !EnviarAtalho(janela, "{Tab 2}")
        throw ErroFatal("Não consegui enviar exatamente duas Tabs para ler a competência TISS."
            , "ConsultarEResolverCancelamentoTiss")
    competencia := LerCampoResultadoTiss(janela)
    resultado := Map("remessa", remessa, "convenio", convenio
        , "competencia", competencia, "estado_consulta", estadoConsulta
        , "cancelamento", "nao_solicitado")

    if cancelarXml
        resultado["cancelamento"] := CancelarXmlTiss(janela)
    return resultado
}

LerCampoResultadoTiss(janela) {
    try valor := ControlGetText(TISS_CAMPO_REMESSA, janela)
    catch TargetError
        throw ErroFatal("Não consegui ler Edit4 na tela TISS.", "LerCampoResultadoTiss")
    if (Trim(valor) = "")
        throw ErroFatal("Edit4 está vazio na tela TISS.", "LerCampoResultadoTiss")
    return valor
}

CancelarXmlTiss(janela) {
    ExigirBotaoCancelamentoTiss(janela, TISS_BOTAO_CANCELAR_XML
        , TISS_ROTULO_CANCELAR_XML, "CancelarXmlTiss")
    if !ClicarBotao(janela, TISS_BOTAO_CANCELAR_XML)
        throw ErroFatal("Não consegui acionar &5 Cancelar no TISS.", "CancelarXmlTiss")

    popup := AguardarPopupCancelamentoTiss()
    tipo := ClassificarPopupCancelamentoTiss(popup)
    if (tipo = "info") {
        ExigirBotaoCancelamentoTiss(popup, TISS_BOTAO_CANCELAR_SIM
            , TISS_ROTULO_CANCELAR_SIM, "CancelarXmlTiss")
        if (ClassificarPopupCancelamentoTiss(popup) != "info")
            throw ErroFatal("O popup TISS mudou antes da confirmação de cancelamento."
                , "CancelarXmlTiss")
        if !ClicarBotao(popup, TISS_BOTAO_CANCELAR_SIM)
            throw ErroFatal("Não consegui confirmar Sim no popup de cancelamento TISS."
                , "CancelarXmlTiss")
        AguardarPopupCancelamentoTissFechar(popup)
        return "cancelado"
    }

    ExigirBotaoCancelamentoTiss(popup, TISS_BOTAO_CANCELAR_NAO
        , TISS_ROTULO_CANCELAR_NAO, "CancelarXmlTiss")
    if (ClassificarPopupCancelamentoTiss(popup) != "aviso")
        throw ErroFatal("O popup TISS mudou antes da resposta Não."
            , "CancelarXmlTiss")
    if !ClicarBotao(popup, TISS_BOTAO_CANCELAR_NAO)
        throw ErroFatal("Não consegui responder Não ao aviso de cancelamento TISS."
            , "CancelarXmlTiss")
    AguardarPopupCancelamentoTissFechar(popup)

    popup := AguardarPopupCancelamentoTiss()
    ClassificarPopupCancelamentoTiss(popup)
    ExigirBotaoCancelamentoTiss(popup, TISS_BOTAO_CANCELAR_NAO
        , "", "CancelarXmlTiss")
    if !ClicarBotao(popup, TISS_BOTAO_CANCELAR_NAO)
        throw ErroFatal("Não consegui fechar o popup seguinte do cancelamento TISS."
            , "CancelarXmlTiss")
    AguardarPopupCancelamentoTissFechar(popup)
    return "sem_xml"
}

AguardarPopupCancelamentoTiss() {
    hwnd := 0
    inicio := A_TickCount
    Loop {
        VerificarParada()
        hwnd := WinExist(MV_MODAL_MENSAGEM)
        if hwnd
            break
        hwndDesconhecido := ModalDesconhecidoCancelamentoTiss()
        if hwndDesconhecido
            throw ErroFatal("Modal desconhecido durante o cancelamento TISS: "
                WinGetTitle("ahk_id " hwndDesconhecido) ".", "CancelarXmlTiss")
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= Configuracao.TimeoutTelaMs)
            throw ErroFatal("O MV não abriu a mensagem esperada para cancelar o XML TISS."
                , "AguardarPopupCancelamentoTiss")
        Sleep(Configuracao.PollEsperaMs)
    }

    popup := "ahk_id " hwnd
    if !EsperarTelaPronta(() => WinExist(popup), popup
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutControleMs)
        throw ErroFatal("Não consegui estabilizar a mensagem de cancelamento TISS."
            , "AguardarPopupCancelamentoTiss")
    ExigirTituloPopupCancelamentoTiss(popup)
    return popup
}

ModalDesconhecidoCancelamentoTiss() {
    conhecido := WinExist(MV_MODAL_MENSAGEM)
    for hwnd in WinGetList("ahk_exe ifrun60.EXE ahk_class ui60Modal_W32") {
        if (hwnd != conhecido)
            return hwnd
    }
    return 0
}

ExigirTituloPopupCancelamentoTiss(popup) {
    hwnd := WinExist(popup)
    if !hwnd || (WinExist(MV_MODAL_MENSAGEM) != hwnd)
        throw ErroFatal("A mensagem de cancelamento TISS desapareceu.", "CancelarXmlTiss")
    try titulo := WinGetTitle(popup)
    catch TargetError
        throw ErroFatal("Não consegui ler o título da mensagem de cancelamento TISS."
            , "CancelarXmlTiss")
    if (titulo != TISS_MODAL_CANCELAR_TITULO)
        throw ErroFatal("O título da mensagem de cancelamento TISS é desconhecido."
            , "CancelarXmlTiss")
    return true
}

ClassificarPopupCancelamentoTiss(popup, timeoutMs := Configuracao.TimeoutTelaMs) {
    ExigirTituloPopupCancelamentoTiss(popup)
    imagemInfo := CaminhoImagemMv("modal_info")
    imagemAviso := CaminhoImagemMv("modal_aviso")
    indice := AguardarImagem(popup, [imagemInfo, imagemAviso], timeoutMs)
    info := AguardarImagem(popup, [imagemInfo], 0) = 1
    aviso := AguardarImagem(popup, [imagemAviso], 0) = 1
    if (indice = 0 || info = aviso)
        throw ErroFatal("A mensagem de cancelamento TISS não tem um único ícone info/aviso conhecido."
            , "ClassificarPopupCancelamentoTiss")
    if ((indice = 1) != info || (indice = 2) != aviso)
        throw ErroFatal("O ícone da mensagem de cancelamento TISS mudou durante a classificação."
            , "ClassificarPopupCancelamentoTiss")
    return info ? "info" : "aviso"
}

ExigirBotaoCancelamentoTiss(janela, classNN, rotuloEsperado, funcao) {
    try texto := ControlGetText(classNN, janela)
    catch TargetError
        throw ErroFatal("O controle " classNN " não existe no popup TISS."
            , funcao)
    try habilitado := ControlGetEnabled(classNN, janela)
    catch TargetError
        throw ErroFatal("Não consegui verificar se " classNN " está habilitado."
            , funcao)
    if !habilitado
        throw ErroFatal("O controle " classNN " está desabilitado no popup TISS."
            , funcao)
    if (rotuloEsperado = "") {
        if (Trim(texto) = "")
            throw ErroFatal("O controle " classNN " não tem um rótulo conhecido."
                , funcao)
    } else if (StrCompare(StrReplace(texto, "&")
        , StrReplace(rotuloEsperado, "&"), false) != 0) {
        throw ErroFatal("O controle " classNN " não tem o rótulo esperado: "
            rotuloEsperado ".", funcao)
    }
    return true
}

AguardarPopupCancelamentoTissFechar(popup) {
    if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControleMs)
        throw ErroFatal("A mensagem de cancelamento TISS não fechou após a resposta."
            , "CancelarXmlTiss")
    return true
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
            if (tipoPopup = "regerar") {
                regerarLotes.Push(true)
                Registrar(Configuracao.NivelRegistroDetalhe, "TISS: regerar lotes confirmado (ocorrencia " regerarLotes.Length ").")
            }
            continue
        }

        if !TrazerAFrente(janela, restante)
            throw ErroFatal("Não consegui trazer a tela TISS para frente após &1 Faturamento."
                , "AbrirPainelXml")

        if visualizarXmlClicado {
            if (AguardarImagem(janela, [imagens[3]], 0) = 1) {
                resultado := EsperarTelaPronta(() => WinExist(janela) != 0, janela
                    , Configuracao.EstabilidadeTelaMs, restante)
                Registrar(Configuracao.NivelRegistroDetalhe
                    , "TISS: XML gerado confirmado após Visualizar XML em "
                    ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
                return Map("janela", resultado, "erro_mv", erroMv, "regerar_lotes", regerarLotes)
            }
        } else {
            indice := AguardarImagem(janela, imagens, 0)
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
    indiceImagem := AguardarImagem(popup, [imagemRegerar], 0)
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
        , Configuracao.TimeoutTelaMs))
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
        ; O popup reaberto nao pode ser o de substituicao de novo nem um popup
        ; sem as imagens conhecidas: "Nao" so responde ao de sucesso.
        resultado := ResultadoPopupXml(AguardarImagem(popup
            , [CaminhoImagemTiss("substituir"), CaminhoImagemTiss("gerado_sucesso")]
            , Configuracao.TimeoutTelaMs))
        ExigirPopupXmlSucesso(resultado)
        Registrar(Configuracao.NivelRegistroDetalhe, "TISS: XML anterior substituido.")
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
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: voltando do painel XML.")
    if !ClicarBotao(janela, TISS_BOTAO_FECHAR)
        throw ErroFatal("Não consegui acionar o Voltar do painel XML.", "VoltarDoPainelXml")
    imagem := CaminhoImagemTiss("painel_gerado")
    if !AguardarAusenciaEstavel(
        () => AguardarImagem(janela, [imagem], 0)
        , Configuracao.AusenciaEstavelMs, Configuracao.TimeoutTelaMs)
        throw ErroFatal("A tela de XML não voltou da tela embarcada depois do Voltar.", "VoltarDoPainelXml")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: voltou do painel XML em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

SairDaTelaTiss(janela, assinaturaAntes) {
    inicio := A_TickCount
    Registrar(Configuracao.NivelRegistroEtapa, "TISS: saindo da tela XML.")
    FecharTelaDoMv(janela, TISS_BOTAO_FECHAR, assinaturaAntes, "XML", "SairDaTelaTiss")
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: tela XML fechada em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
}

EncerrarXmlTissSemRegistros(janela, assinaturaAntes, remessa, inicio) {
    Registrar(Configuracao.NivelRegistroErro
        , "TISS: remessa " remessa " sem registros; XML não gerado.", false)
    RegistrarFato("tiss_sem_registros", Map("remessa", remessa))
    SairDaTelaTiss(janela, assinaturaAntes)
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: remessa " remessa " sem registros; fluxo encerrado sem XML.")
    RegistrarFimFluxo("Gerar XML TISS", ((A_TickCount - inicio) & 0xFFFFFFFF)
        , "remessa=" remessa ", sem_registros")
    return ""
}
