#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\execucao\diario.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\telas\relatorio_personalizado\constantes.ahk
#Include ..\..\lib\telas\relatorio_personalizado\auxiliares.ahk
#Include ..\..\lib\telas\relatorio_personalizado\partes.ahk
#Include ..\..\lib\telas\relatorio_personalizado\fluxo.ahk

probe_marcador := A_Temp "\Praxis\relatorio_fluxo-" A_ScriptHwnd ".txt"
probe_csv := A_Temp "\Praxis\relatorio-fluxo-" A_ScriptHwnd ".csv"
probe_ecoRotulo := ""
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; O `Edit1` do fixture carrega o rotulo do item selecionado, como no MV. O
; numero importa: `SelecionarRelatorio` le `RELATORIO_CAMPO_ROTULO`, que e
; "Edit1", e o ClassNN sai da ordem de criacao dos controles.
EspelharRotulo(controle, *) {
    global probe_ecoRotulo
    probe_ecoRotulo.Value := controle.Text
    return
}

try {
    if (CaminhoRelatorioCsv("12345") != Configuracao.PastaTrabalho "\12345.csv")
        throw Error("Caminho do relatorio nao ficou na pasta de trabalho com extensao .csv")
    if (CaminhoRelatorioCsvParaSalvar(CaminhoRelatorioCsv("relatorio_teste"))
        != Configuracao.PastaTrabalho "\relatorio_teste")
        throw Error("Dialogo Salvar como deveria receber o caminho sem .csv final")
    if (CaminhoRelatorioCsv("relatorio 2026") != Configuracao.PastaTrabalho "\relatorio 2026.csv")
        throw Error("Nome com espaco deveria ser aceito")

    nomesRecusados := ["", "   ", "a/b", "a\b", "a:b", "a*b", "a?b", 'a"b', "a<b", "a>b"
        , "a|b", "con", "NUL", "com1", "lpt9", "relatorio.", "relatorio "]
    for nome in nomesRecusados {
        try {
            CaminhoRelatorioCsv(nome)
            throw Error("Nome recusado deveria ter falhado: " DescreverValorRecusado(nome))
        } catch ValueError as erro {
            if (erro.What != "CaminhoRelatorioCsv")
                throw Error("Nome recusado nao identificou CaminhoRelatorioCsv")
        }
    }
    try {
        CaminhoRelatorioCsv(42)
        throw Error("Nome nao textual deveria ter falhado")
    } catch ValueError as erro {
        if (erro.What != "CaminhoRelatorioCsv")
            throw Error("Nome nao textual nao identificou CaminhoRelatorioCsv")
        if InStr(erro.Message, "recebido: 42") = 0
            throw Error("Mensagem de nome recusado nao trouxe o valor recebido")
    }

    SelecaoRelatorioValida(3, "REL  ATENDIMENTOS REMESSA  AMB")
    downsRecusados := [0, -1, 2.5, "3"]
    for downs in downsRecusados {
        try {
            SelecaoRelatorioValida(downs, "rotulo")
            throw Error("Quantidade de Downs recusada deveria ter falhado: " DescreverValorRecusado(downs))
        } catch ValueError as erro {
            if (erro.What != "SelecaoRelatorioValida")
                throw Error("Quantidade de Downs recusada nao identificou SelecaoRelatorioValida")
        }
    }
    for rotulo in ["", "   "] {
        try {
            SelecaoRelatorioValida(3, rotulo)
            throw Error("Rotulo recusado deveria ter falhado")
        } catch ValueError as erro {
            if (erro.What != "SelecaoRelatorioValida")
                throw Error("Rotulo recusado nao identificou SelecaoRelatorioValida")
        }
    }
    TextoGeradorValido("12345")
    for texto in ["", "   "] {
        try {
            TextoGeradorValido(texto)
            throw Error("Texto do gerador recusado deveria ter falhado")
        } catch ValueError as erro {
            if (erro.What != "TextoGeradorValido")
                throw Error("Texto do gerador recusado nao identificou TextoGeradorValido")
        }
    }

    if (DataGravacaoCsv(probe_csv) != "")
    if (DataGravacaoCsv(probe_csv) != "")
        throw Error("Arquivo inexistente nao deveria ter data de gravacao")
    if (DataGravacaoPrecisa(probe_csv) != "")
        throw Error("Arquivo inexistente nao deveria ter hora de escrita precisa")
    FileAppend("conteudo", probe_csv, "UTF-8")
    if (DataGravacaoCsv(probe_csv) == "" || DataGravacaoPrecisa(probe_csv) == "")
        throw Error("Arquivo existente nao devolveu hora de escrita")
    if (StrLen(DataGravacaoPrecisa(probe_csv)) != 19)
        throw Error("Hora de escrita precisa deveria sair em 19 digitos para ordenar como texto")
    dataAntes := DataGravacaoPrecisa(probe_csv)
    if (GravacaoAtualizada(probe_csv, dataAntes))
        throw Error("Arquivo sem reescrita nao deveria contar como gravacao nova")
    ; O caso que separa as duas leituras: reescrever dentro do MESMO segundo.
    ; Com FileGetTime, que so devolve segundo, nenhuma tentativa passa; com a
    ; leitura de 100 ns, a primeira ja passa. O lafo existe para nao depender
    ; de o par de escritas cair no mesmo segundo por acaso.
    mesmoSegundo := false
    tentativas := 0
    while (tentativas < 80 && !mesmoSegundo) {
        tentativas += 1
        segundoAntes := FileGetTime(probe_csv, "M")
        dataAntes := DataGravacaoPrecisa(probe_csv)
        FileAppend("conteudo numero " tentativas, probe_csv, "UTF-8")
        mesmoSegundo := FileGetTime(probe_csv, "M") = segundoAntes
            && GravacaoAtualizada(probe_csv, dataAntes)
    }
    if !mesmoSegundo
        throw Error("Reescrita dentro do mesmo segundo nao foi reconhecida apos " tentativas " tentativas")
    if !GravacaoAtualizada(probe_csv, "")
        throw Error("Arquivo novo (sem hora anterior) deveria contar como gravacao")
    if (GravacaoAtualizada(probe_csv, "9999999999999999999"))
        throw Error("Hora posterior nao deveria contar como gravacao")
    if (GravacaoAtualizada(A_Temp "\Praxis\nao-existe-" A_ScriptHwnd ".csv", ""))
        throw Error("Arquivo inexistente nunca conta como gravacao")
    FileDelete(probe_csv)

    ; ─── SelecionarRelatorio ───────────────────────────────────────────────
    ; O `Send` era cru e a seleção ia para a janela que estivesse na frente.
    ; O fixture é uma janela com um ListBox que espelha o item selecionado no
    ; `Edit1` — o mesmo arranjo do MV, onde a prova é o rótulo num Edit e a
    ; posição real vive no controle com foco.
    modalProbe := Gui("+ToolWindow", "Relatorios Personalizado Sintetico")
    listaRotulos := modalProbe.AddListBox("x10 y10 w220 h100"
        , ["REL  UM", "REL  DOIS", "REL  TRES", "REL  QUATRO", "REL  CINCO"])
    ecoRotulo := modalProbe.AddEdit("x10 y120 w220 h24", "")
    listaRotulos.OnEvent("Change", EspelharRotulo)
    modalProbe.Show("w260 h170")
    modal := "ahk_id " modalProbe.Hwnd
    probe_ecoRotulo := ecoRotulo
    WinActivate(modal)
    listaRotulos.Focus()
    Sleep(200)

    ; ListBox nasce sem seleção, então o primeiro `{Down}` já cai no item 1: três
    ; `{Down}` levam ao terceiro item, não dois.
    SelecionarRelatorio(modal, 3, "REL  TRES")
    if (LerTexto(modal, RELATORIO_CAMPO_ROTULO) != "REL  TRES")
        throw Error("SelecionarRelatorio nao deixou o rotulo esperado no Edit1: "
            LerTexto(modal, RELATORIO_CAMPO_ROTULO))

    ; Com outra janela na frente, o caminho tem de trazer o modal de volta: sem
    ; o `TrazerAFrente` as teclas iam para a rival e a troca de item acontecia
    ; na janela errada — o defeito que o `Send` cru escondia.
    janelaRival := Gui("+ToolWindow", "Janela Rival do Probe")
    janelaRival.Add("Edit")
    janelaRival.Show("w200 h80")
    WinActivate("ahk_id " janelaRival.Hwnd)
    if WinActive(modal)
        throw Error("A janela do probe nao saiu de frente; o caso nao esta montado")
    ; Sem `listaRotulos.Focus()` aqui de propósito: `Focus` num controle de uma
    ; janela que não está na frente **traz a janela**, e o caso de fundo não
    ; estaria montado. Ativar a janela dá o foco ao primeiro controle com tab,
    ; que é a lista.
    SelecionarRelatorio(modal, 1, "REL  QUATRO")
    if (LerTexto(modal, RELATORIO_CAMPO_ROTULO) != "REL  QUATRO")
        throw Error("SelecionarRelatorio nao recuperou a janela e selecionou na rival: "
            LerTexto(modal, RELATORIO_CAMPO_ROTULO))
    janelaRival.Destroy()

    ; Rótulo que a lista não tem: falha nomeada, não seleção silenciosa.
    try {
        SelecionarRelatorio(modal, 1, "REL  INEXISTENTE")
        throw Error("SelecionarRelatorio aceitou um rotulo que a lista nao tem")
    } catch ErroFatal as erro {
        if (erro.What != "SelecionarRelatorio")
            throw Error("Rotulo inexistente nao identificou SelecionarRelatorio")
        if InStr(erro.Message, "REL  INEXISTENTE") = 0
            throw Error("Falha de rotulo inexistente nao informou o esperado: " erro.Message)
    }
    modalProbe.Destroy()

    ; Entrada com nome invalido aborta antes de qualquer tela do MV.
    try {
        GerarRelatorioPersonalizado(3, "rotulo", "12345", "a/b")
        throw Error("Nome invalido na entrada nao foi recusado")
    } catch ValueError as erro {
        if (erro.What != "CaminhoRelatorioCsv")
            throw Error("Nome invalido na entrada nao identificou CaminhoRelatorioCsv")
    }

    ; Modal com hwnd morto e a falha do ultimo passo: e o que acontece se o MV
    ; recria o modal e o fluxo tentar clicar no Sair com o id antigo.
    try {
        SairDoRelatorioPersonalizado("ahk_id " A_ScriptHwnd, "ahk_id " A_ScriptHwnd, "")
        throw Error("Sair com hwnd inexistente nao foi recusado")
    } catch ErroFatal as erro {
        if (erro.What != "SairDoRelatorioPersonalizado")
            throw Error("Falha do Sair nao veio de SairDoRelatorioPersonalizado")
    }

    ; Com entrada valida e sem FFCV aberto, a falha vem de GarantirModulo: o
    ; fluxo nao fabrica erro proprio quando o modulo nao existe.
    if WinExist(MV_JANELA_FFCV)
        throw Error("Ha FFCV aberto nesta maquina; o caso so vale sem ele")
    try {
        GerarRelatorioPersonalizado(3, "rotulo", "12345", "12345")
        throw Error("Fluxo aceitou rodar sem o FFCV aberto")
    } catch ErroFatal as erro {
        if (erro.What != "GarantirModulo")
            throw Error("Falha sem FFCV nao veio de GarantirModulo")
    }

    FileAppend("OK: validacao e gravacao do relatorio personizado`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: relatorio_fluxo")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: relatorio_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
