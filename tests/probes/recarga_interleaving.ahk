#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\incluir.ahk

probe_falhas := []
probe_conclusao_durante_core_vazio := false
probe_marcador := A_Temp "\Praxis\recarga_interleaving-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaInterleaving)
DirCreate(A_Temp "\Praxis")

ConferirInterleaving(condicao, mensagem) {
    global probe_falhas
    if !condicao
        probe_falhas.Push(mensagem)
}

LerSnapshotInterleaving(core) {
    return JSON.parse(core.ExecuteScriptAsync(
        "({estado:document.getElementById('s-txt').textContent,"
        . "logs:Array.from(document.querySelectorAll('#log .ll')).map(linha => linha.textContent)})"
    ).await(5000))
}

ContarLinhaInterleaving(snapshot, trecho) {
    quantidade := 0
    for linha in snapshot["logs"] {
        if InStr(linha, trecho)
            quantidade += 1
    }
    return quantidade
}

class ProbeNavigationArgs {
    __New(uri) {
        this.Uri := uri
        this.Cancel := false
    }
}

class ProbeWebMessageArgs {
    __New(source, message) {
        this.Source := source
        this.message := message
    }

    TryGetWebMessageAsString() {
        return this.message
    }
}

ProbeConclusaoDuranteJanelaVazia() {
    global ponte_ui, probe_conclusao_durante_core_vazio

    if ponte_ui["core"] {
        SetTimer(ProbeConclusaoDuranteJanelaVazia, -1)
        return
    }

    probe_conclusao_durante_core_vazio := true
    NotificarConclusaoMacroUI(Map(
        "categoria", Configuracao.CategoriaOk,
        "resumo", "resultado_probe_interleaving",
        "itens", []
    ))
}

try {
    html := FileRead(
        A_ScriptDir "\..\..\lib\ui\index.html",
        Configuracao.CodificacaoUtf8
    )
    catalogo := MontarCatalogo([])
    loader := A_ScriptDir "\..\..\vendor\WebView2Loader\WebView2Loader-x64.dll"

    IniciarPonteUI(html, catalogo, loader)
    ConferirInterleaving(ponte_ui["pronta"], "handshake inicial nao concluiu")

    BloquearNavegacaoPonteUI("", ProbeNavigationArgs("data:text/html,probe"))
    SetTimer(TimeoutRecargaPonteUI, 0)
    ConferirInterleaving(!ponte_ui["pronta"]
        && !ponte_ui["controller"].IsVisible
        && !DllCall("user32\IsWindowVisible", "ptr", ponte_ui["host"].Hwnd, "int"),
        "inicio da recarga deveria ocultar host e controller")

    if !IniciarExecucao("probe_recarga_interleaving")
        throw Error("nao iniciou execucao de probe")

    SetTimer(ProbeConclusaoDuranteJanelaVazia, -1)
    TimeoutRecargaPonteUI()

    ConferirInterleaving(probe_conclusao_durante_core_vazio,
        "conclusao nao executou durante janela com core vazio")
    ConferirInterleaving(EstadoAtual() = Configuracao.EstadoOciosa,
        "conclusao deveria encerrar execucao durante reconstrucao")

    limite := A_TickCount + 10000
    while !ponte_ui["pronta"] && ((A_TickCount - limite) <= 0)
        Sleep(20)
    ConferirInterleaving(ponte_ui["pronta"],
        "handshake da reconstrucao nao concluiu")

    if ponte_ui["pronta"] {
        limite := A_TickCount + 10000
        snapshot := Map()
        quantidadeResultado := 0
        while ((snapshot.Count = 0 || quantidadeResultado = 0)
            && ((A_TickCount - limite) <= 0)) {
            snapshot := LerSnapshotInterleaving(ponte_ui["core"])
            if snapshot.Count
                quantidadeResultado := ContarLinhaInterleaving(snapshot, "resultado_probe_interleaving")
            if !quantidadeResultado
                Sleep(20)
        }
        ConferirInterleaving(quantidadeResultado = 1,
            "UI deveria receber exatamente um resultado apos o handshake")
        ConferirInterleaving(!ponte_ui["fim_pendente"],
            "resultado pendente deveria ser limpo apos envio")

        if (quantidadeResultado = 1) {
            catalogosAntes := ContarLinhaInterleaving(snapshot, "Catálogo carregado sem macros.")
            argsHandshake := ProbeWebMessageArgs(
                "about:blank",
                JSON.stringify(Map("tipo", Configuracao.MensagemInterfacePronta))
            )
            ReceberMensagemPonteUI("", argsHandshake)
            limite := A_TickCount + 10000
            catalogosDepois := catalogosAntes
            while (catalogosDepois <= catalogosAntes
                && ((A_TickCount - limite) <= 0)) {
                snapshot := LerSnapshotInterleaving(ponte_ui["core"])
                catalogosDepois := ContarLinhaInterleaving(snapshot, "Catálogo carregado sem macros.")
                if (catalogosDepois <= catalogosAntes)
                    Sleep(20)
            }
            quantidadeResultado := ContarLinhaInterleaving(snapshot, "resultado_probe_interleaving")
            ConferirInterleaving(catalogosDepois > catalogosAntes,
                "handshake repetido nao reenviou catalogo")
            ConferirInterleaving(quantidadeResultado = 1,
                "handshake repetido nao deveria duplicar o resultado")
        }
    }
} catch as erro {
    probe_falhas.Push(erro.Message)
}

SetTimer(TimeoutRecargaPonteUI, 0)
SetTimer(TimeoutRecuperacaoPonteUI, 0)
if (EstadoAtual() = Configuracao.EstadoRodando)
    EncerrarExecucao(Configuracao.EstadoParado)
try FecharPonteUI()
catch as erro
    probe_falhas.Push(erro.Message)

if probe_falhas.Length {
    FileAppend("FAIL: recarga_interleaving`n" JoinTextos(probe_falhas, "`n") "`n",
        probe_marcador, "UTF-8")
    ExitApp(1)
}

FileAppend("OK: recarga_interleaving`n", probe_marcador, "UTF-8")
ExitApp(0)

RegistrarFalhaInterleaving(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: recarga_interleaving`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
