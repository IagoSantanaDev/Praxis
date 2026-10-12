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