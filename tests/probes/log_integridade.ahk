#Requires AutoHotkey v2.0
#SingleInstance Off

; Prova que o log de integridade e realmente gravado. Antes deste probe nada
; exercitava GravarLogIntegridade: o probe de integridade.ahk cobre so a
; biblioteca pura, entao o SplitPath invertido em partida.ahk passou sem ninguem
; ver o arquivo nunca aparecer.
#Include ..\..\lib\incluir.ahk

probe_pid := DllCall("GetCurrentProcessId")
probe_raiz := A_Temp "\PraxisV3-log-integridade-" probe_pid
probe_marcador := A_Temp "\Praxis\log_integridade-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")
if DirExist(probe_raiz)
    DirDelete(probe_raiz, true)

try {
    caminho := probe_raiz "\" Configuracao.ArquivoLogIntegridade

    falhaAusente := Map("caminho", "WebView2Loader\x64.dll", "motivo", "ausente")
    if !GravarLogIntegridade(caminho, [falhaAusente])
        throw Error("GravarLogIntegridade devolveu falso em caminho gravavel")
    if !FileExist(caminho)
        throw Error("GravarLogIntegridade pediu o caminho " caminho " e devolveu sucesso sem criar o arquivo")

    conteudo := FileRead(caminho, "UTF-8")
    linhas := StrSplit(RTrim(conteudo, "`r`n"), "`n")
    if (linhas.Length != 2)
        throw Error("Log de integridade deveria ter cabecalho e uma linha; veio " linhas.Length)
    if !RegExMatch(linhas[1], "^\[\d{2}:\d{2}:\d{2}\] Integridade do runtime: falha")
        throw Error("Cabecalho do log de integridade ausente ou invalido: " linhas[1])
    if !InStr(linhas[2], "WebView2Loader\x64.dll | ausente")
        throw Error("Linha de falha ausente do log de integridade: " linhas[2])

    ; Chamada seguinte anexa: o log acumula falhas, como o contrato exige.
    falhaDivergente := Map(
        "caminho", "app\ui\assets\logo.png",
        "motivo", "divergente",
        "esperado", "hash-esperado",
        "obtido", "hash-obtido"
    )
    if !GravarLogIntegridade(caminho, [falhaDivergente])
        throw Error("Segunda chamada de GravarLogIntegridade devolveu falso")
    linhas := StrSplit(RTrim(FileRead(caminho, "UTF-8"), "`r`n"), "`n")
    if (linhas.Length != 4)
        throw Error("Segunda chamada nao anexou; o log tem " linhas.Length " linhas em vez de 4")
    if !InStr(linhas[4], "logo.png | divergente (esperado hash-esperado, obtido hash-obtido)")
        throw Error("A segunda falha nao entrou no log: " linhas[4])

    ; Caminho impossivel devolve falso em vez de lancar: quem chama decide a
    ; MsgBox, e um log que nao pode ser gravado nao pode derrubar a partida.
    probe_bloqueio := probe_raiz "-arquivo"
    FileAppend("bloqueio", probe_bloqueio, "UTF-8")
    if GravarLogIntegridade(probe_bloqueio "\x.txt", [
        Map("caminho", "x", "motivo", "ausente")
    ])
        throw Error("GravarLogIntegridade aceitou caminho sob arquivo comum")
    FileDelete(probe_bloqueio)
} catch as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if DirExist(probe_raiz)
        DirDelete(probe_raiz, true)
}

FileAppend("OK: log_integridade`n", probe_marcador, "UTF-8")
if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: log de integridade")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: log_integridade`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
