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

    ; Vetor RSA-2048/SHA-256 criado independentemente com .NET. A chave privada
    ; foi descartada; este teste depende apenas da chave publica e assinatura.
    vetor_assinatura := "Praxis RSA signature probe v1"
    vetor_expoente := "010001"
    vetor_modulo := "C5B1D7D9170FF33823501F88201CE1071752C318DA48BDC090486B01C7BD09E213395D0A734E82218C9FCECB080D4A8C209BC3B12D0BBA4AC495FA342FAFD4F8A35E9A7C2AFE1CF45870E97E080E707CF0BC6E4E4A09E39E0496278EBD2280113F1A2AB10D8FE2F7A6507BD821D846A82EA3F9652E19F059C6E0541002A3A7435EB7C40B2EA568F2AFA50F7BFC5DA5DF77E98909E01A6A51FFD1C3A8FF1D06A844013BE805769A7365246B8A088BEC0F15BD03F67BAE5FE2B4937F3B453478EAB17ECB48EC56DF2110FE6FA9A44CAEF3D3E10F35826CE98933727238A891FDE8CB112DB1CA2EA6DBCCE6765AAAEF0CA814C0AF75CACC09DD917F142C4B47F07D"
    vetor_assinatura_hex := "BA0BE34EF0E93A127A77CE49C9F68C4573FEA4AD78474C9590812F37279379D73573E6E1FBC758C32C108B685EC24B2A0F1FDBB1D06DC819097D707B6F2C60AB798EDDC1847BCB70F952E5318965B9296124BC6B09330001189FB4977F1AC7472B975165288E54838C66BACDD6EB4FE5CEFB3FC2CA90892844ACD6263359F59D3E9D54F5441C9B18303F0ABEB2E5875A81786EC785D7FA3F5027B84D37FCA4520650637EF88E0280062051AD80869578378C6F1F8D591E96415445ABB68B8A1E780692DDD3AE647F00303623A394A482D54FEA7F65B83D605604F554CC782BBF13C70254AB1EC22CC8683EA537148F54E16B8779FC00951435BC82624AD869A0"
    vetor_conteudo := Buffer(StrLen(vetor_assinatura), 0)
    Loop StrLen(vetor_assinatura)
        NumPut("UChar", Ord(SubStr(vetor_assinatura, A_Index, 1)),
            vetor_conteudo, A_Index - 1)

    assinaturaValida := VerificarAssinaturaRsa2048(
        vetor_conteudo,
        ConverterHexParaBuffer(vetor_assinatura_hex, "assinatura de teste"),
        vetor_expoente,
        vetor_modulo
    )
    if !assinaturaValida
        throw Error("Assinatura RSA valida foi reprovada")

    primeiroByte := NumGet(vetor_conteudo, 0, "UChar")
    NumPut("UChar", primeiroByte ^ 1, vetor_conteudo, 0)
    if VerificarAssinaturaRsa2048(
        vetor_conteudo,
        ConverterHexParaBuffer(vetor_assinatura_hex, "assinatura de teste"),
        vetor_expoente,
        vetor_modulo
    )
        throw Error("Conteudo alterado foi aceito pela assinatura RSA")

    NumPut("UChar", primeiroByte, vetor_conteudo, 0)
    assinaturaCorrompida := ConverterHexParaBuffer(vetor_assinatura_hex, "assinatura de teste")
    NumPut("UChar", NumGet(assinaturaCorrompida, 0, "UChar") ^ 1,
        assinaturaCorrompida, 0)
    if VerificarAssinaturaRsa2048(
        vetor_conteudo,
        assinaturaCorrompida,
        vetor_expoente,
        vetor_modulo
    )
        throw Error("Assinatura RSA alterada foi aceita")

    if VerificarAssinaturaRsa2048(
        vetor_conteudo,
        Buffer(1),
        vetor_expoente,
        vetor_modulo
    )
        throw Error("Assinatura RSA de tamanho invalido foi aceita")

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