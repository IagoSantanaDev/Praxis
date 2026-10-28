#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ..\..\lib\base\configuracao.ahk

probe_marcador := A_Temp "\Praxis\configuracao-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; Valores aprovados em 2026-10-27:
timeoutTelaAprovado := 180000
timeoutControleAprovado := 60000
estabilidadeTelaAprovada := 300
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
    if (imagens["fechamento.entrega_remessas"][1]
            != "assets\fechar_remessa\fechamento_entrega_remessas.png"
        || imagens["fechamento.entrega_remessas"][2]
            != "ImageSearch\fechamento_entrega_remessas.png"
        || Configuracao.TransparenciaImagem["fechamento_entrega_remessas.png"] != "C0C0C0")
        throw Error("Imagem de retorno do fechamento diverge do caminho ou transparencia aprovada")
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
    if (!faixa.Has("ancora") || faixa["ancora"] != "base" || faixa["altura"] != 38
        || faixa["direita"] != 404)
        throw Error("A regiao faixa_status diverge da altura e do limite horizontal aprovados")
    if (regioes["ffcv_f10_sem_alteracao.png"]["ancora"] != "base")
        throw Error("A imagem da linha de totais saiu da faixa de status")
    areaMaior := regioes["tiss_log_evento.png"]
    if (areaMaior["ancora"] != "topo" || areaMaior["topo"] != 33
        || areaMaior["altura"] != 220 || areaMaior["direita"] != 989)
        throw Error("A imagem do log do TISS deveria usar a regiao area_maior")
    regiaoRetornoFechamento := regioes["fechamento_entrega_remessas.png"]
    if (regiaoRetornoFechamento["ancora"] != areaMaior["ancora"]
        || regiaoRetornoFechamento["topo"] != areaMaior["topo"]
        || regiaoRetornoFechamento["altura"] != areaMaior["altura"]
        || regiaoRetornoFechamento["direita"] != areaMaior["direita"])
        throw Error("A imagem de retorno do fechamento saiu da regiao area_maior")
    for arquivoImagem in Configuracao.TransparenciaImagem {
        regiaoImagem := regioes[arquivoImagem]
        if (regiaoImagem["ancora"] != "topo" || regiaoImagem["topo"] != areaMaior["topo"]
            || regiaoImagem["altura"] != areaMaior["altura"]
            || regiaoImagem.Get("esquerda", 0) != areaMaior.Get("esquerda", 0)
            || regiaoImagem.Get("direita", 0) != areaMaior.Get("direita", 0))
            throw Error("A imagem com fundo curinga " arquivoImagem " saiu da regiao area_maior")
    }
    if (regioes["mv_modal_erro.png"]["ancora"] != "client")
        throw Error("O modal de erro do MV deveria usar a tela inteira")
    sinal := regioes["ffcv_remessa_sinal.png"]
    if (sinal["ancora"] != "topo" || sinal["topo"] != 134 || sinal["altura"] != 114
        || sinal["esquerda"] != 8 || sinal["direita"] != 386)
        throw Error("A regiao sinal_ffcv nao tem a medida aprovada do grid de remessas")
    for arquivoImagem in [
        "fechamento_campo_remessa.png",
        "fechamento_data_entrega.png",
        "fechamento_data_vencimento.png",
        "fechamento_lote_referencia.png",
        "ffcv_dropdown_tipo.png",
        "tiss_codigo_convenio.png"
    ] {
        regiaoImagem := regioes[arquivoImagem]
        if (regiaoImagem["ancora"] != "base" || regiaoImagem["altura"] != 38
            || regiaoImagem["direita"] != 404)
            throw Error("A imagem " arquivoImagem " deveria usar a faixa inferior")
    }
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
