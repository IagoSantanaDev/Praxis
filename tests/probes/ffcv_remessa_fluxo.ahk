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

janelaSintetica := ""
falhou := false

try {
    if !IniciarExecucao("ffcv_remessa_fluxo")
        throw Error("Nao iniciou execucao de probe")

    ; Entrada invalida para antes do MV: nem chega a procurar o FFCV.
    entradaRecusada := false
    try {
        InserirContasNaRemessa("12a", "", "", "ambulatorio", ["123456"], false)
    } catch ValueError {
        entradaRecusada := true
    }
    if !entradaRecusada
        throw Error("A entrada aceitou convenio invalido sem recusar antes do MV")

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
    for numeroBotao in [1, 2, 3, 4, 5, 6, 7, 8, 9]
        tela.AddButton(, "Botao " numeroBotao)
    tela.AddButton(, "Inserir Conta")
    tela.Show("w460 h300")
    janelaSintetica := "ahk_id " tela.Hwnd
    TrazerAFrente(janelaSintetica, Configuracao.TimeoutControle)

    if !PopupContaTemControles(janelaSintetica)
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

    FileAppend("OK: ffcv_remessa_fluxo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    falhou := true
    RegistrarFalhaProbe(erro)
} finally {
    if (janelaSintetica != "" && WinExist(janelaSintetica))
        try WinClose(janelaSintetica)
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