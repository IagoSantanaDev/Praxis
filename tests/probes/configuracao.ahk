#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ..\..\lib\base\configuracao.ahk

probe_marcador := A_Temp "\Praxis\configuracao-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (Configuracao.PastaTrabalho != A_MyDocuments "\" "Praxis")
        throw Error("Configuracao.PastaTrabalho nao resolve para a pasta de trabalho sob Documentos")
    if (Configuracao.BaixaTimeoutTela != 12000 || Configuracao.BaixaEstabilidadeTela != 200
        || Configuracao.BaixaBlocosGrid != 50 || Configuracao.BaixaDigitosProtocoloMin != 7
        || Configuracao.BaixaDigitosContaMin != 6 || Configuracao.BaixaDigitosConvenioMin != 2
        || Configuracao.BaixaDigitosConvenioMax != 4)
        throw Error("Configuracao da Baixa diverge dos valores aprovados")
    if (Configuracao.TextoBaixaResumoMacro != "Baixa concluída para {quantidade} protocolo(s)."
        || Configuracao.TextoBaixaF10NaoAcionado != "Nenhuma conta nova para marcar; F10 não acionado."
        || Configuracao.TextoBaixaDevolvidaConta != "Conta devolvida"
        || Configuracao.TextoBaixaDevolvidasComContas != "Protocolo {protocolo}: {quantidade} contas devolvidas ({contas}); não seguem para remessa."
        || !InStr(Configuracao.TextoBaixaContagensProtocolo, "(aprox.)"))
        throw Error("Textos da Baixa divergem dos valores aprovados")
    if (Configuracao.CaminhoImagemBaixaConsultaSource != A_ScriptDir "\assets\baixa_documentos\baixa_consulta.png"
        || Configuracao.CaminhoImagemBaixaConsultaDistribuicao != A_ScriptDir "\ImageSearch\baixa_consulta.png"
        || Configuracao.CaminhoImagemBaixaSalvouSource != A_ScriptDir "\assets\baixa_documentos\baixa_salvou.png"
        || Configuracao.CaminhoImagemBaixaSalvouDistribuicao != A_ScriptDir "\ImageSearch\baixa_salvou.png")
        throw Error("Caminhos de imagem da Baixa divergem dos layouts aprovados")
    FileAppend("OK: configuracao`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: configuracao")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: configuracao`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
