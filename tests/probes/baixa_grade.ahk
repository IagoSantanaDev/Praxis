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
; O seletor real do MV fica guardado para o finally do bloco de popup devolver
; o global ao que era: apontar para `ahk_id 0` faria todo `ModalAberto` do
; probe responder falso depois do teste.
MV_MODAL_FORMS_REAL := MV_MODAL_FORMS
probe_modalFim := ""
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

    ; O segundo bloco tem o mesmo padrao do primeiro e mesmo assim entra na
    ; contagem: `PadraoBloco` compara so devolvido/recebido, entao bloco de
    ; padrao repetido pode trazer contas diferentes. O preco, medido: como a
    ; marca `marcada` e por bloco, as duas linhas que o fluxo acabou de marcar
    ; voltam como "ja recebidas" e o total vai de 1 para 4. E o que o
    ; "(aproq.)" do item de contagens declara ao operador.
    blocoRepetido := ProcessarBlocoSemContas(janela, "1234567", coletaSemContas)
    if (blocoRepetido["repetido"] != 1 || blocoRepetido["marcadas"] != 0)
        throw Error("O segundo bloco deveria repetir o padrao sem marcar linha")
    if (coletaSemContas["jaRecebidas"] != 4 || coletaSemContas["devolvidas"] != 2)
        throw Error("Bloco de padrao repetido nao entrou na contagem: jaRecebidas="
            coletaSemContas["jaRecebidas"] ", devolvidas=" coletaSemContas["devolvidas"])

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
    if (ItensAcumulados().Length != 0)
        throw Error("Fluxo de tela emitiu aviso de devolvida; regra pertence ao macro")

    ; ─── Popup de fim durante o avanço ────────────────────────────────────
    ; O popup de fim **pode aparecer na primeira, na segunda ou na terceira
    ; linha**, não só quando o cursor passa da última (observação do usuário em
    ; 2026-10-16). Por isso `AvancarGrid` confere o modal entre um `{Down}` e
    ; outro, e este bloco existe para provar que a conferência funciona.
    ;
    ; Medido em 2026-10-16 varrendo o atraso do timer de 20 a 140 ms: um modal
    ; que abre a qualquer momento durante a chamada é visto, de 31 ms a 125 ms,
    ; porque o popup é janela **persistente** — uma vez aberto, a próxima
    ; `ModalAberto` o vê.
    ;
    ; **O limite deste teste, e é importante:** o modal aqui abre por timer,
    ; independente do cursor. Ele prova que `AvancarGrid` enxerga um popup que
    ; apareceu durante o avanço. **Não** prova que o popup do MV apareça, nem
    ; em que linha, nem o que ele faz com as teclas restantes. Quem responde é
    ; a rodada no MV, e é a razão de a conferência ter voltado para dentro do
    ; laço.
    ;
    ; O botão do modal precisa fechar a janela: `FecharModal` clica e depois
    ; espera sumir, e botão inerte faz `FecharPopupFim` lançar.
    ;
    ; Passo 1 — contrato do retorno: sem popup, "tem mais", e o chamador segue.
    MV_MODAL_FORMS := "ahk_id 0"
    if AvancarGrid(janela)
        throw Error("AvancarGrid devolviu fim de grid sem popup de fim aberto")
    Sleep(200)

    ; Passo 2 — popup já aberto antes do avanço: entra pela primeira conferência.
    modal := Gui("+ToolWindow", "Forms Popups de Fim")
    botaoModal := modal.AddButton("x10 y10 w60 h24", "OK")
    botaoModal.OnEvent("Click", FecharModalDeFim)
    modal.Show("w100 h70")
    Sleep(200)
    ; `ModalAberto` lê o global; sem apontar para o modal, `WinExist` procuraria
    ; o `ahk_id` da tela real do MV e nunca acharia.
    MV_MODAL_FORMS := "ahk_id " modal.Hwnd
    probe_modalFim := "ahk_id " modal.Hwnd
    if !AvancarGrid(janela)
        throw Error("AvancarGrid nao fechou o popup de fim que ja estava aberto")
    Sleep(200)

    ; Passo 3 — popup que abre **durante** o avanço. Só o timer cria a janela,
    ; nunca `modal.Show()`: o `WinClose` do passo 2 descarta a janela do `Gui`, e
    ; mostrar de novo deixaria o seletor apontando para um `ahk_id` morto — foi
    ; o que fez a primeira versão deste teste reprovar com erro de foco, sem
    ; nenhuma relação com o `AvancarGrid`.
    ; Atraso de 80 ms dentro da janela medida de 31..125 ms. O timer do Windows
    ; atrasa — pedidos de 20 ms dispararam em 94 —, por isso o teste repete até
    ; 3 vezes antes de reprovar: a janela é larga, o retry é rede de segurança,
    ; e não o mecanismo.
    detectado := false
    Loop 3 {
        MV_MODAL_FORMS := "ahk_id 0"
        probe_modalFim := ""
        SetTimer(AbrirModalDeFim, 80)
        if AvancarGrid(janela) {
            detectado := true
            break
        }
        Sleep(400)
    }
    SetTimer(AbrirModalDeFim, 0)
    if !detectado
        throw Error("AvancarGrid nao identificou o popup de fim que abriu durante o proprio avanco")
    Sleep(200)
    if WinExist(probe_modalFim)
        throw Error("AvancarGrid devolveu fim de grid deixando o popup aberto")

    ; Passo 4 — popup aberto **antes de um clique de leitura** do bloco com
    ; contas. `ProcessarBlocoComContas` para sem clicar e sinaliza `modal` (a
    ; parte com dente: no código antigo a chave nem existe). `ColetarGrid` então
    ; fecha o popup, relê o bloco e encerra a coleta. **Limites:** o modal aqui é
    ; uma janela sem dono e a grade sintética ainda ativa com ele aberto, então o
    ; erro de ativação do MV real só a rodada no MV prova; e o modal já está
    ; aberto no começo, então a deduplicação de linhas lidas antes dele não é
    ; exercida.
    probe_modalFim := ""
    modalLeitura := Gui("+ToolWindow", "Forms Popups de Fim")
    botaoLeitura := modalLeitura.AddButton("x10 y10 w60 h24", "OK")
    botaoLeitura.OnEvent("Click", FecharModalDeFim)
    modalLeitura.Show("w100 h70")
    probe_modalFim := "ahk_id " modalLeitura.Hwnd
    MV_MODAL_FORMS := probe_modalFim
    Sleep(200)
    blocoModal := ProcessarBlocoComContas(janela, "1234567", NovaColeta())
    if (!blocoModal["modal"] || blocoModal["novos"] != 0 || !WinExist(probe_modalFim))
        throw Error("Bloco com modal aberto nao parou antes de ler, ou fechou o popup sozinho")
    coletaModal := ColetarGrid(janela, "1234567")
    if WinExist(probe_modalFim)
        throw Error("ColetarGrid deixou o popup aberto")
    if (coletaModal["linhas"].Length != 3)
        throw Error("ColetarGrid nao releu o bloco depois do modal: linhas=" coletaModal["linhas"].Length)
    MV_MODAL_FORMS := MV_MODAL_FORMS_REAL

    FileAppend("OK: baixa_grade`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    SetTimer(AbrirModalDeFim, 0)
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

FecharModalDeFim(controle, *) {
    global probe_modalFim
    if probe_modalFim != "" && WinExist(probe_modalFim)
        WinClose(probe_modalFim)
    return
}

; Timer de uma tacada so: `AbrirModalDeFim` desliga a si mesmo ao disparar, o
; que faz `SetTimer(Fn, 0)` no `finally` valer tambem para quem nunca disparou.
AbrirModalDeFim() {
    global probe_modalFim
    SetTimer(AbrirModalDeFim, 0)
    if probe_modalFim != ""
        return
    modal := Gui("+ToolWindow", "Forms Popups de Fim")
    botao := modal.AddButton("x10 y10 w60 h24", "OK")
    botao.OnEvent("Click", FecharModalDeFim)
    modal.Show("w100 h70")
    probe_modalFim := "ahk_id " modal.Hwnd
    global MV_MODAL_FORMS
    MV_MODAL_FORMS := probe_modalFim
    return
}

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
