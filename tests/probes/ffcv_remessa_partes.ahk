#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova as partes da tela de manutencao de remessa com janelas sinteticas. O
; MV nao esta aberto nesta maquina, entao o que depende dele fica sem prova e
; este arquivo diz o que sobrou.
;
; As imagens precisam estar visiveis para o ImageSearch acha-las: o probe copia
; os assets reais para o lado dele pelo nome de distribuicao e apaga no fim.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\telas\ffcv_remessa\constantes.ahk
#Include ..\..\lib\telas\ffcv_remessa\auxiliares.ahk
#Include ..\..\lib\telas\ffcv_remessa\partes.ahk

probe_marcador := A_Temp "\Praxis\ffcv_remessa_partes-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

pastaImagemProbe := A_ScriptDir "\ImageSearch"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_consulta_habilitada.png"
    , pastaImagemProbe "\ffcv_consulta_habilitada.png", 1)

janelasAbertas := []
falhou := false

try {
    if !IniciarExecucao("ffcv_remessa_partes")
        throw Error("Nao iniciou execucao de probe")

    ; Sem FFCV na maquina, a entrada para no modulo e nomeia a causa.
    semModulo := false
    try {
        GarantirJanelaRemessa()
    } catch ErroFatal as erro {
        semModulo := true
        if !InStr(erro.Message, "não está aberto")
            throw Error("FFCV ausente nao nomeou a causa: " erro.Message)
    }
    if !semModulo
        throw Error("GarantirJanelaRemessa aceitou uma maquina sem FFCV")

    ; Popup de conta: os quatro controles definem presenca.
    telaComPopup := Gui("+ToolWindow", "Praxis Probe Popup Conta")
    telaComPopup.BackColor := "0xFFFFFF"
    telaComPopup.Add("Edit")
    telaComPopup.AddComboBox().Add(["Ambulatorial", "Hospitalar"])
    telaComPopup.AddComboBox().Add(["DESLIGADO", "3 OF 9 BARCODE"])
    telaComPopup.AddButton(, "Retorna")
    telaComPopup.AddButton(, "Confirma")
    telaComPopup.Show("w420 h260")
    janelaComPopup := "ahk_id " telaComPopup.Hwnd
    janelasAbertas.Push(telaComPopup)
    TrazerAFrente(janelaComPopup, Configuracao.TimeoutControle)

    if !PopupContaTemControles(janelaComPopup)
        throw Error("Os quatro controles do popup nao foram reconhecidos")
    if !PopupContaAberto(janelaComPopup)
        throw Error("Popup com os quatro controles nao foi reconhecido como aberto")

    ; Janela que tem o botao da tela, sem os controles do popup.
    telaComBotaoInserir := Gui("+ToolWindow", "Praxis Probe Botao Inserir")
    telaComBotaoInserir.BackColor := "0xFFFFFF"
    for numeroBotao in [1, 2, 3, 4, 5, 6, 7, 8, 9]
        telaComBotaoInserir.AddButton(, "Botao " numeroBotao)
    telaComBotaoInserir.AddButton(, "Inserir Conta")
    telaComBotaoInserir.Show("w420 h260")
    janelaComBotaoInserir := "ahk_id " telaComBotaoInserir.Hwnd
    janelasAbertas.Push(telaComBotaoInserir)
    TrazerAFrente(janelaComBotaoInserir, Configuracao.TimeoutControle)

    ; Janela sem popup: e o mesmo que a ausencia estavel do FecharPopupConta
    ; mede.
    telaVazia := Gui("+ToolWindow", "Praxis Probe Sem Popup")
    telaVazia.BackColor := "0xFFFFFF"
    telaVazia.Show("w420 h260")
    janelaVazia := "ahk_id " telaVazia.Hwnd
    janelasAbertas.Push(telaVazia)
    TrazerAFrente(janelaVazia, Configuracao.TimeoutControle)
    if PopupContaAberto(janelaVazia)
        throw Error("Janela sem popup foi reconhecida como popup aberto")

    ; A tela inteira e reconhecida pelo botao "Inserir Conta", e nao pelos
    ; controles do popup: os dois aparecem e somem juntos, e usar os do popup
    ; como chegada faria a tela nunca parecer pronta, porque o popup ainda nao
    ; abriu. E o inverso tambem vale.
    if (TelaRemessaPresente(janelaVazia))
        throw Error("Janela sem o botao Inserir Conta foi reconhecida como a manutencao de remessa")
    if (TelaRemessaPresente(janelaComPopup))
        throw Error("Janela so com os controles do popup foi reconhecida como a manutencao de remessa")
    if !TelaRemessaPresente(janelaComBotaoInserir)
        throw Error("Janela com o botao Inserir Conta nao foi reconhecida como a manutencao de remessa")

    ; A chegada e o botao mais a troca na contagem de controles. O MV troca de
    ; tela no mesmo HWND, entao a contagem e o que separa "a tela abriu" de "a
    ; tela ja estava aberta antes do atalho".
    controlesBotao := WinGetControlsHwnd(janelaComBotaoInserir).Length
    if !ChegadaDaTelaRemessa(janelaComBotaoInserir, controlesBotao - 1)
        throw Error("Chegada nao reconheceu a tela que tem o botao e mudou de controles")
    if ChegadaDaTelaRemessa(janelaComBotaoInserir, controlesBotao)
        throw Error("Chegada reconheceu a tela sem nenhuma troca de controles")
    if ChegadaDaTelaRemessa(janelaVazia, 0)
        throw Error("Chegada reconheceu uma tela sem o botao da manutencao de remessa")
    if ChegadaDaTelaRemessa(janelaComPopup, 0)
        throw Error("Chegada reconheceu uma tela so com os controles do popup")

    ; A volta da tela e comparada com a assinatura, e nao com o botao: o
    ; Button10 esta sempre la, entao esperar por ele passaria no primeiro
    ; instante. Uma janela com o mesmo numero de controles e outro titulo e a
    ; que representa a outra tela aberta.
    campos := ["hwnd", "classe", "titulo", "controles"]
    assinaturaAntes := AssinaturaTela(janelaComBotaoInserir, campos)
    if !TelaRemessaVoltou(janelaComBotaoInserir, assinaturaAntes)
        throw Error("Volta da tela nao reconheceu a tela que nao mudou")

    ; Mesma contagem de controles e mesmo botao Inserir Conta, mas outro titulo:
    ; e o relatorio de atendimentos aberto. Se a volta fosse checada so pelo
    ; botao, ela passaria nesta janela e o fluxo fecharia a tela errada.
    telaDoRelatorio := Gui("+ToolWindow", "Praxis Probe Relatorio de Atendimentos")
    telaDoRelatorio.BackColor := "0xFFFFFF"
    for numeroBotao in [1, 2, 3, 4, 5, 6, 7, 8, 9]
        telaDoRelatorio.AddButton(, "Botao " numeroBotao)
    telaDoRelatorio.AddButton(, "Inserir Conta")
    telaDoRelatorio.Show("w420 h260")
    janelaDoRelatorio := "ahk_id " telaDoRelatorio.Hwnd
    janelasAbertas.Push(telaDoRelatorio)
    TrazerAFrente(janelaDoRelatorio, Configuracao.TimeoutControle)
    if (WinGetControlsHwnd(janelaDoRelatorio).Length
        != WinGetControlsHwnd(janelaComBotaoInserir).Length)
        throw Error("O fixture do relatorio tem outra contagem de controles e nao isola o titulo")
    if TelaRemessaVoltou(janelaDoRelatorio, assinaturaAntes)
        throw Error("Volta da tela reconheceu o relatorio como se fosse a manutencao de remessa")


    ; Retorna sem fechar nada e fatal: e o que impede o fluxo de seguir como se
    ; o popup tivesse saido.
    popupPreso := false
    try {
        FecharPopupConta(janelaComPopup)
    } catch ErroFatal {
        popupPreso := true
    }
    if !popupPreso
        throw Error("FecharPopupConta aceitou um popup que continuou aberto")

    ; Desfecho aceito pelo campo vazio: e a prova de que o MV aceitou a conta.
    inicio := A_TickCount
    desfecho := AguardarDesfechoConta(janelaComPopup, "123456", "Edit1")
    decorrido := A_TickCount - inicio
    if (desfecho["status"] != "aceita")
        throw Error("Conta com campo vazio nao foi lida como aceita: " desfecho["status"])
    if (decorrido < FFCV_REMESSA_CONTA_CAMPO_VAZIO_MS)
        throw Error("Campo vazio aceito antes da estabilidade: " decorrido " ms")

    ; Desfecho aceito so pelo popup estavel, com o campo ainda cheio. Aqui o
    ; piso de tempo e o que segura a conclusao: logo depois do clique o popup
    ; continua aberto, e sem o piso a espera passaria no primeiro instante.
    EscreverTexto(janelaComPopup, "Edit1", "999999")
    inicio := A_TickCount
    desfechoEstavel := AguardarDesfechoConta(janelaComPopup, "123456", "Edit1")
    decorridoPiso := A_TickCount - inicio
    if (desfechoEstavel["status"] != "aceita")
        throw Error("Popup estavel nao foi lido como aceita: " desfechoEstavel["status"])
    if (decorridoPiso < FFCV_REMESSA_CONTA_PRONTO_MIN_MS)
        throw Error("Popup estavel aceito antes do piso de tempo: " decorridoPiso " ms")

    ; Desfecho incerto: popup ausente E campo da conta com texto. O campo
    ; precisa existir e estar preenchido de proposito: LerTexto devolve string
    ; vazia quando o controle nao existe, e um campo inexistente seria lido
    ; como "campo vazio", ou seja, como conta aceita.
    telaSemPopupComCampo := Gui("+ToolWindow", "Praxis Probe Sem Popup Com Campo")
    telaSemPopupComCampo.BackColor := "0xFFFFFF"
    telaSemPopupComCampo.Add("Edit")
    telaSemPopupComCampo.Show("w420 h260")
    janelaSemPopupComCampo := "ahk_id " telaSemPopupComCampo.Hwnd
    janelasAbertas.Push(telaSemPopupComCampo)
    TrazerAFrente(janelaSemPopupComCampo, Configuracao.TimeoutControle)
    EscreverTexto(janelaSemPopupComCampo, "Edit1", "123456")
    if PopupContaAberto(janelaSemPopupComCampo)
        throw Error("Janela so com Edit foi reconhecida como popup aberto")

    desfechoIncerto := false
    try {
        AguardarDesfechoConta(janelaSemPopupComCampo, "123456", "Edit1")
    } catch ErroFatal {
        desfechoIncerto := true
    }
    if !desfechoIncerto
        throw Error("Conta em estado incerto foi aceita como se tivesse desfecho")

    ; Os dois dropdowns, escolhidos por texto e confirmados por releitura.
    if !ConfigurarPopupConta(janelaComPopup, "ambulatorio")
        throw Error("ConfigurarPopupConta recusou um tipo valido")
    if (LerEscolhaCombo(janelaComPopup, FFCV_REMESSA_COMBO_BARCODE) != FFCV_REMESSA_COMBO_BARCODE_TEXTO)
        throw Error("Dropdown de codigo de barras nao ficou no valor aprovado")
    if (LerEscolhaCombo(janelaComPopup, FFCV_REMESSA_COMBO_TIPO) != "Ambulatorial")
        throw Error("Dropdown de tipo nao ficou no rotulo do ambulatorial")

    ; Combo que nao tem o rotulo do internamento: erro nomeado, nao escolha
    ; silenciosa. O combo anterior tem os dois rotulos, entao nao serviria aqui.
    telaSemOpcao := Gui("+ToolWindow", "Praxis Probe Combo Sem Opcao")
    telaSemOpcao.BackColor := "0xFFFFFF"
    telaSemOpcao.Add("Edit")
    telaSemOpcao.AddComboBox().Add(["Ambulatorial"])
    telaSemOpcao.AddComboBox().Add(["DESLIGADO", "3 OF 9 BARCODE"])
    telaSemOpcao.AddButton(, "Retorna")
    telaSemOpcao.AddButton(, "Confirma")
    telaSemOpcao.Show("w420 h260")
    janelaSemOpcao := "ahk_id " telaSemOpcao.Hwnd
    janelasAbertas.Push(telaSemOpcao)
    TrazerAFrente(janelaSemOpcao, Configuracao.TimeoutControle)

    comboSemOpcao := false
    try {
        ConfigurarPopupConta(janelaSemOpcao, "internamento")
    } catch ErroFatal as erro {
        comboSemOpcao := true
        if !InStr(erro.Message, "Hospitalar")
            throw Error("Rotulo ausente nao nomeou a opcao pedida: " erro.Message)
    }
    if !comboSemOpcao
        throw Error("ConfigurarPopupConta aceitou um rotulo que o combo nao tem")

    ; A tela sem o botao W3223 para no primeiro passo. O ramo "a imagem da consulta
    ; habilitada nao apareceu" nao e alcancavel aqui: um Gui do AutoHotkey nao
    ; tem controle ClassNN ui60Viewcore_W3223, e sem o clique o passo nem chega
    ; na espera. Fica para a rodada no MV.
    consultaRecusada := false
    try {
        HabilitarConsulta(janelaVazia)
    } catch ErroFatal {
        consultaRecusada := true
    }
    if !consultaRecusada
        throw Error("HabilitarConsulta seguiu em uma tela sem o botao da consulta")

    FileAppend("OK: ffcv_remessa_partes`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    RegistrarFalhaProbe(erro)
} finally {
    for tela in janelasAbertas {
        if WinExist("ahk_id " tela.Hwnd)
            try WinClose("ahk_id " tela.Hwnd)
    }
    for nomeImagem in ["ffcv_consulta_habilitada.png"] {
        if FileExist(pastaImagemProbe "\" nomeImagem)
            FileDelete(pastaImagemProbe "\" nomeImagem)
    }
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe)
}

ExitApp(falhou ? 1 : 0)

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalle .= " " erro
    FileAppend("FAIL: ffcv_remessa_partes`n" detalhe "`n", probe_marcador, "UTF-8")
}