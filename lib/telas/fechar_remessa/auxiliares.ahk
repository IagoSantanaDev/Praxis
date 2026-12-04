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

; O aviso do MV compara a data com o ano vigente. As duas datas chegam aqui
; validadas por ValidarFechamento, então o recorte do ano é seguro.
DataForaDoAnoVigente(data) {
    return SubStr(data, 7, 4) != FormatTime(, "yyyy")
}

; O aviso de ano tem o mesmo título do popup final do fechamento, mas aparece
; antes do Button10, quando nenhum outro popup desse título está em jogo. O OK
; é Button1 neste estado (Window Spy de 2026-12-04).
FecharAvisoAnoFechamento(hwnd, nomeFuncao) {
    popup := "ahk_id " hwnd
    inicio := A_TickCount
    if !ClicarBotao(popup, FECHAMENTO_BOTAO_AVISO_ANO)
        throw ErroFatal("Não consegui clicar em OK no aviso de ano divergente do fechamento."
            , nomeFuncao)
    if !Aguardar(() => !WinExist(popup), Configuracao.TimeoutControleMs)
        throw ErroFatal("O aviso de ano divergente do fechamento não fechou."
            , nomeFuncao)
    Registrar(Configuracao.NivelRegistroDetalhe, "Fechamento: aviso de ano divergente fechado em "
        ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    return true
}

; A espera pelo próximo campo acontece depois do Enter de cada data. Quando a
; data é de outro ano, o aviso chega antes da imagem; fechá-lo primeiro evita
; que o modal bloqueie a varredura do campo.
AguardarCampoFechamento(janela, imagem, tratarAvisoAno, nomeFuncao) {
    if !tratarAvisoAno
        return AguardarImagem(janela, [imagem], Configuracao.TimeoutControleMs) != 0

    inicio := A_TickCount
    Loop {
        VerificarParada()
        hwndAviso := WinExist(MV_MODAL_FECHAMENTO)
        if hwndAviso {
            FecharAvisoAnoFechamento(hwndAviso, nomeFuncao)
            continue
        }
        ; A varredura curta limita o tempo com o popup aberto e dá foco para a
        ; tela antes da próxima tentativa. O catch só absorve a perda de foco
        ; enquanto o aviso existe; qualquer outra falha sobe.
        try {
            if AguardarImagem(janela, [imagem], Configuracao.VerificacaoControleMs)
                return true
        } catch ErroFatal as erro {
            if !WinExist(MV_MODAL_FECHAMENTO)
                throw erro
            continue
        }
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= Configuracao.TimeoutControleMs)
            return false
    }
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
    tipos := ["aviso", "info"]
    if !Aguardar(() => ClassificarIconeModalMv(popup, tipos, 0) != ""
        , Configuracao.TimeoutControleMs)
        throw ErroFatal("O popup do fechamento apareceu com imagem desconhecida.", "TextoPopupFechamento")
    tipo := ClassificarIconeModalMv(popup, tipos, 0)
    if (tipo = "")
        throw ErroFatal("O popup do fechamento apareceu com imagem desconhecida.", "TextoPopupFechamento")
    return tipo
}

; Uma varredura só. O prazo zero do AguardarImagem devolve 0 logo na primeira
; passagem, e a área é o client inteiro porque a posição da imagem na tela não
; foi medida.
LogDeErroVisivel(janela, imagem) {
    return AguardarImagem(janela, [imagem], 0) != 0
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
