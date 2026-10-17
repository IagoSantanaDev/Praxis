#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ..\..\lib\base\configuracao.ahk

probe_marcador := A_Temp "\Praxis\configuracao-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (Configuracao.PastaTrabalho != A_MyDocuments "\" "Praxis")
        throw Error("Configuracao.PastaTrabalho nao resolve para a pasta de trabalho sob Documentos")
    if (Configuracao.AusenciaEstavelMs != 1000)
        throw Error("A duracao comum de ausencia estavel diverge do valor aprovado")
    if (Configuracao.TimeoutTela != 12000 || Configuracao.EstabilidadeTela != 200
        || Configuracao.TimeoutTissXmlMs != 180000
        || Configuracao.BaixaBlocosGrid != 50 || Configuracao.DigitosProtocoloMin != 7
        || Configuracao.DigitosContaMin != 6 || Configuracao.DigitosConvenioMin != 2
        || Configuracao.DigitosConvenioMax != 4)
        throw Error("Configuracao da Baixa diverge dos valores aprovados")
    if (Configuracao.TextoBaixaResumoMacro != "Baixa concluída para {quantidade} protocolo(s)."
        || Configuracao.TextoBaixaF10NaoAcionado != "Nenhuma conta nova para marcar; F10 não acionado."
        || Configuracao.TextoBaixaDevolvidasComContas != "Protocolo {protocolo}: {quantidade} contas devolvidas ({contas}); não seguem para remessa."
        || !InStr(Configuracao.TextoBaixaContagensProtocolo, "(aprox.)"))
        throw Error("Textos da Baixa divergem dos valores aprovados")
    if (Configuracao.TextoRemessaContaInserida != "Conta {conta} inserida na remessa."
        || Configuracao.TextoRemessaContaRecusada != "Conta {conta} recusada pela tela: {motivo}."
        || Configuracao.TextoRemessaPoupada != "Remessa não fechada e sem XML: houve aviso ou conta que exige ação."
        || Configuracao.TextoRemessaFechada != "Remessa fechada; entrega {entrega}, vencimento {vencimento}."
        || Configuracao.TextoRemessaXmlGerado != "XML gravado em {caminho}.")
        throw Error("Textos compartilhados de remessa divergem dos valores aprovados")
    if (Configuracao.CaminhoImagemMvConsultaSource != A_ScriptDir "\assets\mv\mv_consulta.png"
        || Configuracao.CaminhoImagemMvConsultaDistribuicao != A_ScriptDir "\ImageSearch\mv_consulta.png"
        || Configuracao.CaminhoImagemBaixaSalvouSource != A_ScriptDir "\assets\mv\mv_salvo.png"
        || Configuracao.CaminhoImagemBaixaSalvouDistribuicao != A_ScriptDir "\ImageSearch\mv_salvo.png"
        || Configuracao.TimeoutModalEnvioMs != 200)
        throw Error("Caminhos de imagem divergem dos layouts aprovados")
    if (Configuracao.VerificacaoCliqueImagemMs != 500)
        throw Error("A janela de verificacao da imagem apos o clique divergem do valor aprovado")
    if (Configuracao.TextoImpressaoAndamentoNaoApareceu
        != "A janela de andamento da impressão não apareceu em {timeout}s; a impressão pode ter ocorrido.")
        throw Error("Texto da impressao diverge do valor aprovado")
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
