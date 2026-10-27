#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ..\..\lib\base\configuracao.ahk

probe_marcador := A_Temp "\Praxis\configuracao-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; Valores aprovados (D-1, 2026-10-20; commit f184916):
timeoutTelaAprovado := 60000
timeoutControleAprovado := 30000
estabilidadeTelaAprovada := 300
timeoutTissXmlAprovado := 180000
baixaBlocosGridAprovado := 50
digitosProtocoloMinAprovado := 7
digitosContaMinAprovado := 6
digitosConvenioMinAprovado := 2
digitosConvenioMaxAprovado := 4

try {
    if (Configuracao.PastaTrabalho != A_MyDocuments "\" "Praxis")
        throw Error("Configuracao.PastaTrabalho nao resolve para a pasta de trabalho sob Documentos")
    if (Configuracao.PastaPlanilhas != Configuracao.PastaTrabalho "\Planilhas")
        throw Error("Configuracao.PastaPlanilhas nao resolve para Planilhas sob a pasta de trabalho")
    if (Configuracao.LimiteRelatoriosUnirRemessasRetidos != 5)
        throw Error("O limite de relatorios retidos de Unir Remessas diverge do valor aprovado")
    if (Configuracao.AusenciaEstavelMs != 200)
        throw Error("A duracao comum de ausencia estavel diverge do valor aprovado")
    if (Configuracao.TimeoutTelaMs != timeoutTelaAprovado
        || Configuracao.TimeoutControleMs != timeoutControleAprovado
        || Configuracao.EstabilidadeTelaMs != estabilidadeTelaAprovada
        || Configuracao.TimeoutTissXmlMs != timeoutTissXmlAprovado
        || Configuracao.BaixaBlocosGrid != baixaBlocosGridAprovado
        || Configuracao.DigitosProtocoloMin != digitosProtocoloMinAprovado
        || Configuracao.DigitosContaMin != digitosContaMinAprovado
        || Configuracao.DigitosConvenioMin != digitosConvenioMinAprovado
        || Configuracao.DigitosConvenioMax != digitosConvenioMaxAprovado)
        throw Error("Configuracao da Baixa diverge dos valores aprovados")
    if (Configuracao.TextoBaixaResumoMacro != "Baixa concluída para {quantidade} protocolo(s)."
        || Configuracao.TextoBaixaF10NaoAcionado != "Nenhuma conta nova para marcar; F10 não acionado."
        || !InStr(Configuracao.TextoBaixaContagensProtocolo, "(aprox.)"))
        throw Error("Textos da Baixa divergem dos valores aprovados")
    if (Configuracao.TextoRemessaContaInserida != "Conta {conta} inserida na remessa."
        || Configuracao.TextoRemessaContaRecusada != "Conta {conta} recusada pela tela: {motivo}."
        || Configuracao.TextoRemessaProtocoloDevolvidaConta != "Conta {conta} devolvida; não segue para remessa."
        || Configuracao.TextoRemessaPoupada != "Remessa não fechada e sem XML: houve aviso ou conta que exige ação."
        || Configuracao.TextoRemessaFechada != "Remessa fechada; entrega {entrega}, vencimento {vencimento}."
        || Configuracao.TextoRemessaXmlGerado != "XML salvo em {caminho}.")
        throw Error("Textos compartilhados de remessa divergem dos valores aprovados")
    imagens := Configuracao.CaminhosImagem
    if (imagens["mv.consulta"][1] != "assets\mv\mv_consulta.png"
        || imagens["mv.consulta"][2] != "ImageSearch\mv_consulta.png"
        || imagens["baixa.salvou"][1] != "assets\mv\mv_salvo.png"
        || imagens["baixa.salvou"][2] != "ImageSearch\mv_salvo.png"
        || Configuracao.TimeoutModalEnvioMs != 200)
        throw Error("Caminhos de imagem divergem dos layouts aprovados")
    regioes := Configuracao.RegiaoImagem
    ; Toda imagem declarada em arquivos.imagens_* precisa de regiao; o gerador
    ; exige o mesmo na V9. Aqui a conferencia e pelo contrato gerado.
    arquivosDeclarados := Map()
    for chave, caminhos in Configuracao.CaminhosImagem {
        SplitPath(caminhos[2], &arquivoImagem)
        arquivosDeclarados[arquivoImagem] := true
        if !regioes.Has(arquivoImagem)
            throw Error("RegiaoImagem nao declara a regiao de " arquivoImagem)
    }
    if (regioes.Count != arquivosDeclarados.Count)
        throw Error("RegiaoImagem tem " regioes.Count " imagem(ns); o esperado e " arquivosDeclarados.Count)
    faixa := regioes["mv_consulta.png"]
    if (!faixa.Has("ancora") || faixa["ancora"] != "base" || faixa["altura"] != 34)
        throw Error("A regiao faixa_status nao esta ancorada na base com altura 34")
    if (regioes["ffcv_f10_sem_alteracao.png"]["ancora"] != "base")
        throw Error("A imagem da linha de totais saiu da faixa de status")
    if (regioes["tiss_log_evento.png"]["ancora"] != "client")
        throw Error("A imagem do log do TISS deveria usar a tela inteira")
    sinal := regioes["ffcv_remessa_sinal.png"]["retangulo"]
    if (sinal.Length != 4 || sinal[1] != 13 || sinal[2] != 170
        || sinal[3] != 362 || sinal[4] != 242)
        throw Error("A regiao sinal_ffcv nao tem o retangulo aprovado")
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
