; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Dono do host e do controller WebView2: criacao, medidas, visibilidade,
; recarga e limpeza. O Map ponte_ui permanece compartilhado com a fachada.

CriarControllerPonteUI(caminhoWebViewLoader) {
    global ponte_ui

    ; Pasta de dados propria, sob %LOCALAPPDATA%\\Praxis\\WebView2, em vez do
    ; perfil real do Edge (decisao do achado 2 da auditoria): evita misturar
    ; cache/cookies/historico do operador e conflito de lock/versao com o Edge.
    dataDir := A_AppData "\\..\\Local\\Praxis\\WebView2"
    try DirCreate(dataDir)
    catch OSError {
        ; Pasta ja existe ou nao pude ser criada: o wrapper usa o perfil do
        ; Edge como fallback, que e o comportamento anterior.
    }
    ; O wrapper expira sozinho em 60 s: e o mesmo prazo do handshake, e o
    ; prazo unico do Anexo D.
    controller := WebView2.CreateControllerAsync(
        ponte_ui["host"].Hwnd, 0, dataDir, "", caminhoWebViewLoader
    ).await(Configuracao.TimeoutControllerWebviewMs)
    if !(controller is WebView2.Controller)
        throw ErroFatal("O controller do WebView2 nao foi criado", "IniciarPonteUI")
    return controller
}

; Monta controller e core, aplica settings e handlers e guarda os dois no Map.
; IniciarPonteUI e TimeoutRecargaPonteUI chamam a mesma peca; a ordem de
; navegar, ocultar e armar timer e de cada caminho.
MontarCorePonteUI(caminhoWebViewLoader) {
    global ponte_ui

    ponte_ui["controller"] := CriarControllerPonteUI(caminhoWebViewLoader)
    ponte_ui["core"] := ponte_ui["controller"].CoreWebView2
    ConfigurarCorePonteUI(ponte_ui["core"])
    ponte_ui["core"].add_WebMessageReceived(ReceberMensagemPonteUI)
    ponte_ui["core"].add_NavigationStarting(BloquearNavegacaoPonteUI)
    return ponte_ui["core"]
}

ObterClientRectPonteUI() {
    global ponte_ui

    ; Controller.Bounds e um RECT em pixels do cliente do host. O wrapper
    ; tem Fill() para isso, mas ele le o tamanho no instante da criacao do
    ; controller — antes de a janela existir.
    rect := Buffer(16)
    DllCall("user32\GetClientRect", "ptr", ponte_ui["host"].Hwnd, "ptr", rect)
    return rect
}

ConfigurarCorePonteUI(core) {
    settings := core.Settings

    ; IsWebMessageEnabled e contrato, nao redundancia: PostWebMessageAsString
    ; falha com E_INVALIDARG quando o canal esta desligado.
    settings.IsWebMessageEnabled := true
    settings.AreDefaultContextMenusEnabled := false
    settings.AreDevToolsEnabled := false
    ; Achado 2 da auditoria: desligar host objects, barra de status, zoom,
    ; salvamento automatico de senha e autofill generico, que o padrao do
    ; wrapper deixa ligados.
    settings.AreHostObjectsAllowed := false
    settings.IsStatusBarEnabled := false
    settings.IsZoomControlEnabled := false
    ; IsPasswordAutosaveEnabled/IsGeneralAutofillEnabled vivem em outro IID
    ; (ICoreWebView2Settings6); o objeto devolvido por core.Settings pode nao
    ; implementa-lo. Desligar quando disponivel, sem quebrar a partida.
    try settings.IsPasswordAutosaveEnabled := false
    try settings.IsGeneralAutofillEnabled := false
}

FalharPonteUI(mensagem) {
    MsgBox(mensagem, Configuracao.TituloJanela, "Iconx")
    ExitApp(Configuracao.CodigoSaidaFalhaPartida)
}

TimeoutRecargaPonteUI() {
    global ponte_ui, ponte_ui_html, ponte_ui_caminho_loader

    if ponte_ui["pronta"]
        return

    try {
        ponte_ui["core"].Stop()
        ponte_ui["controller"].Close()
        ponte_ui["core"] := ""
        MontarCorePonteUI(ponte_ui_caminho_loader)
        ponte_ui["controller"].IsVisible := false
        SetTimer(TimeoutRecuperacaoPonteUI, -Configuracao.TimeoutHandshakeMs)
        ponte_ui["core"].NavigateToString(ponte_ui_html)
    } catch as erro {
        FalharPonteUI("A reconstrucao da interface falhou: " erro.Message)
    }
}

TimeoutRecuperacaoPonteUI() {
    global ponte_ui

    if !ponte_ui["pronta"]
        FalharPonteUI("A interface nao respondeu apos a reconstrucao.")
}

; Restaura se minimizada e ativa se estiver atras de outra janela; ja visivel
; e em primeiro plano, nao faz nada. Se o Windows recusar o foco, a janela
; pisca na barra de tarefas e a recusa nao e contornada.
TrazerPonteUIParaFrente() {
    global ponte_ui

    if !ponte_ui["host"]
        return

    janela := "ahk_id " ponte_ui["host"].Hwnd
    minimizada := WinGetMinMax(janela) = -1
    if (!minimizada && WinActive(janela))
        return

    if minimizada
        WinRestore(janela)
    WinActivate(janela)
}

RevelarPonteUI() {
    global ponte_ui

    ponte_ui["host"].Show("w" Configuracao.LarguraJanela " h" Configuracao.AlturaJanela)
    FixarTamanhoPonteUI()
    ArredondarCantosPonteUI()
    ponte_ui["controller"].Bounds := ObterClientRectPonteUI()
    ponte_ui["controller"].IsVisible := true
}

; Recorta a janela num retangulo de cantos redondos e devolve true quando o
; recorte foi aplicado. E o unico caminho para os quatro cantos: o Windows 11
; arredonda so os dois de cima e o Windows 10 nao arredonda janela sem moldura.
; Recorte de regiao e 1 bit, entao a curva nao tem antialias; o CSS do #app usa
; o mesmo raio para a borda seguir a curva. O tamanho e fixo
; (FixarTamanhoPonteUI), entao a regiao e calculada uma vez.
ArredondarCantosPonteUI() {
    global ponte_ui

    if !ponte_ui["host"]
        return false
    hwnd := ponte_ui["host"].Hwnd
    ; GetWindowRect, e nao WinGetPos: a regiao e em pixels fisicos.
    rect := Buffer(16)
    DllCall("user32\GetWindowRect", "ptr", hwnd, "ptr", rect)
    largura := NumGet(rect, 8, "int") - NumGet(rect, 0, "int")
    altura := NumGet(rect, 12, "int") - NumGet(rect, 4, "int")
    if (largura <= 0 || altura <= 0)
        return false
    diametro := Configuracao.RaioCantosJanela * 2
    regiao := DllCall("gdi32\CreateRoundRectRgn"
        , "int", 0, "int", 0, "int", largura + 1, "int", altura + 1
        , "int", diametro, "int", diametro, "ptr")
    if !regiao
        return false
    ; SetWindowRgn assume a posse da regiao quando da certo, por isso ela so e
    ; liberada no caminho de falha.
    if !DllCall("user32\SetWindowRgn", "ptr", hwnd, "ptr", regiao, "int", 1) {
        DllCall("gdi32\DeleteObject", "ptr", regiao)
        return false
    }
    return true
}

; Tamanho fixo: sem maximizar, sem redimensionar e sem Snap que altere o
; tamanho. Os estilos ja nao tem WS_THICKFRAME nem WS_MAXIMIZEBOX (medido em
; 2.0.30: Gui("-Caption") = 0x940A0000); estes dois handlers sao a barreira
; para Win+Up, menu de sistema e Snap, que nao passam por estilo.
FixarTamanhoPonteUI() {
    static fixado := false

    if fixado
        return
    fixado := true
    OnMessage(0x0024, LimitarTamanhoPonteUI) ; WM_GETMINMAXINFO
    OnMessage(0x0112, BloquearMaximizarPonteUI) ; WM_SYSCOMMAND
}

LimitarTamanhoPonteUI(wParam, lParam, msg, hwnd) {
    global ponte_ui

    if !ponte_ui["host"] || hwnd != ponte_ui["host"].Hwnd
        return
    WinGetPos(&x, &y, &largura, &altura, "ahk_id " hwnd)
    if (largura <= 0 || altura <= 0)
        return
    ; MINMAXINFO: ptMaxSize em 8, ptMaxPosition em 16, ptMinTrackSize em 24 e
    ; ptMaxTrackSize em 32. Cada campo e um LONG.
    NumPut("int", largura, lParam, 8)
    NumPut("int", altura, lParam, 12)
    NumPut("int", x, lParam, 16)
    NumPut("int", y, lParam, 20)
    NumPut("int", largura, lParam, 24)
    NumPut("int", altura, lParam, 28)
    NumPut("int", largura, lParam, 32)
    NumPut("int", altura, lParam, 36)
    return 0
}

BloquearMaximizarPonteUI(wParam, lParam, msg, hwnd) {
    global ponte_ui

    if !ponte_ui["host"] || hwnd != ponte_ui["host"].Hwnd
        return
    comando := wParam & 0xFFF0
    if (comando = 0xF030 || comando = 0xF000) ; SC_MAXIMIZE, SC_SIZE
        return 0
}

; Move loop do sistema sem transformar o cabecalho em non-client: o hit-test
; continua cliente, entao o Windows nao gera WM_NCLBUTTONDBLCLK e o duplo
; clique nao maximiza. PostMessage (e nao SendMessage) para o callback da UI
; terminar antes de o move loop comecar.
ArrastarPonteUI() {
    global ponte_ui

    if !ponte_ui["host"]
        return
    ; O clique nasceu dentro da WebView2, que esta com a captura do mouse. Sem
    ; soltar a captura, o move loop comeca e nao recebe WM_MOUSEMOVE: a janela
    ; fica parada (medido no executavel do pacote, com mouse real).
    DllCall("user32\ReleaseCapture")
    ; WM_NCLBUTTONDOWN le o ponto do clique no lParam, em pixels de tela. Com 0
    ; a janela saltaria para o canto; GetCursorPos nao depende do CoordMode do
    ; thread, ao contrario de MouseGetPos.
    ponto := Buffer(8)
    DllCall("user32\GetCursorPos", "ptr", ponto)
    x := NumGet(ponto, 0, "int")
    y := NumGet(ponto, 4, "int")
    PostMessage(0x00A1, 2, (y << 16) | (x & 0xFFFF), , "ahk_id " ponte_ui["host"].Hwnd)
}

MinimizarPonteUI() {
    global ponte_ui

    if ponte_ui["host"]
        ponte_ui["host"].Minimize()
}

; Sem o parametro obrigatorio: o OnEvent("Close") passa o Gui e a acao
; "fechar" chama sem argumentos; o variadico aceita os dois.
SolicitarSaidaPraxis(*) {
    ExitApp()
}

FecharPonteUI() {
    global ponte_ui, ponte_ui_html, ponte_ui_caminho_loader, ponte_ui_inicializando

    controller := ponte_ui["controller"]
    falhas := []
    if controller {
        try controller.CoreWebView2.Stop()
        catch Any as erro
            falhas.Push("CoreWebView2.Stop: " erro.Message)

        try controller.Close()
        catch Any as erro
            falhas.Push("Controller.Close: " erro.Message)
    }
    ponte_ui := CriarPonteUI()
    ponte_ui_html := ""
    ponte_ui_caminho_loader := ""
    ponte_ui_inicializando := false

    if falhas.Length
        throw Error("Falha ao fechar WebView2: " JoinTextos(falhas, "; "), "FecharPonteUI", falhas)
}
