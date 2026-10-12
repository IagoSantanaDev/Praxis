#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\processos.ahk

probe_resultado := A_Temp "\Praxis\processos-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

if (A_Args.Length && A_Args[1] = "--filho") {
    if (A_Args.Length != 5)
        ExitApp(91)
    if (A_Args[3] != "texto com espacos"
        || A_Args[4] != "aspas " Chr(34) "duplas" Chr(34)
        || A_Args[5] != "barra final\")
        ExitApp(92)
    FileAppend("roundtrip", A_Args[2], "UTF-8")
    ExitApp(37)
}

if (A_Args.Length && A_Args[1] = "--dormir") {
    Sleep(30000)
    ExitApp(0)
}

probe_pasta := A_Temp "\Praxis\processos-probe-" DllCall("GetCurrentProcessId") "-" A_TickCount
DirCreate(probe_pasta)
probe_marcador := probe_pasta "\filho com espacos.txt"

try {
    argumentos := [
        "/ErrorStdOut",
        A_ScriptFullPath,
        "--filho",
        probe_marcador,
        "texto com espacos",
        "aspas " Chr(34) "duplas" Chr(34),
        "barra final\"
    ]
    resultado := ExecutarFilho(A_AhkPath, argumentos, 10)
    if (resultado["pid"] <= 0 || resultado["exit_code"] != 37 || resultado["expirou"])
        throw Error("Resultado natural do filho esta incorreto")
    if (FileRead(probe_marcador, "UTF-8") != "roundtrip")
        throw Error("Argumentos do filho nao preservaram espacos, aspas ou barra final")

    resultadoTimeout := ExecutarFilho(A_AhkPath, ["/ErrorStdOut", A_ScriptFullPath, "--dormir"], 0.2)
    if (resultadoTimeout["pid"] <= 0 || resultadoTimeout["exit_code"] != "" || !resultadoTimeout["expirou"])
        throw Error("Timeout nao retornou pid, exit_code vazio e expirou verdadeiro")
    if ProcessExist(resultadoTimeout["pid"])
        throw Error("Filho continuou vivo depois da confirmacao do timeout")

    invalid_timeout_rejected := false
    try ExecutarFilho(A_AhkPath, [], 0)
    catch ValueError
        invalid_timeout_rejected := true
    if !invalid_timeout_rejected
        throw Error("Timeout zero foi aceito")

    invalid_executable_rejected := false
    try ExecutarFilho("executavel-relativo.exe", [], 1)
    catch ValueError
        invalid_executable_rejected := true
    if !invalid_executable_rejected
        throw Error("Executavel relativo foi aceito")

    caminhoRegistrado := RegistrarTemporario(probe_marcador)
    if (StrLower(caminhoRegistrado) != StrLower(probe_marcador))
        throw Error("Registro nao retornou caminho absoluto do temporario")
    ApagarTemporario(caminhoRegistrado)
    if FileExist(caminhoRegistrado)
        throw Error("ApagarTemporario deixou arquivo registrado no disco")

    ausente := probe_pasta "\ja-ausente.txt"
    RegistrarTemporario(ausente)
    ApagarTemporario(ausente)

    fora := A_Temp "\PraxisV3-fora-da-pasta.txt"
    fora_rejeitado := false
    try RegistrarTemporario(fora)
    catch ValueError
        fora_rejeitado := true
    if !fora_rejeitado
        throw Error("Temporario fora de %TEMP%\\Praxis foi aceito")

    ; O valor recusado viaja na Message: o construtor de Error coerce o Extra
    ; para String e objeto vira texto vazio, medido em 2.0.30.
    try ExecutarFilho("c:\inexistente\programa.exe", [], 1)
    catch ValueError as erroExecutavel {
        if !InStr(erroExecutavel.Message, "c:\inexistente\programa.exe")
            throw Error("Mensagem de executavel invalido nao traz o valor: " erroExecutavel.Message)
    }

    try ExecutarFilho(A_AhkPath, ["--testes"], -5)
    catch ValueError as erroTimeout {
        if !InStr(erroTimeout.Message, "-5")
            throw Error("Mensagem de timeout invalido nao traz o valor: " erroTimeout.Message)
    }

    ; Argumento nao-texto e recusado dentro do laco, entao o valor e o elemento
    ; solto, nao o Array inteiro.
    try ExecutarFilho(A_AhkPath, [42, "--testes"], 1)
    catch ValueError as erroArgumento {
        if !InStr(erroArgumento.Message, "(recebido: 42)")
            throw Error("Mensagem de argumento invalido nao traz o valor: " erroArgumento.Message)
    }

    ; E o Array inteiro quando a guarda que recusa e a do proprio Array.
    try ExecutarFilho(A_AhkPath, "--testes", 1)
    catch ValueError as erroArray {
        if !InStr(erroArray.Message, "(recebido: --testes)")
            throw Error("Mensagem de array invalido nao traz o valor: " erroArray.Message)
    }

    traversal := A_Temp "\Praxis\..\PraxisV3-traversal.txt"
    traversal_rejeitado := false
    try RegistrarTemporario(traversal)
    catch ValueError
        traversal_rejeitado := true
    if !traversal_rejeitado
        throw Error("Traversal para fora de %TEMP%\\Praxis foi aceito")

    diretorio_rejeitado := false
    try RegistrarTemporario(probe_pasta)
    catch ValueError
        diretorio_rejeitado := true
    if !diretorio_rejeitado
        throw Error("Diretorio foi aceito como temporario")

    lote1 := probe_pasta "\lote-1.txt"
    lote2 := probe_pasta "\lote-2.txt"
    FileAppend("lote1", lote1, "UTF-8")
    FileAppend("lote2", lote2, "UTF-8")
    RegistrarTemporario(lote1)
    RegistrarTemporario(lote2)
    FileDelete(lote1)
    ApagarTemporarios()
    if FileExist(lote1) || FileExist(lote2)
        throw Error("ApagarTemporarios deixou arquivos no disco")

    if EncerrarFilhosDiretos().Length
        throw Error("EncerrarFilhosDiretos retornou falha sem filhos registrados")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    try ApagarTemporarios()
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

FileAppend("OK: processos`n", probe_resultado, "UTF-8")
if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: processos")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_resultado
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: processos`n" detalhe "`n", probe_resultado, "UTF-8")
    ExitApp(1)
}