#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\incluir.ahk

probe_handshakes := 0
probe_oculta_durante_recarga := false
probe_falhas := []

ContarHandshakePonteUI(sender, args) {
    global probe_handshakes

    if args.Source != "about:blank"
        return
    dados := JSON.parse(args.TryGetWebMessageAsString())
    if (dados is Map) && dados.Has("tipo")
        && (dados["tipo"] = Configuracao.MensagemInterfacePronta)
        probe_handshakes += 1
}

VerificarOcultacaoRecarga(sender, args) {
    global ponte_ui, probe_oculta_durante_recarga

    if (InStr(args.Uri, "data:text/html") != 1)
        return

    hostVisivel := DllCall("user32\IsWindowVisible", "ptr", ponte_ui["host"].Hwnd, "int")
    probe_oculta_durante_recarga := !ponte_ui["pronta"]
        && !ponte_ui["controller"].IsVisible
        && !hostVisivel
}

ConferirRecarga(condicao, mensagem) {
    global probe_falhas
    if !condicao
        probe_falhas.Push(mensagem)
}

LerSnapshotUI(core) {
    return JSON.parse(core.ExecuteScriptAsync(
        "({estado:document.getElementById('s-txt').textContent,"
        . "logs:Array.from(document.querySelectorAll('#log .ll')).map(linha => linha.textContent)})"
    ).await(5000))
}

probe_marcador := A_Temp "\Praxis\recarga_ui-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    html := FileRead(
        A_ScriptDir "\..\..\lib\ui\index.html",
        Configuracao.CodificacaoUtf8
    )
    catalogo := MontarCatalogo([])
    loader := A_ScriptDir "\..\..\vendor\WebView2Loader\WebView2Loader-x64.dll"

    IniciarPonteUI(html, catalogo, loader)
    core := ponte_ui["core"]
    core.add_WebMessageReceived(ContarHandshakePonteUI)
    core.add_NavigationStarting(VerificarOcultacaoRecarga)

    ConferirRecarga(ponte_ui["pronta"], "handshake inicial nao concluiu")
    EnviarParaUI(FormarRegistro(Configuracao.NivelRegistroAviso, "registro anterior do probe"))
    EnviarParaUI(FormarFim(Configuracao.CategoriaOk, "fim anterior do probe", []))

    limite := A_TickCount + 10000
    snapshot := Map()
    while ((snapshot.Count = 0 || snapshot["logs"].Length < 3)
        && ((A_TickCount - limite) <= 0)) {
        snapshot := LerSnapshotUI(core)
        if (snapshot.Count = 0 || snapshot["logs"].Length < 3)
            Sleep(20)
    }
    ConferirRecarga(snapshot.Count && snapshot["logs"].Length = 3
        && InStr(snapshot["logs"][2], "registro anterior do probe")
        && InStr(snapshot["logs"][3], "fim anterior do probe"),
        "precondicao deveria exibir registro e fim antes da recarga")

    IniciarExecucao("probe_recarga")
    core.Reload()

    limite := A_TickCount + 10000
    while (probe_handshakes < 1) && ((A_TickCount - limite) <= 0)
        Sleep(20)
    ConferirRecarga(probe_handshakes = 1, "Reload() nao provocou segundo interface_pronta")
    ConferirRecarga(probe_oculta_durante_recarga,
        "host e controller deveriam ficar ocultos durante a recarga")

    limite := A_TickCount + 10000
    snapshot := Map()
    while ((snapshot.Count = 0 || snapshot["estado"] != "Rodando")
        && ((A_TickCount - limite) <= 0)) {
        snapshot := LerSnapshotUI(core)
        if (snapshot.Count = 0 || snapshot["estado"] != "Rodando")
            Sleep(20)
    }
    ConferirRecarga(snapshot.Count && snapshot["estado"] = "Rodando",
        "recarga deveria exibir estado vigente da execucao")
    if snapshot.Count {
        ConferirRecarga(snapshot["logs"].Length = 1
            && InStr(snapshot["logs"][1], "Catálogo carregado sem macros."),
            "recarga deveria exibir catalogo, sem replay de log ou fim")
    }
    ConferirRecarga(ponte_ui["pronta"] && ponte_ui["controller"].IsVisible,
        "host e controller deveriam ficar visiveis depois do segundo handshake")
    ConferirRecarga(DllCall("user32\IsWindowVisible", "ptr", ponte_ui["host"].Hwnd, "int"),
        "host deveria ficar visivel depois do segundo handshake")
} catch as erro {
    probe_falhas.Push(erro.Message)
}

if (EstadoAtual() = Configuracao.EstadoRodando)
    EncerrarExecucao(Configuracao.EstadoParado)
try FecharPonteUI()
catch as erro
    probe_falhas.Push(erro.Message)

if probe_falhas.Length {
    FileAppend("FAIL: recarga_ui`n" JoinTextos(probe_falhas, "`n") "`n",
        probe_marcador, "UTF-8")
    ExitApp(1)
}

FileAppend("OK: recarga_ui`n", probe_marcador, "UTF-8")
ExitApp(0)

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: recarga_ui`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
