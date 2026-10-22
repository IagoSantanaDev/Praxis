; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Ponte com a interface: cria o host e o WebView2 ocultos, espera o
; handshake da tela, envia catalogo e estado, e so entao revela.
; A UI fica embutida por NavigateToString.
; A fachada coordena inicializacao e ciclo de vida; contrato_ui.ahk cuida das
; mensagens. Finalizacao fica em encerramento.ahk; log, em registro.ahk.

ponte_ui := CriarPonteUI()
ponte_ui_html := ""
ponte_ui_caminho_loader := ""
ponte_ui_inicializando := false

; Forma do Map de estado da ponte. Mora com a fachada, que e dona do Map;
; janela_ui.ahk so consome as chaves.
CriarPonteUI() {
    return Map(
        "host", "",
        "controller", "",
        "core", "",
        "catalogo", Map(),
        "pronta", false,
        "fim_pendente", ""
    )
}

EsperarHandshakePonteUI() {
    global ponte_ui

    ; A thread da partida espera aqui; o callback do WebView2 roda em outra.
    ; Prazo por decorrido, pela mesma razão das esperas do MV: a soma com
    ; A_TickCount zera em ~49,7 dias de máquina ligada.
    inicio := A_TickCount
    while !ponte_ui["pronta"] {
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= Configuracao.TimeoutHandshakeMs)
            throw ErroFatal("A interface nao respondeu em "
                Configuracao.TimeoutHandshakeMs / 1000 " segundos", "IniciarPonteUI")
        Sleep(Configuracao.PollHandshakeMs)
    }
}

; ─── Partida ──────────────────────────────────────────────────────────────

IniciarPonteUI(html, catalogo, caminhoWebViewLoader) {
    global ponte_ui, ponte_ui_html, ponte_ui_caminho_loader, ponte_ui_inicializando

    if ponte_ui["controller"]
        throw ErroFatal("A ponte de interface ja foi iniciada", "IniciarPonteUI")

    if !FileExist(caminhoWebViewLoader)
        throw ErroFatal("WebView2Loader nao encontrado em " caminhoWebViewLoader, "IniciarPonteUI")
    if (StrPut(html, Configuracao.CodificacaoUtf8) - 1) > Configuracao.LimiteHtmlWebViewBytes {
        limiteMb := Configuracao.LimiteHtmlWebViewBytes / 1024 / 1024
        throw ErroFatal("A interface excede o limite de " limiteMb " MB do WebView2", "IniciarPonteUI")
    }
    if !(catalogo is Map)
        throw ValueError("Catalogo deve ser um Map", "IniciarPonteUI", catalogo)

    ponte_ui_html := html
    ponte_ui_caminho_loader := caminhoWebViewLoader
    ponte_ui_inicializando := true

    ; A janela nao e mostrada aqui: nada aparece antes do handshake, e uma
    ; janela vazia por um segundo e pior que esperar.
    ; Fill() do wrapper le o tamanho de um host que ainda nao existe; o
    ; Bounds e sincronizado em RevelarPonteUI, depois do Show.
    ; Sem moldura: os botoes de minimizar e fechar moram na UI, e o arraste e
    ; uma mensagem explicita. Sem +Resize e sem legenda, MinSize nao teria uso.
    ponte_ui["host"] := Gui("-Caption", Configuracao.TituloJanela)
    ponte_ui["host"].BackColor := Configuracao.CorFundoJanela
    ; O X solicita a saida; o OnExit central e o unico dono das limpezas.
    ponte_ui["host"].OnEvent("Close", SolicitarSaidaPraxis)

    MontarCorePonteUI(caminhoWebViewLoader)
    ponte_ui["catalogo"] := catalogo

    ponte_ui["core"].NavigateToString(html)

    ponte_ui["controller"].IsVisible := false
    EsperarHandshakePonteUI()
    ResponderInterfacePronta()
    RevelarPonteUI()
    ponte_ui_inicializando := false
}

BloquearNavegacaoPonteUI(sender, args) {
    global ponte_ui

    ; Uri e o endereco navegado; Source e a origem do documento. Sao coisas
    ; diferentes: NavigateToString navega para um data URI do proprio HTML, e
    ; o documento resultante tem origem about:blank. Comparar Uri com
    ; about:blank cancelava a navegacao inicial e a tela nunca carregava.
    if (InStr(args.Uri, "data:text/html") != 1)
        args.Cancel := true

    if args.Cancel || !ponte_ui["pronta"]
        return

    ponte_ui["pronta"] := false
    ponte_ui["controller"].IsVisible := false
    ponte_ui["host"].Hide()
    SetTimer(TimeoutRecargaPonteUI, -Configuracao.TimeoutHandshakeMs)
}
