#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova as partes da tela de manutencao de remessa com janelas sinteticas. O
; que depende do MV real fica sem prova e este arquivo diz o que sobrou.
;
; As imagens precisam estar visiveis para o ImageSearch acha-las: o probe copia
; os assets reais para o lado dele pelo nome de distribuicao e apaga no fim.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\captura.ahk
#Include ..\..\lib\telas\ffcv_remessa\constantes.ahk
#Include ..\..\lib\telas\ffcv_remessa\auxiliares.ahk
#Include ..\..\lib\telas\ffcv_remessa\partes.ahk

probe_marcador := A_Temp "\Praxis\ffcv_remessa_partes-" A_ScriptHwnd ".txt"
probe_etapa := "inicio"
timersPopupProbe := []
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

if (A_Args.Length && A_Args[1] = "popup-waits-synthetic") {
    falhouEsperaPopup := false
    try {
        if !IniciarExecucao("ffcv_remessa_popup_waits_synthetic")
            throw Error("Nao iniciou execucao de probe")

        ProvarAberturaPopupComImagemAtrasada()
        ProvarFechamentoPopupComControlesOcultos()
        FileAppend("OK: ffcv_popup_waits_synthetic`n", probe_marcador, "UTF-8")
    } catch Any as erro {
        falhouEsperaPopup := true
        FileAppend("FAIL: ffcv_popup_waits_synthetic`n" erro.Message "`n", probe_marcador, "UTF-8")
    }
    ExitApp(falhouEsperaPopup ? 1 : 0)
}

SimularRedrawAoFecharPopupProbe(janela, imagemPopup) {
    MarcarPopupFechadoProbe(janela, imagemPopup)
    AgendarTimerPopupProbe(() => ReexibirImagemPopupProbe(imagemPopup), -100)
    AgendarTimerPopupProbe(() => OcultarImagemPopupProbe(imagemPopup), -250)
}

AgendarTimerPopupProbe(callback, prazo) {
    global timersPopupProbe
    timersPopupProbe.Push(callback)
    SetTimer(callback, prazo)
}

CancelarTimersPopupProbe() {
    global timersPopupProbe
    for callback in timersPopupProbe
        SetTimer(callback, 0)
    timersPopupProbe := []
}

ReexibirImagemPopupProbe(imagemPopup) {
    imagemPopup.Visible := true
}

OcultarImagemPopupProbe(imagemPopup) {
    imagemPopup.Visible := false
}

if (A_Args.Length && A_Args[1] = "popup-controls-only") {
    falhouPopupControles := false
    pastaImagemProbe := A_ScriptDir "\ImageSearch"
    caminhoImagemCampoConta := pastaImagemProbe "\ffcv_campo_conta.png"
    caminhoImagemPopup := pastaImagemProbe "\ffcv_popup_aberto.png"
    caminhoImagemDropdownTipo := pastaImagemProbe "\ffcv_dropdown_tipo.png"
    try {
        DirCreate(pastaImagemProbe)
        FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_campo_conta.png"
            , caminhoImagemCampoConta, 1)
        FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_popup_aberto.png"
            , caminhoImagemPopup, 1)
        FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_dropdown_tipo.png"
            , caminhoImagemDropdownTipo, 1)

        telaPopup := Gui("+ToolWindow", "Praxis Probe Popup sem opcoes")
        telaPopup.Add("Edit")
        comboTipo := telaPopup.AddComboBox()
        comboBarcode := telaPopup.AddComboBox()
        telaPopup.AddButton(, "Retorna")
        telaPopup.AddButton(, "Confirma")
        Loop 9
            telaPopup.AddButton(, "Botao " A_Index)
        telaPopup.AddButton(, FFCV_REMESSA_BOTAO_INSERIR_TEXTO)
        imagemDropdownTipo := telaPopup.AddPicture("x0 y643 Hidden", caminhoImagemDropdownTipo)
        telaPopup.AddPicture("x250 y100", caminhoImagemPopup)
        imagemCampoConta := telaPopup.AddPicture("x0 y666 Hidden", caminhoImagemCampoConta)
        telaPopup.Show("w420 h680")
        janelaPopup := "ahk_id " telaPopup.Hwnd

        if !Aguardar(() => PopupContaAberto(janelaPopup), 2000)
            throw Error("Popup com a imagem e os quatro controles nao foi reconhecido")

        comboTipo.Add(["Ambulatorial", "Hospitalar"])
        comboBarcode.Add(["DESLIGADO", "3 OF 9 BARCODE", "EAN13"])
        AgendarTimerPopupProbe(
            () => MostrarImagemDropdownTipoProbe(imagemDropdownTipo), -700)
        AgendarTimerPopupProbe(
            () => MostrarImagemCampoContaProbe(imagemDropdownTipo, imagemCampoConta), -1100)
        if !ConfigurarPopupConta(janelaPopup, "ambulatorio")
            throw Error("Nao foi possivel configurar os dropdowns do popup sintetico")
        if !(imagemDropdownTipo.Visible || imagemCampoConta.Visible)
            throw Error("Nenhuma imagem de estado do popup apareceu durante a espera")
        if (LerEscolhaCombo(janelaPopup, FFCV_REMESSA_COMBO_BARCODE) != "3 OF 9 BARCODE"
            || LerEscolhaCombo(janelaPopup, FFCV_REMESSA_COMBO_TIPO) != "Ambulatorial")
            throw Error("As escolhas do popup sintetico nao foram confirmadas")
        if !AguardarImagem(janelaPopup, [CaminhoImagemFfcvRemessa("campo_conta")]
            , 1000)
            throw Error("A imagem do campo de conta nao foi reconhecida depois do clique")
        if !EscolherOpcaoCombo(janelaPopup, FFCV_REMESSA_COMBO_BARCODE, "DESLIGADO")
            throw Error("Nao foi possivel simular o reset do dropdown de barcode")

        FileAppend("OK: ffcv_popup_controls`n", probe_marcador, "UTF-8")
    } catch Any as erro {
        falhouPopupControles := true
        RegistrarFalhaProbe(erro)
    } finally {
        if IsSet(telaPopup)
            try telaPopup.Destroy()
        if FileExist(caminhoImagemCampoConta)
            FileDelete(caminhoImagemCampoConta)
        if FileExist(caminhoImagemPopup)
            FileDelete(caminhoImagemPopup)
        if FileExist(caminhoImagemDropdownTipo)
            FileDelete(caminhoImagemDropdownTipo)
        CancelarTimersPopupProbe()
    }
    ExitApp(falhouPopupControles ? 1 : 0)
}

MostrarImagemDropdownTipoProbe(imagem) {
    imagem.Visible := true
}

MostrarImagemCampoContaProbe(imagemDropdownTipo, imagemCampoConta) {
    imagemDropdownTipo.Visible := false
    imagemCampoConta.Visible := true
}

if (A_Args.Length && A_Args[1] = "live-popup-snapshot") {
    resultado := ""
    janelasFfcv := WinGetList(MV_JANELA_FFCV)
    resultado .= "FFCV_INSTANCES=" janelasFfcv.Length "`n"
    resultado .= "FORMS_MODALS=" WinGetList(MV_MODAL_FORMS).Length "`n"
    for hwnd in janelasFfcv {
        janelaFfcv := "ahk_id " hwnd
        resultado .= "HWND=" hwnd " TITLE=" WinGetTitle(janelaFfcv) "`n"
        if !PopupTemOsQuatroControles(janelaFfcv) {
            resultado .= "POPUP_CONTROLS=false`n"
            continue
        }
        resultado .= "POPUP_CONTROLS=true`n"
        resultado .= "POPUP_OPEN=" PopupContaAberto(janelaFfcv) "`n"
        for classNN in [FFCV_REMESSA_COMBO_BARCODE, FFCV_REMESSA_COMBO_TIPO,
            FFCV_REMESSA_POPUP_CONFIRMAR, FFCV_REMESSA_POPUP_RETORNA] {
            try visivel := ControlGetVisible(classNN, janelaFfcv)
            catch as erro
                visivel := "ERRO: " erro.Message
            resultado .= classNN "_VISIBLE=" visivel "`n"
        }
        resultado .= "BARCODE=" ResumoCombo(janelaFfcv, FFCV_REMESSA_COMBO_BARCODE) "`n"
        resultado .= "TIPO=" ResumoCombo(janelaFfcv, FFCV_REMESSA_COMBO_TIPO) "`n"
        for classNN in ["Edit1", "Edit2", "Edit3", "Edit4"] {
            try {
                visivel := ControlGetVisible(classNN, janelaFfcv)
                textoControle := ControlGetText(classNN, janelaFfcv)
                ehContaTeste := StrCompare(textoControle, "13291164", false) = 0
                resultado .= classNN "_VISIBLE=" visivel "; EMPTY=" (textoControle = "") "; IS_TEST_ACCOUNT=" ehContaTeste "`n"
            } catch {
                resultado .= classNN "_MISSING`n"
            }
        }
    }
    FileAppend(resultado, probe_marcador, "UTF-8")
    ExitApp(janelasFfcv.Length ? 0 : 1)
}

if (A_Args.Length && A_Args[1] = "live-popup-open-snapshot") {
    resultado := ""
    falhouPopupAoVivo := false
    janelaFfcv := ""
    try {
        if WinGetList(MV_MODAL_FORMS).Length
            throw Error("Forms modal aberto; abertura do popup cancelada")
        hwndFfcv := WinExist(MV_JANELA_FFCV)
        if !hwndFfcv
            throw Error("Janela FFCV nao encontrada")
        janelaFfcv := "ahk_id " hwndFfcv
        if !PopupContaAberto(janelaFfcv)
            AbrirPopupConta(janelaFfcv)
        resultado .= "POPUP_OPEN=" PopupContaAberto(janelaFfcv) "`n"
        resultado .= "BARCODE=" ResumoCombo(janelaFfcv, FFCV_REMESSA_COMBO_BARCODE) "`n"
        resultado .= "TIPO=" ResumoCombo(janelaFfcv, FFCV_REMESSA_COMBO_TIPO) "`n"
        for classNN in ["Edit1", "Edit2", "Edit3", "Edit4"] {
            try {
                visivel := ControlGetVisible(classNN, janelaFfcv)
                textoControle := ControlGetText(classNN, janelaFfcv)
                ehContaTeste := StrCompare(textoControle, "13291164", false) = 0
                resultado .= classNN "_VISIBLE=" visivel "; EMPTY=" (textoControle = "") "; IS_TEST_ACCOUNT=" ehContaTeste "`n"
            } catch {
                resultado .= classNN "_MISSING`n"
            }
        }
    } catch Any as erro {
        falhouPopupAoVivo := true
        resultado .= "ERRO=" erro.Message "`n"
    }
    FileAppend(resultado, probe_marcador, "UTF-8")
    ExitApp(falhouPopupAoVivo ? 1 : 0)
}

if (A_Args.Length && A_Args[1] = "live-popup-close") {
    resultado := ""
    falhouFechamento := false
    janelaFfcv := ""
    try {
        if WinGetList(MV_MODAL_FORMS).Length
            throw Error("Forms modal aberto; teste de abertura/fechamento cancelado")
        hwndFfcv := WinExist(MV_JANELA_FFCV)
        if !hwndFfcv
            throw Error("Janela FFCV nao encontrada")
        janelaFfcv := "ahk_id " hwndFfcv
        if !TelaRemessaPresente(janelaFfcv)
            throw Error("A manutencao de remessa nao esta aberta")
        if PopupContaAberto(janelaFfcv)
            throw Error("Popup ja estava aberto; teste cancelado sem clicar")

        AbrirPopupConta(janelaFfcv)
        resultado .= "ABERTO=" PopupContaAberto(janelaFfcv) "`n"
        if !PopupContaAberto(janelaFfcv)
            throw Error("O popup nao foi reconhecido depois de abrir")

        FecharPopupConta(janelaFfcv)
        popupFechado := !PopupContaAberto(janelaFfcv)
        resultado .= "FECHADO=" popupFechado "`n"
        if PopupContaAberto(janelaFfcv)
            throw Error("O popup continuou reconhecido depois de Retorna")
    } catch Any as erro {
        falhouFechamento := true
        resultado .= "ERRO=" erro.Message "`n"
    }
    FileAppend(resultado, probe_marcador, "UTF-8")
    ExitApp(falhouFechamento ? 1 : 0)
}

if (A_Args.Length && A_Args[1] = "live-popup-stability") {
    resultado := ""
    falhouTesteAoVivo := false
    janelaFfcv := ""
    barcodeOriginal := ""
    tipoOriginal := ""
    try {
        if WinGetList(MV_MODAL_FORMS).Length
            throw Error("Forms modal aberto; teste de selecao cancelado sem alterar combos")
        hwndFfcv := WinExist(MV_JANELA_FFCV)
        if !hwndFfcv
            throw Error("Janela FFCV nao encontrada")
        janelaFfcv := "ahk_id " hwndFfcv
        barcodeOriginal := LerEscolhaCombo(janelaFfcv, FFCV_REMESSA_COMBO_BARCODE)
        tipoOriginal := LerEscolhaCombo(janelaFfcv, FFCV_REMESSA_COMBO_TIPO)
        if (barcodeOriginal = "" || tipoOriginal = "")
            throw Error("Nao foi possivel capturar as selecoes originais para restauracao")
        resultado .= "ORIGINAL_BARCODE=" barcodeOriginal "`nORIGINAL_TIPO=" tipoOriginal "`n"

        try {
            if !TrazerAFrente(janelaFfcv, Configuracao.TimeoutControleMs)
                throw Error("Nao consegui ativar o FFCV antes da configuracao ao vivo")
            if !ConfigurarPopupConta(janelaFfcv, "ambulatorio")
                throw Error("A configuracao de producao recusou o popup ao vivo")
            resultado .= "CONFIGURADO_IMEDIATO=true`n"

            resetObservado := false
            estadoAnterior := ""
            inicioTeste := A_TickCount
            Loop {
                barcodeAtual := LerEscolhaCombo(janelaFfcv, FFCV_REMESSA_COMBO_BARCODE)
                tipoAtual := LerEscolhaCombo(janelaFfcv, FFCV_REMESSA_COMBO_TIPO)
                resumoSelecoesAtual := barcodeAtual " | " tipoAtual
                if (resumoSelecoesAtual != estadoAnterior) {
                    resultado .= "ESTADO=" resumoSelecoesAtual "`n"
                    estadoAnterior := resumoSelecoesAtual
                }
                if (barcodeAtual != FFCV_REMESSA_COMBO_BARCODE_TEXTO
                    || tipoAtual != "Ambulatorial")
                    resetObservado := true
                if (A_TickCount - inicioTeste >= 10000)
                    break
                Sleep(100)
            }
            resultado .= "RESET_OBSERVADO=" resetObservado "`n"
        } finally {
            restauracaoAtiva := TrazerAFrente(janelaFfcv, Configuracao.TimeoutControleMs)
            barcodeRestaurado := restauracaoAtiva && EscolherOpcaoCombo(janelaFfcv
                , FFCV_REMESSA_COMBO_BARCODE, barcodeOriginal)
            tipoRestaurado := restauracaoAtiva && EscolherOpcaoCombo(janelaFfcv
                , FFCV_REMESSA_COMBO_TIPO, tipoOriginal)
            resultado .= "RESTAURADO_BARCODE=" barcodeRestaurado "`nRESTAURADO_TIPO=" tipoRestaurado "`n"
            if !barcodeRestaurado || !tipoRestaurado {
                falhouTesteAoVivo := true
                resultado .= "ERRO_RESTAURACAO=true`n"
            }
        }
    } catch Any as erro {
        falhouTesteAoVivo := true
        resultado .= "ERRO=" erro.Message "`n"
    }
    FileAppend(resultado, probe_marcador, "UTF-8")
    ExitApp(falhouTesteAoVivo ? 1 : 0)
}

if (A_Args.Length && A_Args[1] = "live-popup-restore") {
    resultado := ""
    falhouRestauracao := false
    try {
        if WinGetList(MV_MODAL_FORMS).Length
            throw Error("Forms modal aberto; restauracao cancelada")
        hwndFfcv := WinExist(MV_JANELA_FFCV)
        if !hwndFfcv
            throw Error("Janela FFCV nao encontrada")
        janelaFfcv := "ahk_id " hwndFfcv
        if !TrazerAFrente(janelaFfcv, Configuracao.TimeoutControleMs)
            throw Error("Nao consegui ativar a janela FFCV")
        if !EscolherOpcaoCombo(janelaFfcv, FFCV_REMESSA_COMBO_BARCODE, "DESLIGADO")
            throw Error("Nao consegui selecionar DESLIGADO")
        if !EscolherOpcaoCombo(janelaFfcv, FFCV_REMESSA_COMBO_TIPO, "Hospitalar")
            throw Error("Nao consegui selecionar Hospitalar")
        if (LerEscolhaCombo(janelaFfcv, FFCV_REMESSA_COMBO_BARCODE) != "DESLIGADO"
            || LerEscolhaCombo(janelaFfcv, FFCV_REMESSA_COMBO_TIPO) != "Hospitalar")
            throw Error("As selecoes originais nao permaneceram juntas")
        resultado := "RESTAURADO_BARCODE=DESLIGADO`nRESTAURADO_TIPO=Hospitalar`n"
    } catch Any as erro {
        falhouRestauracao := true
        resultado .= "ERRO=" erro.Message "`n"
        if (hwndFfcv) {
            janelaFfcv := "ahk_id " hwndFfcv
            resultado .= "BARCODE_ATUAL=" LerEscolhaCombo(janelaFfcv, FFCV_REMESSA_COMBO_BARCODE) "`nTIPO_ATUAL=" LerEscolhaCombo(janelaFfcv, FFCV_REMESSA_COMBO_TIPO) "`n"
        }
    }
    FileAppend(resultado, probe_marcador, "UTF-8")
    ExitApp(falhouRestauracao ? 1 : 0)
}

if (A_Args.Length = 1 && A_Args[1] = "--quiet") {
    ; Modo silencioso para o runner: segue para a prova sintetica.
} else if A_Args.Length {
    FileAppend("UNKNOWN_ARGUMENT=" A_Args[1] "`n", probe_marcador, "UTF-8")
    ExitApp(2)
}

pastaImagemProbe := A_ScriptDir "\ImageSearch"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta_habilitada.png"
    , pastaImagemProbe "\mv_consulta_habilitada.png", 1)
FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_popup_aberto.png"
    , pastaImagemProbe "\ffcv_popup_aberto.png", 1)
FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_campo_conta.png"
    , pastaImagemProbe "\ffcv_campo_conta.png", 1)
FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_dropdown_tipo.png"
    , pastaImagemProbe "\ffcv_dropdown_tipo.png", 1)

janelasAbertas := []
falhou := false

try {
    if !IniciarExecucao("ffcv_remessa_partes")
        throw Error("Nao iniciou execucao de probe")

    ; A recusa por modulo ausente so e deterministica quando o MV nao esta aberto.
    if !WinExist(MV_JANELA_FFCV) {
        semModulo := false
        try {
            GarantirJanelaRemessa(&assinaturaAusente)
        } catch ErroFatal as erro {
            semModulo := true
            if !InStr(erro.Message, "não está aberto")
                throw Error("FFCV ausente nao nomeou a causa: " erro.Message)
        }
        if !semModulo
            throw Error("GarantirJanelaRemessa aceitou uma maquina sem FFCV")
    }

    ; Popup aberto: a imagem do popup e o que a tela reconhece, e o botao
    ; Inserir Conta muda de Button10 para Button12 (que e o que TelaRemessaPresente
    ; usa para reconhecer a manutencao de remessa nos dois estados).
    telaComPopup := Gui("+ToolWindow", "Praxis Probe Popup Conta")
    telaComPopup.BackColor := "0xFFFFFF"
    telaComPopup.Add("Edit")
    telaComPopup.AddComboBox().Add(["Ambulatorial", "Hospitalar"])
    telaComPopup.AddComboBox().Add(["DESLIGADO", "3 OF 9 BARCODE"])
    botaoRetornaPopup := telaComPopup.AddButton(, "Retorna")
    botaoRetornaPopup.OnEvent("Click", (*) => 0)
    telaComPopup.AddButton(, "Confirma")
    Loop 9
        telaComPopup.AddButton(, "Botao " A_Index)
    telaComPopup.AddButton(, FFCV_REMESSA_BOTAO_INSERIR_TEXTO)
    ; As tres imagens de estado ficam separadas para que cada espera reconheca
    ; somente a transicao correspondente. `ffcv_campo_conta` fica na faixa da
    ; base e `ffcv_popup_aberto` na area maior (y33 a y253), porque e ali que a
    ; busca restrita procura; `ffcv_dropdown_tipo` segue livre.
    telaComPopup.AddPicture("x250 y100", pastaImagemProbe "\ffcv_popup_aberto.png")
    telaComPopup.AddPicture("x0 y643", pastaImagemProbe "\ffcv_dropdown_tipo.png")
    telaComPopup.AddPicture("x240 y666", pastaImagemProbe "\ffcv_campo_conta.png")
    telaComPopup.Show("w420 h700")
    janelaComPopup := "ahk_id " telaComPopup.Hwnd
    janelasAbertas.Push(janelaComPopup)
    if !TrazerAFrente(janelaComPopup, Configuracao.TimeoutControleMs)
        throw Error("Nao foi possivel ativar a janela sintetica do popup")

    if !PopupTemOsQuatroControles(janelaComPopup)
        throw Error("Os quatro controles do popup nao foram reconhecidos")
    probe_etapa := "validar-popup-inicial"
    if !PopupContaAberto(janelaComPopup)
        throw Error("Popup aberto sem a imagem nao foi reconhecido")
    if !TelaRemessaPresente(janelaComPopup)
        throw Error("Manutencao nao foi reconhecida com popup aberto")

    ; A recusa e um modal sobre o popup, cuja imagem continua visivel. Depois
    ; de fechar o modal, basta recuperar o foco para a proxima conta.
    telaEmPrimeiroPlano := Gui("+ToolWindow", "Praxis Probe Outra Janela")
    telaEmPrimeiroPlano.Show("w240 h120")
    janelaEmPrimeiroPlano := "ahk_id " telaEmPrimeiroPlano.Hwnd
    janelasAbertas.Push(janelaEmPrimeiroPlano)
    if !TrazerAFrente(janelaEmPrimeiroPlano, Configuracao.TimeoutControleMs)
        throw Error("Nao foi possivel ativar a janela concorrente sintetica")
    if WinActive(janelaComPopup)
        throw Error("A janela concorrente nao tomou o foco do popup")
    probe_etapa := "recuperar-foco"
    if !RestaurarFocoRemessaFFCV(janelaComPopup) || !WinActive(janelaComPopup)
        throw Error("RestaurarFocoRemessaFFCV nao restaurou o foco do FFCV")
    if !PopupContaAberto(janelaComPopup)
        throw Error("A imagem persistente do popup deixou de ser reconhecida apos restaurar o foco")

    probe_etapa := "validar-fechamento-do-popup"
    ; Popup fechado: o botao Inserir Conta fica em Button10.
    telaComBotaoInserir := Gui("+ToolWindow", "Praxis Probe Botao Inserir")
    telaComBotaoInserir.BackColor := "0xFFFFFF"
    for numeroBotao in [1, 2, 3, 4, 5, 6, 7, 8, 9]
        telaComBotaoInserir.AddButton(, "Botao " numeroBotao)
    telaComBotaoInserir.AddButton(, FFCV_REMESSA_BOTAO_INSERIR_TEXTO)
    telaComBotaoInserir.Show("w420 h260")
    janelaComBotaoInserir := "ahk_id " telaComBotaoInserir.Hwnd
    janelasAbertas.Push(janelaComBotaoInserir)
    TrazerAFrente(janelaComBotaoInserir, Configuracao.TimeoutControleMs)

    ; Janela sem popup: e o mesmo que a ausencia estavel do FecharPopupConta
    ; mede.
    telaVazia := Gui("+ToolWindow", "Praxis Probe Sem Popup")
    telaVazia.BackColor := "0xFFFFFF"
    telaVazia.Show("w420 h260")
    janelaVazia := "ahk_id " telaVazia.Hwnd
    janelasAbertas.Push(janelaVazia)
    TrazerAFrente(janelaVazia, Configuracao.TimeoutControleMs)
    TrazerAFrente(janelaVazia, Configuracao.TimeoutControleMs)
    popupAbertoVazio := false
    try popupAbertoVazio := PopupContaAberto(janelaVazia)
    catch
        popupAbertoVazio := false
    if popupAbertoVazio
        throw Error("Janela sem popup foi reconhecida como popup aberto")

    ; A tela inteira e reconhecida pelo rótulo do menu em Button10 ou Button12.
    if (TelaRemessaPresente(janelaVazia))
        throw Error("Janela sem o botao Inserir Conta foi reconhecida como a manutencao de remessa")
    if !TelaRemessaPresente(janelaComBotaoInserir)
        throw Error("Manutencao nao foi reconhecida com popup fechado")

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
    if ChegadaDaTelaRemessa(janelaComPopup, WinGetControlsHwnd(janelaComPopup).Length)
        throw Error("Chegada reconheceu uma tela sem troca de controles no popup")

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
    janelasAbertas.Push(janelaDoRelatorio)
    TrazerAFrente(janelaDoRelatorio, Configuracao.TimeoutControleMs)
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
    } catch ErroFatal as erro {
        if (erro.What != "FecharPopupConta"
            || erro.Message != "O popup de conta continuou aberto depois de Retorna.")
            throw erro
        popupPreso := true
    }
    if !popupPreso
        throw Error("FecharPopupConta aceitou um popup que continuou aberto")

    ProvarFechamentoPopupComControlesOcultos()

    ; Desfecho aceito pelo campo vazio: e a prova de que o MV aceitou a conta.
    if !TrazerAFrente(janelaComPopup, Configuracao.TimeoutControleMs)
        throw Error("Nao foi possivel reativar o popup sintetico para testar o desfecho")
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
    telaSemPopupComCampo := Gui("+ToolWindow +AlwaysOnTop", "Praxis Probe Sem Popup Com Campo")
    telaSemPopupComCampo.BackColor := "0xFFFFFF"
    telaSemPopupComCampo.Add("Edit")
    telaSemPopupComCampo.Show("w420 h260")
    janelaSemPopupComCampo := "ahk_id " telaSemPopupComCampo.Hwnd
    janelasAbertas.Push(janelaSemPopupComCampo)
    TrazerAFrente(janelaSemPopupComCampo, Configuracao.TimeoutControleMs)
    EscreverTexto(janelaSemPopupComCampo, "Edit1", "123456")
    TrazerAFrente(janelaSemPopupComCampo, Configuracao.TimeoutControleMs)
    popupAbertoSemPopup := false
    try popupAbertoSemPopup := PopupContaAberto(janelaSemPopupComCampo)
    catch
        popupAbertoSemPopup := false
    if popupAbertoSemPopup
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
    try telaVazia.Destroy()
    try telaSemPopupComCampo.Destroy()
    TrazerAFrente(janelaComPopup, Configuracao.TimeoutControleMs)
    Sleep(200)
    if !ConfigurarPopupConta(janelaComPopup, "ambulatorio")
        throw Error("ConfigurarPopupConta recusou um tipo valido")
    if (LerEscolhaCombo(janelaComPopup, FFCV_REMESSA_COMBO_BARCODE) != FFCV_REMESSA_COMBO_BARCODE_TEXTO)
        throw Error("Dropdown de codigo de barras nao ficou no valor aprovado")
    if (LerEscolhaCombo(janelaComPopup, FFCV_REMESSA_COMBO_TIPO) != "Ambulatorial")
        throw Error("Dropdown de tipo nao ficou no rotulo do ambulatorial")

    if !EscolherOpcaoCombo(janelaComPopup, FFCV_REMESSA_COMBO_BARCODE, "DESLIGADO")
        throw Error("Nao foi possivel simular o reset do dropdown de codigo de barras")

    FileAppend("OK: ffcv_bisect_ate_config`n", probe_marcador, "UTF-8")
    ExitApp(0)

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
    janelasAbertas.Push(janelaSemOpcao)
    TrazerAFrente(janelaSemOpcao, Configuracao.TimeoutControleMs)

    comboSemOpcao := false
    try {
        ConfigurarPopupConta(janelaSemOpcao, "internamento")
    } catch ErroFatal as erro {
        comboSemOpcao := true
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
    CancelarTimersPopupProbe()
    for janela in janelasAbertas {
        if WinExist(janela)
            try WinClose(janela)
    }
    ; A pasta dos assets inteira, recursiva: apagar os PNG por nome deixava a
    ; pasta vazia dentro do repositório, e a lista de nomes quebra a cada
    ; renome de imagem (1.54). Ela cobre também a primeira janela de popup, que
    ; é limpa no meio do `try` e ficaria vazia se o probe morresse antes.
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
}

ExitApp(falhou ? 1 : 0)

RegistrarFalhaProbe(erro, *) {
    global probe_marcador, probe_etapa
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalle .= " " erro
    FileAppend("FAIL: ffcv_remessa_partes`nETAPA=" probe_etapa "`n" detalhe "`n"
        , probe_marcador, "UTF-8")
}

ProvarAberturaPopupComImagemAtrasada() {
    telaPopup := Gui("+ToolWindow", "Praxis Probe Popup Atrasado")
    pastaImagemProbe := A_ScriptDir "\ImageSearch"
    caminhoImagemPopup := pastaImagemProbe "\ffcv_popup_aberto.png"
    try {
        DirCreate(pastaImagemProbe)
        FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_popup_aberto.png"
            , caminhoImagemPopup, 1)
        Loop 9
            telaPopup.AddButton(, "Botao " A_Index)
        botaoInserir := telaPopup.AddButton(, FFCV_REMESSA_BOTAO_INSERIR_TEXTO)
        imagemPopup := telaPopup.AddPicture("x10 y220", caminhoImagemPopup)
        imagemPopup.Visible := false
        janelaPopup := "ahk_id " telaPopup.Hwnd
        botaoInserir.OnEvent("Click", (*) => AgendarAberturaPopupProbe(imagemPopup))
        telaPopup.Show("w420 h260")
        TrazerAFrente(janelaPopup, Configuracao.TimeoutControleMs)

        inicio := A_TickCount
        AbrirPopupConta(janelaPopup)
        decorrido := A_TickCount - inicio
        if (decorrido < 200)
            throw Error("A abertura do popup foi aceita antes da imagem atrasada")
        if !PopupContaAberto(janelaPopup)
            throw Error("O popup nao foi reconhecido depois da imagem aparecer")
    } finally {
        CancelarTimersPopupProbe()
        telaPopup.Destroy()
        if FileExist(caminhoImagemPopup)
            FileDelete(caminhoImagemPopup)
    }
    return true
}

AgendarAberturaPopupProbe(imagemPopup) {
    AgendarTimerPopupProbe(() => MostrarPopupProbe(imagemPopup), -250)
}

MostrarPopupProbe(imagemPopup) {
    imagemPopup.Visible := true
}

ProvarFechamentoPopupComControlesOcultos() {
    telaPopup := Gui("+ToolWindow +AlwaysOnTop", "Praxis Probe Popup Fechavel")
    pastaImagemProbe := A_ScriptDir "\ImageSearch"
    caminhoImagemPopup := pastaImagemProbe "\ffcv_popup_aberto.png"
    try {
        DirCreate(pastaImagemProbe)
        FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_popup_aberto.png"
            , caminhoImagemPopup, 1)
        telaPopup.AddComboBox()
        telaPopup.AddComboBox()
        botaoRetorna := telaPopup.AddButton(, "Retorna")
        telaPopup.AddButton(, "Confirma")
        Loop 9
            telaPopup.AddButton(, "Botao " A_Index)
        telaPopup.AddButton(, FFCV_REMESSA_BOTAO_INSERIR_TEXTO)
        imagemPopup := telaPopup.AddPicture("x250 y100", caminhoImagemPopup)
        janelaPopup := "ahk_id " telaPopup.Hwnd
        botaoRetorna.OnEvent("Click", (*) => SimularRedrawAoFecharPopupProbe(janelaPopup, imagemPopup))
        telaPopup.Show("w420 h700")
        Sleep(200)
        TrazerAFrente(janelaPopup, Configuracao.TimeoutControleMs)
        Sleep(100)
        if !PopupContaAberto(janelaPopup)
            throw Error("Popup sintetico nao foi reconhecido como aberto")
        inicioFechamento := A_TickCount
        FecharPopupConta(janelaPopup)
        decorridoFechamento := A_TickCount - inicioFechamento
        if (decorridoFechamento < Configuracao.AusenciaEstavelMs + 150)
            throw Error("O fechamento nao aguardou a ausencia estavel depois do redraw")
        if !PopupTemOsQuatroControles(janelaPopup)
            throw Error("O fixture deveria manter os HWNDs dos controles depois de Retorna")
        if PopupContaAberto(janelaPopup)
            throw Error("Popup fechado continuou reconhecido depois da imagem sumir")
        if !TelaRemessaPresente(janelaPopup)
            throw Error("Manutencao nao foi reconhecida depois do fechamento do popup")
    } finally {
        CancelarTimersPopupProbe()
        telaPopup.Destroy()
        ; A sub-prova nao apaga o asset compartilhado: o corpo principal o usa
        ; em seguida. A limpeza fica com o finally do corpo principal.
    }
    return true
}

; "Fechar o popup" no fixture e esconder o que a tela ve. Antes era esconder
; os quatro controles; agora e esconder a imagem, porque e ela que a tela
; procura. Os HWNDs continuam la de proposito: o teste prova que o popup some
; por sumir do Client, e nao por controle deixar de existir.
MarcarPopupFechadoProbe(janela, imagemPopup) {
    for classNN in [FFCV_REMESSA_COMBO_BARCODE, FFCV_REMESSA_COMBO_TIPO,
        FFCV_REMESSA_POPUP_CONFIRMAR, FFCV_REMESSA_POPUP_RETORNA]
        ControlHide(classNN, janela)
    imagemPopup.Visible := false
    ControlSetText(FFCV_REMESSA_BOTAO_INSERIR_TEXTO, FFCV_REMESSA_BOTAO_SENTINELA, janela)
    ControlSetText("Botao inativo", FFCV_REMESSA_BOTAO_INSERIR_POPUP, janela)
}

; A tela de produção não consulta os quatro controles do popup em nenhum ponto:
; quem reconhece o estado do popup é a imagem. A conferência dos controles fica
; aqui porque prova o fixture, não o comportamento — e é por isso que saiu de
; `lib/telas/ffcv_remessa/partes.ahk`, onde não tinha consumidor.
PopupTemOsQuatroControles(janela) {
    for classNN in [FFCV_REMESSA_COMBO_BARCODE, FFCV_REMESSA_COMBO_TIPO,
        FFCV_REMESSA_POPUP_CONFIRMAR, FFCV_REMESSA_POPUP_RETORNA] {
        try ControlGetHwnd(classNN, janela)
        catch
            return false
    }
    return true
}

ResumoCombo(janela, classNN) {
    try {
        selecionado := LerEscolhaCombo(janela, classNN)
        opcoes := ControlGetItems(classNN, janela)
        lista := ""
        for opcao in opcoes
            lista .= (lista = "" ? "" : " | ") opcao
        return "selecionado=" selecionado "; opcoes=[" lista "]"
    } catch as erro {
        return "ERRO=" erro.Message
    }
}

; Dublê: `ImprimirRelatorioDaRemessa` chama o fluxo da janela de impressão, e
; este probe não exercita a impressão.
ImprimirRelatorioAtendimentos() {
    throw Error("ImprimirRelatorioAtendimentos nao exercitado neste probe", "ImprimirRelatorioAtendimentos")
}
