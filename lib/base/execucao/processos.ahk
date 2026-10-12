; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
filhos_diretos := Map()
temporarios_registrados := Map()

ExecutarFilho(executavelAbsoluto, argumentos, timeout) {
    global filhos_diretos

    if (Type(executavelAbsoluto) != "String"
        || !RegExMatch(executavelAbsoluto, "i)^(?:[A-Z]:\\|\\\\)")
        || !FileExist(executavelAbsoluto) || DirExist(executavelAbsoluto))
        throw ValueError("Executavel deve ser um arquivo existente em caminho absoluto (recebido: "
            DescreverValorRecusado(executavelAbsoluto) ")", "ExecutarFilho")
    if !(argumentos is Array)
        throw ValueError("Argumentos devem ser fornecidos em um Array (recebido: "
            DescreverValorRecusado(argumentos) ")", "ExecutarFilho")
    if !IsNumber(timeout) || (timeout <= 0) || (timeout > 0x7FFFFFFFFFFFFFFF / 1000)
        throw ValueError("Timeout deve ser positivo e finito (recebido: "
            DescreverValorRecusado(timeout) ")", "ExecutarFilho")

    linhaComando := CitarArgumentoWindows(executavelAbsoluto)
    for argumento in argumentos {
        if (Type(argumento) != "String")
            throw ValueError("Cada argumento deve ser texto (recebido: " DescreverValorRecusado(argumento) ")",
                "ExecutarFilho")
        linhaComando .= " " CitarArgumentoWindows(argumento)
    }
    if (StrLen(linhaComando) + 1 > 32767)
        throw ValueError("Linha de comando excede o limite do Windows", "ExecutarFilho", StrLen(linhaComando) + 1)

    linhaMutavel := Buffer(StrPut(linhaComando, "UTF-16"))
    StrPut(linhaComando, linhaMutavel, "UTF-16")
    inicializacao := Buffer(A_PtrSize = 8 ? 104 : 68, 0)
    NumPut("UInt", inicializacao.Size, inicializacao, 0)
    informacoes := Buffer(A_PtrSize * 2 + 8, 0)

    criado := DllCall("CreateProcessW",
        "Str", executavelAbsoluto,
        "Ptr", linhaMutavel,
        "Ptr", 0,
        "Ptr", 0,
        "Int", false,
        "UInt", 0,
        "Ptr", 0,
        "Ptr", 0,
        "Ptr", inicializacao,
        "Ptr", informacoes,
        "Int")
    if !criado {
        codigoErro := A_LastError
        throw ErroWin32("CreateProcessW", codigoErro, executavelAbsoluto)
    }

    processo := NumGet(informacoes, 0, "Ptr")
    thread := NumGet(informacoes, A_PtrSize, "Ptr")
    pid := NumGet(informacoes, A_PtrSize * 2, "UInt")
    filhos_diretos[pid] := Map("handle", processo)
    manterHandle := true

    try {
        DllCall("CloseHandle", "Ptr", thread, "Int")
        thread := 0

        if AguardarProcessoAte(processo, timeout) {
            codigoSaida := ObterCodigoSaida(processo, pid)
            filhos_diretos.Delete(pid)
            manterHandle := false
            return Map("pid", pid, "exit_code", codigoSaida, "expirou", false)
        }

        tempoConfirmacaoSegundos := ConfirmacaoEncerramentoFilhoSegundos()
        if !TerminarEConfirmarProcesso(processo, "PID " pid " permanece registrado para retry")
            throw Error("Filho excedeu timeout e nao terminou em " tempoConfirmacaoSegundos " segundos apos TerminateProcess; PID " pid " permanece registrado", "ExecutarFilho", pid)

        filhos_diretos.Delete(pid)
        manterHandle := false
        return Map("pid", pid, "exit_code", "", "expirou", true)
    } finally {
        if thread
            DllCall("CloseHandle", "Ptr", thread, "Int")
        if processo && !manterHandle
            DllCall("CloseHandle", "Ptr", processo, "Int")
    }
}

EncerrarFilhosDiretos() {
    global filhos_diretos

    falhas := []
    pids := []
    for pid in filhos_diretos
        pids.Push(pid)

    for pid in pids {
        handle := filhos_diretos[pid]["handle"]
        try {
            if AguardarProcessoAte(handle, 0) {
                filhos_diretos.Delete(pid)
                DllCall("CloseHandle", "Ptr", handle, "Int")
                continue
            }

            tempoConfirmacaoSegundos := ConfirmacaoEncerramentoFilhoSegundos()
            if !TerminarEConfirmarProcesso(handle, "PID " pid)
                throw Error("PID " pid " nao terminou em " tempoConfirmacaoSegundos " segundos", "EncerrarFilhosDiretos", pid)

            filhos_diretos.Delete(pid)
            DllCall("CloseHandle", "Ptr", handle, "Int")
        } catch Any as erro {
            falhas.Push(Map("pid", pid, "mensagem", erro.Message))
        }
    }

    return falhas
}

TerminarEConfirmarProcesso(handle, contextoErro) {
    if !DllCall("TerminateProcess", "Ptr", handle, "UInt", 1, "Int") {
        codigoErro := A_LastError
        if AguardarProcessoAte(handle, 0)
            return true
        throw ErroWin32("TerminateProcess", codigoErro, contextoErro)
    }

    return AguardarProcessoAte(handle, ConfirmacaoEncerramentoFilhoSegundos())
}

ConfirmacaoEncerramentoFilhoSegundos() {
    return Configuracao.ConfirmacaoEncerramentoFilhoMs / 1000
}

RegistrarTemporario(caminho) {
    global temporarios_registrados

    caminhoCompleto := ObterCaminhoCompleto(caminho)
    raizTemporarios := ObterCaminhoCompleto(Configuracao.PastaTemporarios)
    prefixoPermitido := RTrim(raizTemporarios, "\") "\"
    if (StrLower(SubStr(caminhoCompleto, 1, StrLen(prefixoPermitido))) != StrLower(prefixoPermitido))
        throw ValueError("Temporario deve ficar dentro de " Configuracao.PastaTemporarios, "RegistrarTemporario", caminho)
    if (SubStr(caminhoCompleto, -1) = "\") || DirExist(caminhoCompleto)
        throw ValueError("Temporario deve ser um caminho de arquivo", "RegistrarTemporario", caminho)

    chave := StrLower(caminhoCompleto)
    temporarios_registrados[chave] := caminhoCompleto
    return caminhoCompleto
}

ApagarTemporario(caminho) {
    global temporarios_registrados

    caminhoCompleto := ObterCaminhoCompleto(caminho)
    chave := StrLower(caminhoCompleto)
    if !temporarios_registrados.Has(chave)
        throw ValueError("Temporario nao esta registrado", "ApagarTemporario", caminho)
    if DirExist(caminhoCompleto)
        throw ValueError("Temporario registrado agora e um diretorio", "ApagarTemporario", caminhoCompleto)
    if FileExist(caminhoCompleto)
        FileDelete(caminhoCompleto)
    temporarios_registrados.Delete(chave)
}

ApagarTemporarios() {
    global temporarios_registrados

    caminhos := []
    for chave, caminho in temporarios_registrados
        caminhos.Push(caminho)

    falhas := []
    for caminho in caminhos {
        try ApagarTemporario(caminho)
        catch Any as erro
            falhas.Push(caminho ": " erro.Message)
    }
    if falhas.Length
        throw Error("Falha ao apagar temporarios: " JoinTextos(falhas, "; "), "ApagarTemporarios", falhas)
}

AguardarProcessoAte(handle, timeoutSegundos) {
    restanteMs := timeoutSegundos * 1000
    if (restanteMs <= 0) {
        resultado := DllCall("WaitForSingleObject", "Ptr", handle, "UInt", 0, "UInt")
        return TratarResultadoEspera(resultado)
    }

    loop {
        blocoMs := Min(restanteMs, 0xFFFFFFFE)
        inicio := DllCall("GetTickCount64", "Int64")
        resultado := DllCall("WaitForSingleObject", "Ptr", handle, "UInt", Ceil(blocoMs), "UInt")
        decorrido := Max(1, DllCall("GetTickCount64", "Int64") - inicio)
        if (resultado = 0)
            return true
        if (resultado = 0x102) {
            restanteMs -= decorrido
            if (restanteMs <= 0)
                return false
            continue
        }
        TratarResultadoEspera(resultado)
    }
}

TratarResultadoEspera(resultado) {
    if (resultado = 0)
        return true
    if (resultado = 0x102)
        return false
    if (resultado = 0xFFFFFFFF) {
        codigoErro := A_LastError
        throw ErroWin32("WaitForSingleObject", codigoErro)
    }
    throw Error("WaitForSingleObject retornou estado inesperado " resultado, "AguardarProcessoAte", resultado)
}

ObterCodigoSaida(handle, pid) {
    if !DllCall("GetExitCodeProcess", "Ptr", handle, "UInt*", &codigoSaida := 0, "Int") {
        codigoErro := A_LastError
        throw ErroWin32("GetExitCodeProcess", codigoErro, "PID " pid)
    }
    return codigoSaida
}