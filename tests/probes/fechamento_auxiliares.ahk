#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o que da para provar sem MV: o contrato das duas datas e da remessa, e
; a resolucao da imagem. A gravacao no Edit1 depende da tela real do MV.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\fechar_remessa\constantes.ahk
#Include ..\..\lib\telas\fechar_remessa\auxiliares.ahk

probe_marcador := A_Temp "\Praxis\fechamento_auxiliares-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    for data in ["01/01/2026", "31/12/2025", "15/09/2026"]
        if !DataFechamentoValida(data)
            throw Error("Data valida foi recusada: " data)

    for data in ["", "1/1/2026", "01-01-2026", "01/01/26", " 01/01/2026", "01/01/2026 "
        , "aa/aa/aaaa", "01/01/2026x", "01//2026"]
        if DataFechamentoValida(data)
            throw Error("Data invalida foi aceita: " data)

    for data in [12345678, 1.0, ["01/01/2026"], ["a"]]
        if DataFechamentoValida(data)
            throw Error("Data nao textual foi aceita: " DescreverValorRecusado(data))

    anoAtual := FormatTime(, "yyyy")
    if DataForaDoAnoVigente("01/01/" anoAtual)
        throw Error("Data do ano vigente foi tratada como de outro ano")
    if !DataForaDoAnoVigente("01/01/" (anoAtual - 1))
        throw Error("Data do ano anterior nao foi tratada como de outro ano")
    if !DataForaDoAnoVigente("31/12/" (anoAtual + 1))
        throw Error("Data do ano seguinte nao foi tratada como de outro ano")

    for remessa in ["516837", "000123"]
        if !RemessaValida(remessa)
            throw Error("Remessa valida foi recusada: " remessa)

    for remessa in ["", "1", "12345", "516837,516838", "516837a", " 516837", "516837 ", "-516837"]
        if RemessaValida(remessa)
            throw Error("Remessa invalida foi aceita: " remessa)

    if !ValidarFechamento("516837", "01/01/2026", "31/12/2026")
        throw Error("Fechamento valido foi recusado")
    if !ValidarDatasFechamento("01/01/2026", "31/12/2026")
        throw Error("Datas validas foram recusadas")
    try {
        ValidarFechamento("12345", "01/01/2026", "31/12/2026")
        throw Error("Remessa curta foi aceita no fechamento")
    } catch ValueError as erro {
        if (erro.What != "ValidarFechamento" || !InStr(erro.Message, "12345")
            || !InStr(erro.Message, "no mínimo " Configuracao.DigitosRemessaMin " dígitos"))
            throw Error("Recusa de remessa curta nao identifica o campo nem o valor: " erro.Message)
    }

    ; O valor recusado vai na mensagem, com o rotulo que diz de qual data se
    ; trata: e a unica pista de quem chamou.
    try {
        ValidarFechamento("516837", "01-01-2026", "31/12/2026")
        throw Error("Data de entrega invalida foi aceita")
    } catch ValueError as erro {
        if (erro.What != "ValidarDatasFechamento"
            || !InStr(erro.Message, "data de entrega")
            || !InStr(erro.Message, "01-01-2026"))
            throw Error("Recusa da data de entrega nao identifica o campo nem o valor: " erro.Message)
    }
    try {
        ValidarDatasFechamento("01/01/2026", "31-12-2026")
        throw Error("Data de vencimento invalida foi aceita")
    } catch ValueError as erro {
        if !InStr(erro.Message, "data de vencimento")
            throw Error("Recusa da data de vencimento nao identifica o campo: " erro.Message)
    }
    try {
        ValidarFechamento("", "01/01/2026", "31/12/2026")
        throw Error("Remessa vazia foi aceita")
    } catch ValueError as erro {
        if (erro.What != "ValidarFechamento" || !InStr(erro.Message, "Remessa"))
            throw Error("Recusa da remessa nao identifica o campo: " erro.Message)
    }

    ; O que este probe pode provar e a fiacao dos dois caminhos. A resolucao
    ; depende de Configuracao.PastaAplicacao, que e A_ScriptDir: rodando daqui
    ; ela aponta para tests\probes, e um arquivo inexistente seria falha do
    ; probe e nao do codigo. Quem prova que a imagem existe e o build, que
    ; aborta quando o asset obrigatorio falta.
    caminhosLog := Configuracao.CaminhosImagem["fechamento.log_erro"]
    if (caminhosLog[1] != "assets\fechar_remessa\log_erro.png"
        || caminhosLog[2] != "ImageSearch\log_erro.png")
        throw Error("Caminhos da imagem de log de erro fora do esperado")
    caminhosLogTiss := Configuracao.CaminhosImagem["tiss_xml.log_evento"]
    if (caminhosLogTiss[1] != "assets\tiss_xml\tiss_log_evento.png"
        || caminhosLogTiss[2] != "ImageSearch\tiss_log_evento.png")
        throw Error("Caminhos da imagem de log do TISS fora do esperado")
    caminhosEntrega := Configuracao.CaminhosImagem["fechamento.data_entrega"]
    if (caminhosEntrega[1] != "assets\fechar_remessa\fechamento_data_entrega.png"
        || caminhosEntrega[2] != "ImageSearch\fechamento_data_entrega.png")
        throw Error("Caminhos da imagem de data de entrega fora do esperado")
    caminhosVencimento := Configuracao.CaminhosImagem["fechamento.data_vencimento"]
    if (caminhosVencimento[1] != "assets\fechar_remessa\fechamento_data_vencimento.png"
        || caminhosVencimento[2] != "ImageSearch\fechamento_data_vencimento.png")
        throw Error("Caminhos da imagem de data de vencimento fora do esperado")
    caminhosLote := Configuracao.CaminhosImagem["fechamento.lote_referencia"]
    if (caminhosLote[1] != "assets\fechar_remessa\fechamento_lote_referencia.png"
        || caminhosLote[2] != "ImageSearch\fechamento_lote_referencia.png")
        throw Error("Caminhos da imagem de lote em referência fora do esperado")

    FileAppend("OK: fechamento_auxiliares`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: fechamento_auxiliares")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: fechamento_auxiliares`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
