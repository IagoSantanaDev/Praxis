#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\vendor\OCR.ahk
#Include ..\..\lib\base\mv\captura.ahk

; Janela sintetica, sem MV: prova que o print sai em PNG valido na pasta
; `imagens` ao lado do log, que um segundo print nao sobrescreve o primeiro e
; que falhar em salvar devolve "" com aviso no log, sem excecao.
probe_marcador := A_Temp "\Praxis\captura-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\Praxis-captura-" DllCall("GetCurrentProcessId") "-" A_TickCount
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
probe_janela := ""
ASSINATURA_PNG := "89504E470D0A1A0A"
TAMANHO_MINIMO_PNG := 100
BYTES_ASSINATURA_PNG := 8

try {
    if !IniciarExecucao("captura_probe")
        throw Error("Nao iniciou execucao de probe")
    IniciarRegistroNaPasta(probe_pasta)

    probe_janela := Gui("+ToolWindow", "Popup Sintetico")
    probe_janela.AddText("x20 y20 w200 h24", "1008 para conta: 13320774")
    probe_janela.Show("w260 h90")
    janela := "ahk_id " probe_janela.Hwnd

    primeiro := SalvarCapturaDoPopup(janela, "probe")
    if (primeiro = "" || !FileExist(primeiro))
        throw Error("O print nao foi salvo")
    pastaEsperada := probe_pasta "\captura_probe\" CAPTURA_PASTA_IMAGENS
    SplitPath(primeiro, , &pastaReal)
    if (pastaReal != pastaEsperada)
        throw Error("O print saiu fora de Logs\<macro>\imagens: " pastaReal)
    if (FileGetSize(primeiro) < TAMANHO_MINIMO_PNG)
        throw Error("O PNG saiu pequeno demais: " FileGetSize(primeiro))
    arquivo := FileOpen(primeiro, "r")
    cabecalho := Buffer(BYTES_ASSINATURA_PNG)
    arquivo.RawRead(cabecalho, BYTES_ASSINATURA_PNG)
    arquivo.Close()
    lido := ""
    Loop BYTES_ASSINATURA_PNG
        lido .= Format("{:02X}", NumGet(cabecalho, A_Index - 1, "UChar"))
    if (lido != ASSINATURA_PNG)
        throw Error("O arquivo nao tem assinatura PNG: " lido)

    segundo := SalvarCapturaDoPopup(janela, "probe")
    if (segundo = "" || segundo = primeiro || !FileExist(primeiro) || !FileExist(segundo))
        throw Error("O segundo print sobrescreveu o primeiro ou nao saiu")

    if (SalvarCapturaDoPopup("ahk_id 0", "probe_sem_janela") != "")
        throw Error("Janela inexistente deveria devolver vazio")
    if !InStr(FileRead(CaminhoLogAtual(), "UTF-8"), "Captura: nao salvei o print do popup (probe_sem_janela)")
        throw Error("A falha de captura nao deixou aviso no log")

    FileAppend("OK: captura`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if (EstadoAtual() = Configuracao.EstadoRodando || EstadoAtual() = Configuracao.EstadoParando)
        EncerrarExecucao("ociosa")
    if IsObject(probe_janela)
        probe_janela.Destroy()
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: captura`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
