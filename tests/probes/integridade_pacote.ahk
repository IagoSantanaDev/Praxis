#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\infra\integridade.ahk

; O probe le o MESMO artefato que o runtime embute, nao o JSON do pacote: a
; allowlist gerada e a unica que VerificarIntegridade recebe em producao.
; Ler o JSON exigiria reimplementar o parser e passaria por duas allowlists
; divergentes sem nenhum sinal.
#Include *i ..\..\build\generated\Praxis_Version.ahk
#Include *i ..\..\build\generated\Praxis_IntegrityManifest.ahk
#Include *i ..\..\build\generated\Praxis_RuntimeImages.ahk

probe_marcador := A_Temp "\Praxis\integridade_pacote-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\Praxis\integridade-pacote-probe-" DllCall("GetCurrentProcessId") "-" A_TickCount
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

; O arquivo alvo das alteracoes: texto pequeno, na raiz do pacote, e
; comprovadamente da allowlist. Serve tanto para "ausente" quanto para
; "divergente" sem tocar em binario.
alvo := "NOTICE.md"

try {
    ; ─── Skip ───────────────────────────────────────────────────────────
    ; Tres pre-condicoes, e o motivo fica escrito em disco com exit 2: um
    ; exit 0 seria lido como passou, e nao houve build para passar.
    if !IsSet(praxis_versao) {
        RegistrarSkip("build\generated\Praxis_Version.ahk ausente: o build nunca rodou nesta arvore")
        ExitApp(2)
    }
    if !IsSet(manifesto_integridade_runtime) {
        RegistrarSkip("build\generated\Praxis_IntegrityManifest.ahk ausente: o build nunca rodou nesta arvore")
        ExitApp(2)
    }
    if !IsSet(imagens_runtime) {
        RegistrarSkip("build\generated\Praxis_RuntimeImages.ahk ausente: o build anterior a lista gerada")
        ExitApp(2)
    }

    raiz := ObterCaminhoCompleto(A_ScriptDir "\..\..")
    pacote := raiz "\dist\Praxis-" praxis_versao "\distribution"
    if !DirExist(pacote) {
        RegistrarSkip("pacote ausente: " pacote)
        ExitApp(2)
    }

    ; ─── Forma da allowlist ──────────────────────────────────────────────
    ; O defeito que o build corrige (executavel dentro da lista e allowlist de
    ; uma entrada so) so aparece aqui: VerificarIntegridade aceitaria uma
    ; allowlist truncada sem reclamar.
    if manifesto_integridade_runtime.Count = 0
        throw Error("Allowlist de integridade vazia")

    for caminho, hash in manifesto_integridade_runtime {
        if !EhCaminhoDentroDaBase(caminho)
            throw Error("Allowlist contem caminho fora da base: " caminho)
        if !RegExMatch(hash, "i)^[0-9a-f]{64}$")
            throw Error("Allowlist contem hash invalido para " caminho ": " hash)
    }

    for chave in ["COPYRIGHT", "LICENSE", "NOTICE.md"]
        if !TemChave(manifesto_integridade_runtime, chave)
            throw Error("Allowlist nao cobre o sidecar " chave)

    for prefixo in ["docs\", "WebView2Loader\"]
        if !TemChaveComPrefixo(manifesto_integridade_runtime, prefixo)
            throw Error("Allowlist nao cobre o grupo " prefixo)

    ; A lista vem do build, da mesma varredura que gera o manifesto. Antes era
    ; escrita a mao aqui, e uma sessao de renomeacao de imagens provou que ela
    ; e o unico lugar do projeto que precisa lembrar o nome de cada imagem:
    ; quebrou tres vezes, uma delas com entrada duplicada. Sem lista o probe
    ; nao tem o que conferir — e por isso o `IsSet` acima vira skip, e nao um
    ; lista vazia que passaria por "nenhuma imagem a checar".
    if imagens_runtime.Length = 0
        throw Error("Lista de imagens de runtime veio vazia do build")
    for imagem in imagens_runtime {
        if !TemChave(manifesto_integridade_runtime, imagem)
            throw Error("Allowlist nao cobre a imagem runtime " imagem)
    }

    for excluido in ["Praxis.exe", "Praxis-build-manifest.json", "Praxis-build-manifest.sig"] {
        if TemChave(manifesto_integridade_runtime, excluido)
            throw Error("Allowlist nao deveria conter " excluido)
    }

    ; ─── Ordem de build ──────────────────────────────────────────────────
    ; A allowlist entra no executavel por #Include, entao o Ahk2Exe embute o
    ; que existe em disco no momento da compilacao. Defasagem aqui significa
    ; executavel com a allowlist da build anterior: o pacote reprova a propria
    ; integridade sem erro de compilacao e sem differentiate no exit code, so
    ; aparecendo no log. Medido em 2026-10-09.
    ;
    ; Compara mtime, nao conteudo: o que este probe precisa garantir e que a
    ; ordem do build esta certa. Que o hash foi de fato embutido e questao de
    ; ver bytes, e fica na validacao da build, nao aqui.
    caminhoAllowlist := raiz "\build\generated\Praxis_IntegrityManifest.ahk"
    caminhoExe := pacote "\Praxis.exe"

    if !FileExist(caminhoExe)
        throw Error("Executavel ausente no pacote: " caminhoExe)
    if !FileExist(caminhoAllowlist)
        throw Error("Allowlist gerada ausente: " caminhoAllowlist)

    if (FileGetTime(caminhoExe) < FileGetTime(caminhoAllowlist))
        throw Error("Executavel mais velho que a allowlist: embute a versao anterior da lista.")

    ; ─── Pacote integro ──────────────────────────────────────────────────
    copia := probe_pasta "\distribution"
        ; O probe mexe numa copia, nunca no dist/, que e saida do build. DirCopy e
        ; recursivo e preserva a arvore docs\ e WebView2Loader\ (medido 2026-10-08).
        DirCopy(pacote, copia, 1)

    resultado := VerificarIntegridade(manifesto_integridade_runtime, copia)
    if !resultado["ok"] {
        detalhes := ""
            for falha in resultado["falhas"]
                        detalhes .= "`n  " falha["caminho"] " -> " falha["motivo"]
        throw Error("Pacote integro reprovado no probe" detalhes)
    }

    ; As capturas do fluxo também são dependências protegidas individualmente.
    for imagem in imagens_runtime {
        if !FileExist(pacote "\" imagem)
            throw Error("Imagem runtime ausente no pacote: " imagem)
        FileDelete(copia "\" imagem)
        resultado := VerificarIntegridade(manifesto_integridade_runtime, copia)
        AssertUnicaFalha(resultado, imagem, "ausente")
        FileCopy(pacote "\" imagem, copia "\" imagem)
        FileAppend("alterado pelo probe de integridade`n", copia "\" imagem, "UTF-8")
        resultado := VerificarIntegridade(manifesto_integridade_runtime, copia)
        AssertUnicaFalha(resultado, imagem, "divergente")
        FileCopy(pacote "\" imagem, copia "\" imagem, true)
    }

    ; ─── Ausente ─────────────────────────────────────────────────────────
    FileDelete(copia "\" alvo)
    resultado := VerificarIntegridade(manifesto_integridade_runtime, copia)
    AssertUnicaFalha(resultado, alvo, "ausente")

    FileCopy(pacote "\" alvo, copia "\" alvo)

    ; ─── Divergente ──────────────────────────────────────────────────────
    ; Um byte a mais no fim. Nao reescreve o arquivo: um FileWrite inteiro
    ; passaria a testar a escrita, nao a deteccao de divergencia.
    FileAppend("alterado pelo probe de integridade`n", copia "\" alvo, "UTF-8")
    resultado := VerificarIntegridade(manifesto_integridade_runtime, copia)
    AssertUnicaFalha(resultado, alvo, "divergente")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

FileAppend("OK: integridade_pacote`n", probe_marcador, "UTF-8")
if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: integridade_pacote")
ExitApp()

; ─── Auxiliares ───────────────────────────────────────────────────────────

RegistrarSkip(motivo) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    FileAppend("SKIP: integridade_pacote`n" motivo "`n", probe_marcador, "UTF-8")
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: integridade_pacote`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

TemChave(mapa, chave) {
    for caminho, valor in mapa
        if (caminho = chave)
            return true
    return false
}

TemChaveComPrefixo(mapa, prefixo) {
    for caminho, valor in mapa
        if InStr(caminho, prefixo) = 1
            return true
    return false
}

; Exige que a falha seja exatamente a do arquivo mexido: se a copia tivesse
; qualquer outro problema, a contagem fecharia e o motivo esperado passaria
; por cima dele.
AssertUnicaFalha(resultado, caminho, motivo) {
    if resultado["ok"]
        throw Error("Esperava falha " motivo " em " caminho ", mas o pacote passou")

        falhas := resultado["falhas"]
        if falhas.Length != 1
            throw Error("Esperava 1 falha em " caminho ", veio " falhas.Length)

        falha := falhas[1]
            if (falha["caminho"] != caminho)
                throw Error("Falha esperada em " caminho ", veio " falha["caminho"])
            if (falha["motivo"] != motivo)
                throw Error("Esperava motivo " motivo " em " caminho ", veio " falha["motivo"])
        }