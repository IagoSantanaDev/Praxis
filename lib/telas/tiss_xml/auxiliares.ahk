; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Validacao do fluxo antes de tocar no MV e resolucao das imagens da tela.
; O nome do XML deriva da remessa; a pasta vem de Configuracao.PastaXml.

CaminhoXml(remessa) {
    if !RemessaValida(remessa)
        throw ValueError("Remessa inválida para gerar o XML: use somente dígitos e no mínimo "
            Configuracao.DigitosRemessaMin " dígitos (recebido: "
            DescreverValorRecusado(remessa) ")", "CaminhoXml", remessa)
    return Configuracao.PastaXml "\" remessa ".xml"
}

; Criada antes do MV ser tocado: pasta ausente faz o MV recusar o caminho sem
; devolver sinal, e o .xml nao seria gravado. O núcleo recebe a pasta porque
; Configuracao.PastaXml é somente leitura e um probe não pode redirecioná-la,
; o mesmo motivo de IniciarRegistroNaPasta.
PrepararPastaXml() {
    return PrepararPastaXmlEm(Configuracao.PastaXml)
}

PrepararPastaXmlEm(pasta) {
    if (pasta is String) && Trim(pasta) != "" {
        if DirExist(pasta)
            return true
        if DirCreate(pasta) || DirExist(pasta)
            return true
        throw ErroFatal("Não consegui criar a pasta " pasta
            " para gravar o XML da remessa.", "PrepararPastaXmlEm")
    }
    throw ValueError("Pasta de XML inválida (recebido: "
        DescreverValorRecusado(pasta) ")", "PrepararPastaXmlEm", pasta)
}

; Cada imagem nomeia o que prova, não a tela em que aparece. A região de busca
; vem da configuração por arquivo e é calculada do Client na hora da busca.
CaminhoImagemTiss(tipo) {
    return CaminhoImagemConfigurada("tiss_xml", tipo
        , "Imagem da tela de XML desconhecida", "CaminhoImagemTiss")
}

ResultadoTelaFaturamento(indice) {
    switch indice {
        case 1: return Map("estado", "tela_tiss", "erro_mv", false)
        case 2: return Map("estado", "log_evento", "erro_mv", true)
        case 3: return Map("estado", "xml_gerado", "erro_mv", false)
        default: return Map("estado", "", "erro_mv", false)
    }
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
        if (AguardarImagem(janela, [imagem], 0) != 1)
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

ClassificarPopupXml(popup, timeoutMs) {
    return ResultadoPopupXml(AguardarImagem(popup, [
        CaminhoImagemTiss("substituir"),
        CaminhoImagemTiss("gerado_sucesso")
    ], timeoutMs))
}

; Depois de "Substituir", o MV abre um segundo popup que precisa ser de sucesso
; para a resposta "Não" fazer sentido. Um popup de substituição repetido ou
; vazio significa que o roteiro saiu do previsto: parar nomeando o desfecho e
; melhor do que clicar "Não" e seguir com um XML que talvez não tenha sido
; gravado.
ExigirPopupXmlSucesso(resultado) {
    if (resultado != "sucesso")
        throw ErroFatal("O popup depois de substituir o XML nao e o de sucesso; veio "
            DescreverValorRecusado(resultado) ".", "TratarPopupDoXml")
    return true
}
