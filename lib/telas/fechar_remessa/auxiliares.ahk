; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

CaminhoImagemFechamento(tipo) {
    mensagem := "Imagem de fechamento desconhecida (recebido: " DescreverValorRecusado(tipo) ")"
    return CaminhoImagemConfigurada("fechamento", tipo
        , mensagem, "CaminhoImagemFechamento")
}

CaminhoImagemLogErro() {
    return CaminhoImagemFechamento("log_erro")
}

; Entrada recusada antes de o MV ser tocado. Data errada e fechamento errado,
; e o MV aceita o texto que receber sem devolver sinal.
ValidarFechamento(remessa, dataEntrega, dataVencimento) {
    ValidarDatasFechamento(dataEntrega, dataVencimento)
    if !RemessaValida(remessa)
        throw ValueError("Remessa inválida para o fechamento: use somente dígitos e no mínimo "
            Configuracao.DigitosRemessaMin " dígitos (recebido: "
            DescreverValorRecusado(remessa) ")", "ValidarFechamento", remessa)
    return true
}

; ValidarDatasFechamento mora em base/execucao/identificadores.ahk (mesma regra,
; mais de um consumidor). Aqui ficou apenas o chamador ValidarFechamento.

; Só o formato. Dia e mes impossiveis são problema do MV, que recusa a data na
; tela; o que o fluxo precisa é não levar texto livre para o campo.
; A regra em si mora em base/execucao/identificadores.ahk, ao lado de
; `ContaValida` e `RemessaValida`, porque o macro de remessa por protocolo
; tambem precisa dela.

; O Forms nao expoe texto confiavel por WinGetText; os dois resultados sao
; identificados pelas imagens. Popup sem uma das imagens conhecidas e fatal.
TextoPopupFechamento(popup) {
    if !WinExist(popup)
        throw ErroFatal("O popup do fechamento não está mais na tela.", "TextoPopupFechamento")
    ; O popup precisa aparecer, receber foco e estabilizar antes da leitura:
    ; a imagem de varredura unica nao acha um popup que acabou de aparecer.
    EsperarTelaPronta(() => WinExist(popup), popup
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutControleMs)
    area := AreaCliente(popup)
    aviso := [CaminhoImagemMv("modal_aviso")]
    info := [CaminhoImagemMv("modal_info")]
    if !Aguardar(() => AguardarImagem(popup, aviso, area, 0)
        || AguardarImagem(popup, info, area, 0), Configuracao.TimeoutControleMs)
        throw ErroFatal("O popup do fechamento apareceu com imagem desconhecida.", "TextoPopupFechamento")
    if AguardarImagem(popup, aviso, area, 0)
        return "aviso"
    if AguardarImagem(popup, info, area, 0)
        return "info"
    throw ErroFatal("O popup do fechamento apareceu com imagem desconhecida.", "TextoPopupFechamento")
}

; Uma varredura só. O prazo zero do AguardarImagem devolve 0 logo na primeira
; passagem, e a área é o client inteiro porque a posição da imagem na tela não
; foi medida.
LogDeErroVisivel(janela, imagem) {
    return AguardarImagem(janela, [imagem], AreaCliente(janela), 0) != 0
}

EstadoBotaoAtendimentos(janela) {
    return EstadoBotaoPorTexto(janela, FECHAMENTO_ROTULO_ATENDIMENTOS)
}

EstadoBotaoAtendimentosEstavel(janela) {
    inicio := A_TickCount
    estadoAnterior := ""
    estadoDesde := 0
    Loop {
        VerificarParada()
        estado := EstadoBotaoAtendimentos(janela)
        if (estado = "") {
            estadoAnterior := ""
            estadoDesde := 0
        } else if (estado != estadoAnterior) {
            estadoAnterior := estado
            estadoDesde := A_TickCount
        } else if (((A_TickCount - estadoDesde) & 0xFFFFFFFF) >= Configuracao.EstabilidadeTelaMs) {
            return estado
        }
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= Configuracao.TimeoutTelaMs)
            return ""
        Sleep(Configuracao.PollEsperaMs)
    }
}
