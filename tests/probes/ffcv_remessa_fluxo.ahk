#Requires AutoHotkey v2.0
#SingleInstance Force

; Prova o fluxo da tela de manutencao de remessa sem o MV. O que da para
; provar aqui e a ordem das coisas e o contrato do que volta: entrada recusada
; antes de tocar no MV, modulo ausente nomeado, e o lote de contas aceitas
; devolvendo no formato que o macro vai consumir.
;
; O que fica sem prova e o que depende do MV real: a tela abrir pelo atalho, o
; popup de recusa do MV (classe ui60Modal_W32, que um Gui do AutoHotkey nao
; tem), o reenvio da conta com campo vazio e o relatorio de atendimentos.

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\captura.ahk
#Include ..\..\lib\telas\ffcv_remessa\constantes.ahk
#Include ..\..\lib\telas\ffcv_remessa\auxiliares.ahk
#Include ..\..\lib\telas\ffcv_remessa\partes.ahk
#Include ..\..\lib\telas\janela_impressao\constantes.ahk
#Include ..\..\lib\telas\janela_impressao\auxiliares.ahk
#Include ..\..\lib\telas\janela_impressao\partes.ahk
#Include ..\..\lib\telas\janela_impressao\fluxo.ahk
#Include ..\..\lib\telas\ffcv_remessa\fluxo.ahk

probe_marcador := A_Temp "\Praxis\ffcv_remessa_fluxo-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; O caminho de runtime da imagem e resolvido sob A_ScriptDir, que aqui e
; tests\probes; o asset real e copiado para o lado do probe e apagado no fim.
pastaImagemProbe := A_ScriptDir "\ImageSearch"
imagemProbe := pastaImagemProbe "\ffcv_consulta_sem_registros.png"
imagemPopupProbe := pastaImagemProbe "\ffcv_popup_aberto.png"
imagemCampoContaProbe := pastaImagemProbe "\ffcv_campo_conta.png"
imagemDropdownTipoProbe := pastaImagemProbe "\ffcv_dropdown_tipo.png"
imagemConsultaProbe := pastaImagemProbe "\mv_consulta.png"
imagemConsultaHabilitadaProbe := pastaImagemProbe "\mv_consulta_habilitada.png"
DirCreate(pastaImagemProbe)
FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_consulta_sem_registros.png"
    , imagemProbe, 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta.png", imagemConsultaProbe, 1)
FileCopy(A_ScriptDir "\..\..\assets\mv\mv_consulta_habilitada.png", imagemConsultaHabilitadaProbe, 1)
FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_popup_aberto.png"
    , imagemPopupProbe, 1)
FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_campo_conta.png"
    , imagemCampoContaProbe, 1)
FileCopy(A_ScriptDir "\..\..\assets\ffcv_remessa\ffcv_dropdown_tipo.png"
    , imagemDropdownTipoProbe, 1)

janelaSintetica := ""
falhou := false

try {
    if !IniciarExecucao("ffcv_remessa_fluxo")
        throw Error("Nao iniciou execucao de probe")

    resultadoImpressao := Map()
    if (DeveImprimirRelatorioDaRemessa(false, "", resultadoImpressao)
        || !DeveImprimirRelatorioDaRemessa(true, "", resultadoImpressao)
        || DeveImprimirRelatorioDaRemessa(true, (resultado) => true, resultadoImpressao)
        || !DeveImprimirRelatorioDaRemessa(true, (resultado) => false, resultadoImpressao))
        throw Error("A supressao condicional da impressao da remessa divergiu")

    ; Entrada invalida para antes do MV: nem chega a procurar o FFCV.
    entradaRecusada := false
    try {
        InserirContasNaRemessa("12a", "", "", "ambulatorio", ["123456"], false)
    } catch ValueError {
        entradaRecusada := true
    }
    if !entradaRecusada
        throw Error("A entrada aceitou convenio invalido sem recusar antes do MV")

    ; Contas que nao sao lista liam `contas.Length` no log antes da validacao e
    ; morriam com erro de propriedade. O ValueError tem de vir de
    ; ValidarInsercaoRemessa, antes de GarantirJanelaRemessa.
    contasNaoListaRecusada := false
    try {
        InserirContasNaRemessa("123", "", "", "ambulatorio", 123, false)
    } catch ValueError as erro {
        contasNaoListaRecusada := true
        if (erro.What != "ValidarInsercaoRemessa")
            throw Error("Contas fora de lista recusaram em outra camada: " erro.What)
        if !InStr(erro.Message, "Informe ao menos uma conta")
            throw Error("Contas fora de lista recusaram sem nomear a lista: " erro.Message)
    }
    if !contasNaoListaRecusada
        throw Error("A entrada aceitou contas fora de lista sem recusar antes do MV")

    ; A desvinculacao recusa antes do MV o mesmo que a insercao recusa, e
    ; recusa mais uma coisa: a remessa e obrigatoria, porque o roteiro nao tem
    ; ramo para desvincular sem saber qual remessa e.
    entradaDesvinculacaoRecusada := false
    try {
        DesvincularRemessa("123", "", "")
    } catch ValueError as erro {
        entradaDesvinculacaoRecusada := true
        if !InStr(erro.Message, "remessa")
            throw Error("A recusa da desvinculacao nao nomeou a remessa: " erro.Message)
    }
    if !entradaDesvinculacaoRecusada
        throw Error("A desvinculacao aceitou seguir sem numero de remessa")

    convenioDesvinculacaoRecusado := false
    try {
        DesvincularRemessa("12a", "", "518974")
    } catch ValueError {
        convenioDesvinculacaoRecusado := true
    }
    if !convenioDesvinculacaoRecusado
        throw Error("A desvinculacao aceitou convenio invalido sem recusar antes do MV")

    ; Entrada valida, maquina sem FFCV: a falha nomeia o modulo.
    semModuloDesvinculacao := false
    try {
        DesvincularRemessa("123", "", "518974")
    } catch ErroFatal as erro {
        semModuloDesvinculacao := true
        if !InStr(erro.Message, "FFCV")
            throw Error("FFCV ausente nao nomeou o modulo na desvinculacao: " erro.Message)
    }
    if !semModuloDesvinculacao
        throw Error("A desvinculacao seguiu em uma maquina sem FFCV")

    ; Entrada valida, maquina sem FFCV: a falha nomeia o modulo.
    semModulo := false
    try {
        InserirContasNaRemessa("123", "", "", "ambulatorio", ["123456"], false)
    } catch ErroFatal as erro {
        semModulo := true
        if !InStr(erro.Message, "FFCV")
            throw Error("FFCV ausente nao nomeou o modulo: " erro.Message)
    }
    if !semModulo
        throw Error("A entrada seguiu em uma maquina sem FFCV")

    ; A entrada tem seis parametros: a entrega da remessa saiu da tela em
    ; 2026-10-14 e as duas datas nao entram mais. A aridade nao pode ser
    ; verificada por probe: passar parametro a mais e erro de carga, nao de
    ; runtime. Quem pega a volta da chamada e o gate de includes, porque
    ; FecharRemessaAberta moraria em fechar_remessa e o probe nao a inclui.

    ; O lote de contas. A tela sintetica tem os dois dropdowns, os botoes do
    ; popup e o Button10 que o fluxo clica para abrir o popup — por isso sao
    ; dez botoes, e o decimo e o que o fluxo procura.
    tela := Gui("+ToolWindow", "Praxis Probe Lote de Contas")
    tela.BackColor := "0xFFFFFF"
    tela.Add("Edit")
    tela.AddComboBox().Add(["Ambulatorial", "Hospitalar"])
    tela.AddComboBox().Add(["DESLIGADO", "3 OF 9 BARCODE"])
    ; A ordem dos botoes importa: e por ela que o fluxo acha Retorna (Button1),
    ; Confirma (Button2) e Inserir Conta (Button10). O primeiro sai do laco para
    ; receber o OnEvent sem mudar o ClassNN de ninguem.
    botaoRetorna := tela.AddButton(, "Botao 1")
    for numeroBotao in [2, 3, 4, 5, 6, 7, 8, 9]
        tela.AddButton(, "Botao " numeroBotao)
    tela.AddButton(, "Inserir Conta")
    ; O popup e reconhecido pela imagem. Retorna precisa esconder a imagem, senao
    ; FecharPopupConta espera uma ausencia que nunca chega.
    imagemPopup := tela.AddPicture("x10 y100", imagemPopupProbe)
    ; `ffcv_campo_conta` e `ffcv_dropdown_tipo` ficam separadas no fixture para
    ; que cada espera reconheca somente a transicao correspondente.
    tela.AddPicture("x0 y666", imagemDropdownTipoProbe)
    tela.AddPicture("x240 y666", imagemCampoContaProbe)
    tela.Show("w460 h700")
    botaoRetorna.OnEvent("Click", (*) => imagemPopup.Visible := false)
    janelaSintetica := "ahk_id " tela.Hwnd
    TrazerAFrente(janelaSintetica, Configuracao.TimeoutControleMs)

    if !PopupTemOsQuatroControles(janelaSintetica)
        throw Error("A tela sintetica nao tem os controles que o fluxo procura")

    contas := ["123456", "654321"]
    resultado := InserirContas(janelaSintetica, contas, "Edit1", "ambulatorio")

    if (resultado["aceitas"].Length != 2)
        throw Error("Contas aceitas fora do esperado: " resultado["aceitas"].Length)
    if (resultado["recusadas"].Length != 0)
        throw Error("Contas recusadas sem popup do MV: " resultado["recusadas"].Length)
    if (resultado["aceitas"][1] != "123456" || resultado["aceitas"][2] != "654321")
        throw Error("As contas aceitas voltaram em outra ordem")

    ; InserirContaComReenvio devolve o desfecho sem mexer no MV quando o popup
    ; de recusa nao esta aberto: e o ramo "aceita" do mesmo caminho.
    desfecho := InserirContaComReenvio(janelaSintetica, "111111", "Edit1")
    if (desfecho["status"] != "aceita")
        throw Error("Conta sem recusa nao voltou como aceita: " desfecho["status"])

    ; A validacao das contas fica na fronteira publica, em ValidarInsercaoRemessa, e
    ; ja e provada no probe de auxiliares. InsereContas nao revisa: quem chama a
    ; entrada ja passou por ela.

    ; O laco da desvinculacao. A tela que mostra a consulta sem registros
    ; termina no primeiro clique; a que nao mostra nunca termina, e o que prova
    ; que o teto segura.
    telaSemRegistros := Gui("+ToolWindow", "Praxis Probe Desvincula Vazia")
    telaSemRegistros.BackColor := "0xFFFFFF"
    telaSemRegistros.AddPicture("x0 y666", imagemProbe)
    for numeroBotao in [1, 2, 3, 4, 5, 6, 7, 8]
        telaSemRegistros.AddButton(, "Botao " numeroBotao)
    telaSemRegistros.AddButton(, "Desvincular Cta")
    telaSemRegistros.Show("w460 h700")
    janelaSemRegistros := "ahk_id " telaSemRegistros.Hwnd
    TrazerAFrente(janelaSemRegistros, Configuracao.TimeoutControleMs)

    ZerarDiario()
    cliques := DesvincularContasDaRemessa(janelaSemRegistros, "518974")
    if (cliques != 1)
        throw Error("A grade ja vazia nao encerrou o laco no primeiro clique: " cliques)
    fatos := FatosDoDiario()
    if (fatos.Length != 1
        || fatos[1]["tipo"] != "contas_desvinculadas"
        || fatos[1]["remessa"] != "518974"
        || fatos[1]["quantidade"] != 1)
        throw Error("Fato de desvinculacao perdeu remessa de origem")
    telaSemRegistros.Destroy()

    telaComContas := Gui("+ToolWindow", "Praxis Probe Desvincula Cheia")
    telaComContas.BackColor := "0xFFFFFF"
    for numeroBotao in [1, 2, 3, 4, 5, 6, 7, 8]
        telaComContas.AddButton(, "Botao " numeroBotao)
    telaComContas.AddButton(, "Desvincular Cta")
    ; Mesma altura do fixture anterior: a consulta sem registros e procurada na
    ; faixa y666 da tela, e uma janela de 300 px nao tem essa regiao.
    telaComContas.Show("w460 h700")
    janelaComContas := "ahk_id " telaComContas.Hwnd
    TrazerAFrente(janelaComContas, Configuracao.TimeoutControleMs)

    tetoRecusado := false
    try {
        DesvincularContasDaRemessa(janelaComContas)
    } catch ErroFatal as erro {
        tetoRecusado := true
        if (erro.What != "DesvincularContasDaRemessa")
            throw Error("O laco sem fim parou por outro motivo: " erro.Message)
        if !InStr(erro.Message, "100")
            throw Error("O teto do laco nao contou os cliques: " erro.Message)
    }
    if !tetoRecusado
        throw Error("O laco aceitou uma grade que nunca esvaziou")
    telaComContas.Destroy()

    FileAppend("OK: ffcv_remessa_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    RegistrarFalhaProbe(erro)
} finally {
    ; A pasta dos assets inteira, recursiva: apagar os PNG por nome deixava a
    ; pasta vazia dentro do repositório, e a lista de nomes quebra a cada
    ; renome de imagem (1.54).
    if DirExist(pastaImagemProbe)
        DirDelete(pastaImagemProbe, true)
    if (janelaSintetica != "" && WinExist(janelaSintetica))
        try WinClose(janelaSintetica)
}

; A tela de produção não consulta os quatro controles do popup: quem reconhece o
; estado é a imagem. A conferência dos controles é do fixture, e mora no probe.
PopupTemOsQuatroControles(janela) {
    for classNN in [FFCV_REMESSA_COMBO_BARCODE, FFCV_REMESSA_COMBO_TIPO,
        FFCV_REMESSA_POPUP_CONFIRMAR, FFCV_REMESSA_POPUP_RETORNA] {
        try ControlGetHwnd(classNN, janela)
        catch
            return false
    }
    return true
}

ExitApp(falhou ? 1 : 0)

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: ffcv_remessa_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
}
