; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Verificacao de integridade do runtime: allowlist de arquivos externos
; conferidos por presenca e SHA-256. Caminhos relativos ao diretorio base.

VerificarIntegridade(manifesto, base := A_ScriptDir) {
    ValidarManifestoIntegridade(manifesto)
    if (Type(base) != "String" || base == "")
        throw ValueError("Diretorio base da integridade deve ser texto nao vazio", "VerificarIntegridade", base)

    falhas := []
    for caminhoRelativo, hashEsperado in manifesto {
        caminhoCompleto := base "\" caminhoRelativo
        if !FileExist(caminhoCompleto) {
            falhas.Push(Map("caminho", caminhoRelativo, "motivo", "ausente"))
            continue
        }

        resultadoHash := HashArquivoIntegridade(caminhoCompleto, SHA256Arquivo)
        if !resultadoHash["ok"] {
            falhas.Push(Map("caminho", caminhoRelativo, "motivo", resultadoHash["motivo"]))
            continue
        }
        hashObtido := resultadoHash["hash"]

        if (hashObtido != hashEsperado)
            falhas.Push(Map("caminho", caminhoRelativo, "motivo", "divergente",
                "esperado", hashEsperado, "obtido", hashObtido))
    }

    return Map("ok", falhas.Length == 0, "falhas", falhas)
}

HashArquivoIntegridade(caminho, calcularHash) {
    try return Map("ok", true, "hash", calcularHash.Call(caminho))
    catch OSError
        return Map("ok", false, "motivo", "ilegivel")
    catch ErroCng
        return Map("ok", false, "motivo", "ilegivel")
}

VerificarAssinaturaRsa2048(conteudo, assinatura, expoenteHex, moduloHex) {
    if !(conteudo is Buffer)
        throw TypeError("Conteudo assinado deve ser Buffer", "VerificarAssinaturaRsa2048", Type(conteudo))
    if !(assinatura is Buffer)
        throw TypeError("Assinatura deve ser Buffer", "VerificarAssinaturaRsa2048", Type(assinatura))

    expoente := ConverterHexParaBuffer(expoenteHex, "expoente")
    modulo := ConverterHexParaBuffer(moduloHex, "modulo")
    if (expoente.Size < 1 || expoente.Size > 4)
        throw ValueError("Expoente RSA deve ter de 1 a 4 bytes", "VerificarAssinaturaRsa2048", expoenteHex)
    if (modulo.Size != 256 || NumGet(modulo, 0, "UChar") < 128)
        throw ValueError("Modulo RSA deve ter 2048 bits", "VerificarAssinaturaRsa2048", moduloHex)
    if (assinatura.Size != 256)
        return false

    resumoHex := SHA256Buffer(conteudo)
    resumo := ConverterHexParaBuffer(resumoHex, "SHA-256")
    algoritmo := 0
    chave := 0
    blob := Buffer(24 + expoente.Size + modulo.Size, 0)
    NumPut("UInt", 0x31415352, blob, 0)
    NumPut("UInt", modulo.Size * 8, blob, 4)
    NumPut("UInt", expoente.Size, blob, 8)
    NumPut("UInt", modulo.Size, blob, 12)
    DllCall("RtlMoveMemory", "Ptr", blob.Ptr + 24, "Ptr", expoente.Ptr, "UPtr", expoente.Size)
    DllCall("RtlMoveMemory", "Ptr", blob.Ptr + 24 + expoente.Size,
        "Ptr", modulo.Ptr, "UPtr", modulo.Size)

    status := DllCall("bcrypt\BCryptOpenAlgorithmProvider", "Ptr*", &algoritmo,
        "WStr", "RSA", "Ptr", 0, "UInt", 0, "UInt")
    if (status != 0)
        throw ErroCng("BCryptOpenAlgorithmProvider(RSA)", status)

    try {
        status := DllCall("bcrypt\BCryptImportKeyPair", "Ptr", algoritmo,
            "Ptr", 0, "WStr", "RSAPUBLICBLOB", "Ptr*", &chave,
            "Ptr", blob.Ptr, "UInt", blob.Size, "UInt", 0, "UInt")
        if (status != 0)
            throw ErroCng("BCryptImportKeyPair", status)

        algoritmoHash := "SHA256"
        paddingInfo := Buffer(A_PtrSize, 0)
        NumPut("Ptr", StrPtr(algoritmoHash), paddingInfo)

        status := DllCall("bcrypt\BCryptVerifySignature", "Ptr", chave,
            "Ptr", paddingInfo.Ptr,
            "Ptr", resumo.Ptr, "UInt", resumo.Size,
            "Ptr", assinatura.Ptr, "UInt", assinatura.Size,
            "UInt", 0x00000002,
            "UInt")
        if (status = 0)
            return true
        if (status = 0xC000A000)
            return false
        throw ErroCng("BCryptVerifySignature", status)
    } finally {
        if chave
            DllCall("bcrypt\BCryptDestroyKey", "Ptr", chave, "UInt")
        DllCall("bcrypt\BCryptCloseAlgorithmProvider", "Ptr", algoritmo, "UInt", 0, "UInt")
    }
}

ConverterHexParaBuffer(valor, nome) {
    if (Type(valor) != "String" || valor = "" || Mod(StrLen(valor), 2)
        || !RegExMatch(valor, "i)^[0-9a-f]+$"))
        throw ValueError(nome " deve ser texto hexadecimal com número par de dígitos",
            "ConverterHexParaBuffer", valor)

    resultado := Buffer(StrLen(valor) // 2, 0)
    Loop resultado.Size
        NumPut("UChar", Integer("0x" SubStr(valor, A_Index * 2 - 1, 2)),
            resultado, A_Index - 1)
    return resultado
}

; ─── Contrato do manifesto ────────────────────────────────────────────────

; A forma do manifesto e contrato, nao confianca no build: um hash de 32
; caracteres passaria como "divergente" para sempre, sem mensagem que
; dissesse que o build esta errado. Manifesto vazio passa aqui; quem exige
; allowlist nao vazia em modo compilado e a partida, que sabe o modo.
ValidarManifestoIntegridade(manifesto) {
    if !(manifesto is Map)
        throw ValueError("Manifesto de integridade deve ser um Map", "VerificarIntegridade", Type(manifesto))

    for caminhoRelativo, hashEsperado in manifesto {
        if (Type(caminhoRelativo) != "String" || caminhoRelativo == "")
            throw ValueError("Chave do manifesto de integridade deve ser caminho relativo nao vazio", "VerificarIntegridade", caminhoRelativo)
        if (Type(hashEsperado) != "String" || !RegExMatch(hashEsperado, "i)^[0-9a-f]{64}$"))
            throw ValueError("Hash do manifesto de integridade deve ter 64 caracteres hexadecimais", "VerificarIntegridade", caminhoRelativo)
        if !EhCaminhoDentroDaBase(caminhoRelativo)
            throw ValueError("Caminho do manifesto de integridade precisa ficar dentro do diretorio base", "VerificarIntegridade", caminhoRelativo)
    }
}

EhCaminhoDentroDaBase(caminho) {
    if InStr(caminho, ":") || RegExMatch(caminho, "^[\\/]")
        return false

    for segmento in StrSplit(caminho, ["\", "/"])
        if (segmento = "..")
            return false

    return true
}