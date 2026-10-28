#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o contrato da entrada sem MV: quem valida antes de tocar no MV e onde
; ela para quando o FFCV nao esta. O caminho que precisa da tela real fica
; para a rodada no MV.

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

    ; Sem FFCV, a entrada para no modulo e não chega a tocar a tela.
    semFfcv := false
    moduloAntes := MV_JANELA_FFCV
    MV_JANELA_FFCV := "ahk_id 999999"
    try {
        FecharRemessa("516837", "01/01/2026", "31/12/2026")
    } catch ErroFatal as erro {
        semFfcv := true
        if (erro.What != "GarantirModulo")
            throw Error("Entrada que abre a tela nao parou no modulo: " erro.What)
    } finally {
        MV_JANELA_FFCV := moduloAntes
    }
    if !semFfcv
        throw Error("Entrada que abre a tela rodou sem FFCV")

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

ConsultarEImprimirRelatorioDaRemessa(remessa) {
    throw Error("ConsultarEImprimirRelatorioDaRemessa nao exercitado neste probe"
        , "ConsultarEImprimirRelatorioDaRemessa")
}
