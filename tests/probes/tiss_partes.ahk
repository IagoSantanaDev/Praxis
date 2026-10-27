#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova as partes com janelas sinteticas. O MV nao esta aberto nesta maquina: o
; que da para provar e que cada passo nomeia o proprio erro, que a decisao do
; popup tem os tres desfechos e que a ausencia do painel so conta depois do
; tempo estavel. As imagens precisam estar visiveis para o ImageSearch acha-las:
; o probe copia os assets reais para o lado dele e apaga no fim, porque o
; caminho de runtime e resolvido sob A_ScriptDir e aqui isso e tests\probes.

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
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\tiss_xml\constantes.ahk
#Include ..\..\lib\telas\tiss_xml\auxiliares.ahk
#Include ..\..\lib\telas\tiss_xml\partes.ahk

probe_marcador := A_Temp "\Praxis\tiss_partes-" A_ScriptHwnd ".txt"
OnError(GravarFalhaProbe)
DirCreate(A_Temp "\Praxis")

pastaImagemProbe := A_ScriptDir "\ImageSearch"
imagemPainel := pastaImagemProbe "\tiss_xml_gerado.png"
imagemCodigoConvenio := pastaImagemProbe "\tiss_codigo_convenio.png"
imagemConsultaHabilitada := pastaImagemProbe "\mv_consulta_habilitada.png"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\tiss_xml\tiss_xml_gerado.png", imagemPainel, 1)
FileCopy(A_ScriptDir "\..\..\assets\tiss_xml\tiss_codigo_convenio.png", imagemCodigoConvenio, 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta_habilitada.png", imagemConsultaHabilitada, 1)
telaAusente := "ahk_id 999999"
falhou := false
tissProntoGui := ""
tissProntoJanela := ""
tissProntoImagem := ""
consultaHabilitadaAntesDosTabs := false

try {
    if !IniciarExecucao("tiss_partes")
        throw Error("Nao iniciou execucao de probe")

    ; Sem FFCV na maquina, a entrada para no modulo e nomeia o MV.
    moduloAusente := false
    moduloAntes := MV_JANELA_FFCV
    MV_JANELA_FFCV := "ahk_id 999999"
    try {
        GarantirModulo(MV_JANELA_FFCV, "FFCV", Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    } catch ErroFatal as erro {
        moduloAusente := true
        if (erro.What != "GarantirModulo" || !InStr(erro.Message, "FFCV"))
            throw Error("Falha do modulo nao nomeia o FFCV: " erro.Message)
    } finally {
        MV_JANELA_FFCV := moduloAntes
    }
    if !moduloAusente
        throw Error("GarantirModulo aceitou uma maquina sem FFCV")

    ; Cada passo, com uma tela que nao existe, nomeia o proprio erro. Sem esse
    ; nome, o relato da rodada nao diz onde parou.
    casos := [
        ["InformarRemessaTiss", () => InformarRemessaTiss(telaAusente, "516837")],
        ["ConsultarRemessa", () => ConsultarRemessa(telaAusente)],
        ["AbrirPainelXml", () => AbrirPainelXml(telaAusente)],
        ["GravarXml", () => GravarXml(telaAusente, "C:\XML\516837.xml")],
        ["SairDaTelaTiss", () => SairDaTelaTiss(telaAusente, Map())]
    ]
    for caso in casos {
        capturou := false
        try caso[2]()
        catch ErroFatal as erro {
            capturou := true
            if (erro.What != caso[1])
                throw Error(caso[1] " nao nomeou o proprio passo: " erro.What)
        }
        if !capturou
            throw Error(caso[1] " aceitou uma tela que nao existe")
    }

    ; A imagem da consulta so aparece apos a tela estar pronta. A espera tem de
    ; segurar os cinco Tab: o timer verifica que Edit4 continua vazio antes de
    ; mostrar a imagem, e a remessa so pode ser escrita depois dela.
    tissProntoGui := Gui("+ToolWindow", "Praxis Probe TISS Consulta Habilitada")
    for indice in [1, 2, 3, 4]
        tissProntoGui.AddEdit("x10 y" (10 + indice * 28) " w120")
    tissProntoGui.Show("w400 h700")
    tissProntoJanela := "ahk_id " tissProntoGui.Hwnd
    tissProntoImagem := imagemConsultaHabilitada
    if !TrazerAFrente(tissProntoJanela, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a janela sintetica da consulta TISS")
    SetTimer(MostrarConsultaHabilitada, -300)
    InformarRemessaTiss(tissProntoJanela, "516837")
    if !consultaHabilitadaAntesDosTabs
        throw Error("Os Tab foram enviados antes de a consulta TISS ficar habilitada")
    if (LerTexto(tissProntoJanela, TISS_CAMPO_REMESSA) != "516837")
        throw Error("InformarRemessaTiss nao escreveu a remessa depois da imagem")
    tissProntoGui.Destroy()

    ; A decisao do popup e pura: os tres indices do ImageSearch, e nada mais.
    if (ResultadoPopupXml(1) != "sobrescrever")
        throw Error("A imagem de substituicao nao virou sobrescrever")
    if (ResultadoPopupXml(2) != "sucesso")
        throw Error("A imagem de sucesso nao virou sucesso")
    for indice in [0, 3, -1] {
        if (ResultadoPopupXml(indice) != "")
            throw Error("Indice sem imagem conhecida virou desfecho: " indice)
    }

    ; O painel aparece: a imagem real exibida na janela sintetica e achada pelo
    ; ImageSearch na area Client inteira, que e a area que o fluxo usa.
    telaComPainel := Gui("+ToolWindow", "Praxis Probe TISS Painel")
    telaComPainel.BackColor := "0xFFFFFF"
    telaComPainel.AddPicture("x250 y40", imagemPainel)
    Loop 7
        telaComPainel.AddButton(, "B" A_Index)
    telaComPainel.Show("w420 h300")
    janelaComPainel := "ahk_id " telaComPainel.Hwnd
    if !TrazerAFrente(janelaComPainel, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a janela com a imagem do painel")
    if (AguardarImagem(janelaComPainel, [imagemPainel], 0) = 0)
        throw Error("A imagem do painel exibida na janela sintetica nao foi encontrada")

    ; O dispatch da imagem nova: o passo do F8 espera "codigo_convenio", e um caso
    ; trocado em CaminhoImagemTiss so apareceria na rodada no MV. O arquivo vem
    ; do mesmo asset que o fluxo usa, copiado para o lado do probe porque o
    ; caminho de runtime e resolvido sob A_ScriptDir.
    if !InStr(CaminhoImagemTiss("codigo_convenio"), "tiss_codigo_convenio.png")
        throw Error("CaminhoImagemTiss nao devolveu a imagem do codigo do convenio")
    telaComCodigoConvenio := Gui("+ToolWindow", "Praxis Probe TISS Codigo do Convenio")
    telaComCodigoConvenio.BackColor := "0xFFFFFF"
    telaComCodigoConvenio.Show("w420 h700")
    janelaComCodigoConvenio := "ahk_id " telaComCodigoConvenio.Hwnd
    WinGetClientPos(,, &_, &alturaCodigoConvenio, janelaComCodigoConvenio)
    telaComCodigoConvenio.AddPicture("x0 y" (alturaCodigoConvenio - 20), imagemCodigoConvenio)
    if !TrazerAFrente(janelaComCodigoConvenio, Configuracao.TimeoutControleMs)
        throw Error("Nao consegui ativar a janela com o codigo do convenio")
    if (AguardarImagem(janelaComCodigoConvenio, [CaminhoImagemTiss("codigo_convenio")]
        , 0) = 0)
        throw Error("A imagem do codigo do convenio nao foi encontrada na faixa inferior")
    telaComCodigoConvenio.Destroy()

    ; Com o painel na tela, o Voltar nao conclui: e o que separa "voltou" de
    ; "ainda esta aqui". AguardarImagem recusa a espera quando a janela perde o
    ; foco (imagens.ahk:52), e nesta maquina semMV o foco e roubado de tempos em
    ; tempos; por isso o passo e tentado de novo quando a falha e essa, e nao
    ; quando e a ausencia do painel.
    ; A janela sintética expõe Button1; o MV real usa o ClassNN medido.
    botaoFecharAntes := TISS_BOTAO_FECHAR
    TISS_BOTAO_FECHAR := "Button1"
    painelPresenteRecusado := false
    tentativas := 0
    while (tentativas < 3 && !painelPresenteRecusado) {
        tentativas += 1
        if !TrazerAFrente(janelaComPainel, Configuracao.TimeoutControleMs)
            throw Error("Nao consegui ativar a janela com a imagem do painel")
        try {
            VoltarDoPainelXml(janelaComPainel)
        } catch ErroFatal as erro {
            if (InStr(erro.Message, "deixou de estar ativa")) {
                Sleep(200)
                continue
            }
            painelPresenteRecusado := true
            if (erro.What != "VoltarDoPainelXml" || !InStr(erro.Message, "não voltou"))
                throw Error("Voltar com o painel na tela nao nomeou a causa: " erro.Message)
        }
    }
    if !painelPresenteRecusado
        throw Error("VoltarDoPainelXml aceitou uma tela com o painel ainda aberto")
    telaComPainel.Destroy()

    ; Sem o painel, o mesmo passo conclui, e so depois da ausencia estavel.
    telaSemPainel := Gui("+ToolWindow", "Praxis Probe TISS Sem Painel")
    telaSemPainel.BackColor := "0xFFFFFF"
    Loop 7
        telaSemPainel.AddButton(, "B" A_Index)
    telaSemPainel.Show("w420 h300")
    janelaSemPainel := "ahk_id " telaSemPainel.Hwnd
    inicio := A_TickCount
    Concluiu := false
    tentativas := 0
    while (tentativas < 3 && !concluiu) {
        tentativas += 1
        if !TrazerAFrente(janelaSemPainel, Configuracao.TimeoutControleMs)
            throw Error("Nao consegui ativar a janela sem o painel")
        inicio := A_TickCount
        try {
            VoltarDoPainelXml(janelaSemPainel)
            concluiu := true
        } catch ErroFatal as erro {
            if (InStr(erro.Message, "deixou de estar ativa")) {
                Sleep(200)
                continue
            }
            throw Error("Voltar sem o painel nao concluiu: " erro.Message)
        }
    }
    if !concluiu
        throw Error("VoltarDoPainelXml nao concluiu sem o painel na tela apos " tentativas " tentativas")
    decorrido := A_TickCount - inicio
    if (decorrido < Configuracao.AusenciaEstavelMs)
        throw Error("O Voltar concluiu antes da ausencia estavel: " decorrido " ms")
    telaSemPainel.Destroy()
    TISS_BOTAO_FECHAR := botaoFecharAntes

    ; A prova de gravacao: arquivo ausente nao conta, arquivo reescrito conta.
    caminhoProbe := A_Temp "\Praxis\tiss_partes-" A_ScriptHwnd ".xml"
    gravacaoRecusada := false
    try {
        ConfirmarGravacaoDoXml(caminhoProbe, "")
    } catch ErroFatal as erro {
        gravacaoRecusada := true
        if (erro.What != "ConfirmarGravacaoDoXml" || !InStr(erro.Message, "não foi gravado"))
            throw Error("Arquivo ausente nao nomeou a causa: " erro.Message)
    }
    if !gravacaoRecusada
        throw Error("ConfirmarGravacaoDoXml aceitou um arquivo inexistente")

    FileAppend("<conteudo>", caminhoProbe, "UTF-8")
    ; Sem hora anterior, o arquivo novo conta: e o que o fluxo mede antes de
    ; acionar Visualizar XML. A reescrita dentro do mesmo segundo e prova do
    ; relatorio_fluxo, que cobre a mesma funcao compartilhada.
    if !ConfirmarGravacaoDoXml(caminhoProbe, "")
        throw Error("ConfirmarGravacaoDoXml recusou um arquivo recem gravado")
    antes := DataGravacaoPrecisa(caminhoProbe)
    if (GravacaoAtualizada(caminhoProbe, antes))
        throw Error("Arquivo sem reescrita contou como gravacao nova")
    FileDelete(caminhoProbe)

    FileAppend("OK: tiss_partes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    GravarFalhaProbe(erro)
} finally {
    ; A pasta dos assets inteira, recursiva: apagar os PNG por nome deixava a
    ; pasta vazia dentro do repositório, e a lista de nomes quebra a cada
    ; renome de imagem (1.54).
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp(falhou ? 1 : 0)

MsgBox(falhou ? "FAIL: tiss_partes" : "OK: tiss_partes")
ExitApp()

; Só grava o marcador: sair daqui com ExitApp pularia o bloco finally e deixaria
; a imagem copiada dentro do repositorio.
GravarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: tiss_partes`n" detalhe "`n", probe_marcador, "UTF-8")
}

MostrarConsultaHabilitada() {
    global tissProntoGui, tissProntoJanela, tissProntoImagem
    global consultaHabilitadaAntesDosTabs
    consultaHabilitadaAntesDosTabs := LerTexto(tissProntoJanela, TISS_CAMPO_REMESSA) = ""
    tissProntoGui.AddPicture("x0 y666", tissProntoImagem)
}
