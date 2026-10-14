#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o contrato das duas entradas sem MV: quem valida antes de tocar no MV,
; quem abre a tela e quem não, e o que cada uma devolve. O caminho comum
; depende da tela real e fica para a rodada no MV.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\janela_impressao\auxiliares.ahk
#Include ..\..\lib\telas\janela_impressao\partes.ahk
#Include ..\..\lib\telas\janela_impressao\fluxo.ahk
#Include ..\..\lib\telas\fechar_remessa\constantes.ahk
#Include ..\..\lib\telas\fechar_remessa\auxiliares.ahk
#Include ..\..\lib\telas\fechar_remessa\partes.ahk
#Include ..\..\lib\telas\fechar_remessa\fluxo.ahk

probe_marcador := A_Temp "\Praxis\fechamento_fluxo-" A_ScriptHwnd ".txt"
OnError(GravarFalhaProbe)
DirCreate(A_Temp "\Praxis")
falhou := false

try {
    if !IniciarExecucao("fechamento_fluxo")
        throw Error("Nao iniciou execucao de probe")

    ; A entrada que abre a tela recusa entrada invalida antes do FFCV: se ela
    ; esperasse o modulo, uma data errada so apareceria depois da espera.
    casosRecusados := [
        ["remessa vazia", () => FecharRemessa("", "01/01/2026", "31/12/2026")],
        ["remessa com letra", () => FecharRemessa("516a37", "01/01/2026", "31/12/2026")],
        ["data de entrega", () => FecharRemessa("516837", "01-01-2026", "31/12/2026")],
        ["data de vencimento", () => FecharRemessa("516837", "01/01/2026", "31-12-2026")],
        ["data nao textual", () => FecharRemessa("516837", 20260101, "31/12/2026")]
    ]
    for caso in casosRecusados {
        recitou := false
        try caso[2]()
        catch ValueError as erro {
            recitou := true
            if (erro.What != "ValidarFechamento" && erro.What != "ValidarDatasFechamento")
                throw Error(caso[1] " foi recusada fora da validacao: " erro.What)
        }
        if !recitou
            throw Error("Entrada aceita o caso invalido: " caso[1])
    }

    ; A entrada da tela ja aberta valida as datas e so depende do FFCV.
    casosAberta := [
        ["data de entrega", () => FecharRemessaAberta("01-01-2026", "31/12/2026")],
        ["data de vencimento", () => FecharRemessaAberta("01/01/2026", "31-12-2026")]
    ]
    for caso in casosAberta {
        recitou := false
        try caso[2]()
        catch ValueError as erro {
            recitou := true
            if (erro.What != "ValidarDatasFechamento")
                throw Error(caso[1] " foi recusada fora da validacao: " erro.What)
        }
        if !recitou
            throw Error("Entrada da tela aberta aceitou o caso invalido: " caso[1])
    }

    ; Sem FFCV, as duas entradas param no modulo — e nenhuma delas chega a
    ; tocar a tela. O nome do passo e o mesmo nos dois casos.
    semFfcv := false
    try {
        FecharRemessa("516837", "01/01/2026", "31/12/2026")
    } catch ErroFatal as erro {
        semFfcv := true
        if (erro.What != "GarantirModulo")
            throw Error("Entrada que abre a tela nao parou no modulo: " erro.What)
    }
    if !semFfcv
        throw Error("Entrada que abre a tela rodou sem FFCV")

    semFfcvAberta := false
    try {
        FecharRemessaAberta("01/01/2026", "31/12/2026")
    } catch ErroFatal as erro {
        semFfcvAberta := true
        if (erro.What != "GarantirModulo" && erro.What != "GarantirJanelaFechamento")
            throw Error("Entrada da tela aberta nao parou no modulo: " erro.What)
    }
    if !semFfcvAberta
        throw Error("Entrada da tela aberta rodou sem FFCV")

    ; A opção de copiar não muda a validação: com ela desligada, a entrada
    ; continua recusando data inválida antes de qualquer leitura do campo.
    semCopiarRecusou := false
    try {
        FecharRemessaAberta("01-01-2026", "31/12/2026", false)
    } catch ValueError {
        semCopiarRecusou := true
    }
    if !semCopiarRecusou
        throw Error("Sem copiar, a entrada deixou de validar as datas")

    FileAppend("OK: fechamento_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    GravarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: fechamento_fluxo" : "OK: fechamento_fluxo")
ExitApp()

GravarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: fechamento_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
}