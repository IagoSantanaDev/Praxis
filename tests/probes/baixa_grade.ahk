#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\base\mv\imagens.ahk
#Include ..\..\lib\base\mv\popups.ahk
#Include ..\..\lib\telas\baixa_documentos\constantes.ahk
#Include ..\..\lib\telas\baixa_documentos\auxiliares.ahk
#Include ..\..\lib\telas\baixa_documentos\partes.ahk

probe_marcador := A_Temp "\Praxis\baixa_grade-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
raizLog := A_Temp "\Praxis\baixa-grade-" A_ScriptHwnd
clipboardSalvo := ClipboardAll()
modoMouseAnterior := CoordMode("Mouse", "Screen")
janelaTeste := Gui("+ToolWindow", "Grade Baixa Sintetica")
BAIXA_CHECK_DEVOLVIDO := []
BAIXA_CHECK_RECEBIDO := []
controlesDevolvido := []
controlesRecebido := []
camposConta := []
camposConvenio := []

for indice, y in BAIXA_GRID_LINHAS_Y {
    controleDevolvido := janelaTeste.AddCheckbox("x10 y" y " w80 h20", "Dev " indice)
    controleRecebido := janelaTeste.AddCheckbox("x100 y" y " w80 h20", "Rec " indice)
    BAIXA_CHECK_DEVOLVIDO.Push(ControlGetClassNN(controleDevolvido.Hwnd))
    BAIXA_CHECK_RECEBIDO.Push(ControlGetClassNN(controleRecebido.Hwnd))
    controlesDevolvido.Push(controleDevolvido)
    controlesRecebido.Push(controleRecebido)
    camposConta.Push(janelaTeste.AddEdit("x252 y" y " w70 h20", Format("1000000{}", indice)))
    camposConvenio.Push(janelaTeste.AddEdit("x491 y" y " w60 h20", Format("1{}", indice)))
}

try {
    janelaTeste.Show("w600 h700")
    janela := "ahk_id " janelaTeste.Hwnd
    if !IniciarExecucao("baixa_grade_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(raizLog)

    controlesDevolvido[3].Value := 1
    controlesRecebido[2].Value := 1
    coletaSemContas := NovaColeta()
    blocoSemContas := ProcessarBlocoSemContas(janela, "1234567", coletaSemContas)
    if (blocoSemContas["marcadas"] != 2 || coletaSemContas["marcadas"] != 2)
        throw Error("Modo sem contas nao marcou exatamente duas linhas pendentes")
    if (coletaSemContas["jaRecebidas"] != 1 || coletaSemContas["devolvidas"] != 1)
        throw Error("Contagens aproximadas do modo sem contas divergiram")
    if (LerCheckbox(janela, BAIXA_CHECK_RECEBIDO[1]) != 1
        || LerCheckbox(janela, BAIXA_CHECK_RECEBIDO[2]) != 1
        || LerCheckbox(janela, BAIXA_CHECK_RECEBIDO[4]) != 1)
        throw Error("Modo sem contas nao preservou/marcou o estado esperado")

    EncerrarExecucao(Configuracao.EstadoOciosa)
    if !IniciarExecucao("baixa_grade_contas_probe")
        throw Error("Nao iniciou segunda execucao de probe")
    IniciarRegistroNaPasta(raizLog)
    for controle in controlesDevolvido
        controle.Value := 0
    for controle in controlesRecebido
        controle.Value := 0
    controlesRecebido[2].Value := 1
    controlesDevolvido[3].Value := 1
            ControlSetText("10000001", camposConta[4].Hwnd, janela)
            ControlSetText("11", camposConvenio[4].Hwnd, janela)

    coletaComContas := NovaColeta()
    blocoComContas := ProcessarBlocoComContas(janela, "1234567", coletaComContas)
            if (blocoComContas["novos"] != 3 || coletaComContas["linhas"].Length != 3)
        throw Error("Modo com contas nao deduplicou: novos=" blocoComContas["novos"]
            ", linhas=" coletaComContas["linhas"].Length ", l1=" coletaComContas["linhas"][1]["conta"]
            "|" coletaComContas["linhas"][1]["convenio"] ", l4=" coletaComContas["linhas"][4]["conta"]
            "|" coletaComContas["linhas"][4]["convenio"] ", Edit1=" ControlGetText("Edit1", janela))
    if (coletaComContas["marcadas"] != 2 || coletaComContas["jaRecebidas"] != 1
        || coletaComContas["devolvidas"] != 1)
        throw Error("Contagens do modo com contas divergiram")
    if (coletaComContas["linhas"][3]["devolvido"] != 1
        || coletaComContas["linhas"][3]["conta"] != "10000003"
        || coletaComContas["linhas"][3]["convenio"] != "13")
        throw Error("Linha devolvida nao preservou conta, convenio e estado")
    if (LerCheckbox(janela, BAIXA_CHECK_RECEBIDO[1]) != 1
        || LerCheckbox(janela, BAIXA_CHECK_RECEBIDO[2]) != 1
        || LerCheckbox(janela, BAIXA_CHECK_RECEBIDO[4]) != 1)
        throw Error("Modo com contas alterou checkbox Recebido incorretamente")
        repetido := ProcessarBlocoComContas(janela, "1234567", coletaComContas)
        if (repetido["novos"] != 0 || coletaComContas["linhas"].Length != 3
            || coletaComContas["linhas"][1]["recebido"] != 1)
            throw Error("Mudancas Recebido causadas por marcacao nao deduplicaram corretamente")
    itens := ItensAcumulados()
    if (itens.Length != 1 || itens[1]["nivel"] != Configuracao.NivelItemAviso
        || itens[1]["rotulo"] != "1234567 | 10000003"
        || itens[1]["mensagem"] != Configuracao.TextoBaixaDevolvidaConta)
        throw Error("Aviso por conta devolvida divergiu")

    FileAppend("OK: baixa_grade`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    A_Clipboard := clipboardSalvo
    CoordMode("Mouse", modoMouseAnterior)
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao(Configuracao.EstadoOciosa)
    janelaTeste.Destroy()
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: baixa_grade")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: baixa_grade`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
