#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\vendor\JSON.ahk
#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\lib\infra\catalogo.ahk
#Include ..\..\lib\macros\baixa_documentos\manifesto.ahk
#Include ..\..\lib\macros\remessa_protocolo\manifesto.ahk
#Include ..\..\lib\macros\protocolacao_documentos\manifesto.ahk
#Include ..\..\lib\macros\fechar_e_xml\manifesto.ahk
#Include ..\..\lib\macros\unir_remessas\manifesto.ahk

probe_marcador := A_Temp "\Praxis\manifesto_dicas_minimos-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    ConferirDicaConfigurada(
        ManifestoMacroBaixaDocumentos(), "protocolos",
        Configuracao.DigitosProtocoloMin, "protocolo")
    ConferirDicaConfigurada(
        ManifestoMacroRemessaProtocolo(), "protocolos",
        Configuracao.DigitosProtocoloMin, "protocolo")
    ConferirDicaConfigurada(
        ManifestoMacroProtocolacaoDocumentos(), "remessas",
        Configuracao.DigitosRemessaMin, "remessa")
    ConferirDicaConfigurada(
        ManifestoMacroFecharEGerarXml(), "remessas",
        Configuracao.DigitosRemessaMin, "remessa")
    ConferirDicaConfigurada(
        ManifestoMacroUnirRemessas(), "remessas",
        Configuracao.DigitosRemessaMin, "remessa")

    FileAppend("OK: manifesto_dicas_minimos`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: manifesto_dicas_minimos")
ExitApp()

ConferirDicaConfigurada(manifesto, id, minimo, sujeito) {
    macro := CatalogoParaUI(MontarCatalogo([manifesto]))[1]
    esperado := "Mínimo " minimo " dígitos por " sujeito "; separe por vírgula."
    for parametro in macro["parametros"] {
        if (parametro["id"] = id) {
            dica := parametro["dica"]
            if (Type(dica) != "String" || dica != esperado)
                throw Error("Dica divergente para " manifesto["id"]
                    ": recebido " dica ", esperado " esperado)
            return
        }
    }
    throw Error("Parametro ausente no catalogo: " id, "ConferirDicaConfigurada", id)
}

ExecutarMacroBaixaDocumentos(parametros) {
}

ExecutarMacroRemessaProtocolo(parametros) {
}

ExecutarMacroProtocolacaoDocumentos(parametros) {
}

ExecutarMacroFecharEGerarXml(parametros) {
}

ExecutarMacroUnirRemessas(parametros) {
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: manifesto_dicas_minimos`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
