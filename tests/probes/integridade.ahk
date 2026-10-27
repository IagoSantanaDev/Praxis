#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ajudantes.ahk
#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\infra\integridade.ahk

probe_marcador := A_Temp "\Praxis\integridade-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\PraxisV3-integridade"
probe_vazio := probe_pasta "\vazio.bin"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
    DirCreate(probe_pasta)

    ; Vetor conhecido: SHA-256 de um arquivo de zero bytes. Medido com
    ; System.Security.Cryptography.SHA256Managed no PowerShell. Prova que o
    ; CNG produz o hash certo; comparar a funcao contra si mesma nao prova nada.
    FileAppend("", probe_vazio)
    if (SHA256Arquivo(probe_vazio) != "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        throw Error("SHA256 de arquivo vazio nao bateu com o vetor conhecido")
    if (SHA256Buffer(FileRead(probe_vazio, "RAW")) != "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        throw Error("SHA256Buffer de arquivo vazio nao bateu com o vetor conhecido")

    resultadoCng := HashArquivoIntegridade(probe_vazio, ProbeHashErroCng)
    if resultadoCng["ok"] || resultadoCng["motivo"] != "ilegivel"
        throw Error("Falha CNG deveria ser classificada como arquivo ilegivel")

    erroGenericoPropagado := false
    try HashArquivoIntegridade(probe_vazio, ProbeHashErroGenerico)
    catch Error as erroGenerico {
        erroGenericoPropagado := erroGenerico.Message = "falha generica de teste"
    }
    if !erroGenericoPropagado
        throw Error("Error generico deveria propagar sem virar arquivo ilegivel")

    caminho := probe_pasta "\componente.dll"
    FileAppend("conteudo de teste da integridade", caminho, "UTF-8")
    hashReal := SHA256Arquivo(caminho)
    if !RegExMatch(hashReal, "^[0-9a-f]{64}$")
        throw Error("SHA256Arquivo nao devolveu hex de 64 caracteres: " hashReal)
    if (SHA256Buffer(FileRead(caminho, "RAW")) != hashReal)
        throw Error("SHA256Buffer divergiu de SHA256Arquivo")

    ; Mudar o conteudo muda o hash: prova que o arquivo lido e o do disco.
    ; O manifesto usa caminho relativo; a base vem separada (1.7).
    FileAppend("conteudo alterado", caminho, "UTF-8")
    if (SHA256Arquivo(caminho) == hashReal)
        throw Error("Arquivos com conteudo diferente produziram o mesmo hash")
    hashAlterado := SHA256Arquivo(caminho)

    ; Manifesto vazio e valido: nada listado, nada a conferir.
    vazio := VerificarIntegridade(Map())
    if !vazio["ok"] || vazio["falhas"].Length != 0
        throw Error("Manifesto vazio foi tratado como falha")

    ; Passa com hash medido pela propria funcao.
    conforme := VerificarIntegridade(Map("componente.dll", hashAlterado), probe_pasta)
    if !conforme["ok"] || conforme["falhas"].Length != 0
        throw Error("Arquivo com hash correto foi reprovado")

    ; Ausente e divergente no mesmo resultado, na ordem de percurso do manifesto.
    misto := VerificarIntegridade(Map(
        "componente.dll", hashReal,
        "nao_existe.dll", hashAlterado
    ), probe_pasta)
    if misto["ok"] || misto["falhas"].Length != 2
        throw Error("Resultado deveria ter duas falhas")
    if (misto["falhas"][1]["motivo"] != "divergente" || misto["falhas"][1]["caminho"] != "componente.dll")
        throw Error("Primeira falha nao foi a divergente do manifesto")
    if (misto["falhas"][2]["motivo"] != "ausente" || misto["falhas"][2]["caminho"] != "nao_existe.dll")
        throw Error("Segunda falha nao foi o arquivo ausente")
    if !misto["falhas"][1].Has("esperado") || !misto["falhas"][1].Has("obtido")
        throw Error("Falha divergente nao carrega hash esperado e obtido")

    ; Manifesto invalido: contrato recusado antes de tocar o disco.
    EsperarManifestoInvalido([], "deve ser um Map")
    EsperarManifestoInvalido("nao e manifesto", "manifesto de texto")
    EsperarManifestoInvalido(Map("", hashReal), "chave vazia")
    EsperarManifestoInvalido(Map("componente.dll", "abc123"), "hash curto demais")
    EsperarManifestoInvalido(Map("componente.dll", "z" 64), "hash nao hexadecimal")
    EsperarManifestoInvalido(Map("..\fora.dll", hashReal), "caminho que sai da base")
    EsperarManifestoInvalido(Map("../fora.dll", hashReal), "caminho que sai da base com barra")
    EsperarManifestoInvalido(Map("C:\absoluto.dll", hashReal), "caminho absoluto")
    EsperarManifestoInvalido(Map("componente.dll", 123), "hash nao e texto")

    ; A base passada invalida tambem e erro de contrato.
    EsperarValueError(() => VerificarIntegridade(Map(), ""), "base vazia")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

if (A_Args.Length && A_Args[1] = "--quiet") {
    FileAppend("OK: integridade`n", probe_marcador, "UTF-8")
    ExitApp()
}

FileAppend("OK: integridade`n", probe_marcador, "UTF-8")
MsgBox("OK: integridade")
ExitApp()

EsperarManifestoInvalido(manifesto, caso) {
    rejeitado := false
    try VerificarIntegridade(manifesto, A_Temp)
    catch ValueError
        rejeitado := true
    if !rejeitado
        throw Error("Integridade aceitou manifesto invalido: " caso)
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: integridade`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

ProbeHashErroCng(caminho) {
    throw ErroCng("BCryptHashData", 0xC000000D)
}

ProbeHashErroGenerico(caminho) {
    throw Error("falha generica de teste")
}