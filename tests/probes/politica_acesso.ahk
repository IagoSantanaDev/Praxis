#Requires AutoHotkey v2.0
#SingleInstance Off

#Include ajudantes.ahk
#Include ..\..\lib\incluir.ahk

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := erro is Error ? erro.Message "`n" erro.What " @ " erro.File ":" erro.Line : Type(erro)
    FileAppend("FAIL: política de acesso`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}

probe_marcador := A_Temp "\Praxis\politica_acesso-" A_ScriptHwnd ".txt"
probe_pasta := A_Temp "\PraxisV3-politica-acesso-" A_ScriptHwnd
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
    DirCreate(probe_pasta)

    caminhoManifesto := probe_pasta "\Praxis-build-manifest.json"
    caminhoAssinatura := probe_pasta "\Praxis-build-manifest.sig"
    if !IsSet(praxis_versao)
        throw Error("Versão gerada ausente; rode o build antes do probe")
    pacote := ObterCaminhoCompleto(A_ScriptDir "\..\..\dist\Praxis-" praxis_versao "\distribution")
    if !DirExist(pacote)
        throw Error("Distribuição do build ausente: " pacote)
    FileCopy(pacote "\Praxis-build-manifest.json", caminhoManifesto, true)
    FileCopy(pacote "\Praxis-build-manifest.sig", caminhoAssinatura, true)

    manifestoLido := FileRead(caminhoManifesto, "RAW")
    textoManifestoLido := StrGet(manifestoLido, manifestoLido.Size, Configuracao.CodificacaoUtf8)
    manifestoParseado := JSON.parse(textoManifestoLido)
    if !(manifestoParseado is Map) || !(manifestoParseado["accessPolicy"] is Map)
        throw Error("Manifesto assinado do build tem estrutura inválida")
    usuariosBloqueados := manifestoParseado["accessPolicy"]["blockedWindowsUsers"]
    if !(usuariosBloqueados is Array) || !usuariosBloqueados.Length
        throw Error("Manifesto do build não contém usuário bloqueado para o probe")

    if !VerificarAcessoUsuarioPartida("PraxisProbePermitido", probe_pasta)
        throw Error("Usuário permitido foi recusado")
    if VerificarAcessoUsuarioPartida(StrUpper(usuariosBloqueados[1]), probe_pasta)
        throw Error("Usuário bloqueado com diferença de caixa foi autorizado")

    ; O prazo é estendido no JSON sem refazer a assinatura. O texto continua JSON
    ; válido: um erro de parse também negaria o acesso e esconderia a ausência da
    ; verificação, então só a assinatura pode recusar este caso.
    validadeOriginal := manifestoParseado["accessPolicy"]["validUntil"]
    textoAdulterado := StrReplace(textoManifestoLido, validadeOriginal, "2099-12-31")
    if (textoAdulterado = textoManifestoLido)
        throw Error("Manifesto adulterado igual ao original; o caso não provaria nada")
    JSON.parse(textoAdulterado)
    ProbeEscreverTexto(caminhoManifesto, textoAdulterado)
    if VerificarAcessoUsuarioPartida("PraxisProbePermitido", probe_pasta)
        throw Error("Manifesto adulterado com a assinatura original foi aceito")
    FileCopy(pacote "\Praxis-build-manifest.json", caminhoManifesto, true)

    assinatura := FileRead(caminhoAssinatura, "RAW")
    assinaturaCorrompida := Buffer(assinatura.Size, 0)
    DllCall("RtlMoveMemory", "Ptr", assinaturaCorrompida.Ptr, "Ptr", assinatura.Ptr, "UPtr", assinatura.Size)
    NumPut("UChar", NumGet(assinaturaCorrompida, 0, "UChar") ^ 1,
        assinaturaCorrompida, 0)
    ProbeEscreverBuffer(caminhoAssinatura, assinaturaCorrompida)
    if VerificarAcessoUsuarioPartida("PraxisProbePermitido", probe_pasta)
        throw Error("Manifesto com assinatura alterada foi aceito")

    FileCopy(pacote "\Praxis-build-manifest.sig", caminhoAssinatura, true)
    FileDelete(caminhoAssinatura)
    if VerificarAcessoUsuarioPartida("PraxisProbePermitido", probe_pasta)
        throw Error("Manifesto sem assinatura autorizou usuário")

    politicaValida := Map("accessPolicy", Map(
        "blockedWindowsUsers", [],
        "validUntil", "2099-12-31"
    ))
    if !AutorizarPoliticaAcessoPartida(politicaValida, "PraxisProbePermitido", "2099-12-30")
        throw Error("Política futura recusou usuário permitido")
    if AutorizarPoliticaAcessoPartida(politicaValida, "PraxisProbePermitido", "2099-12-31")
        throw Error("Validade deveria negar a partir de 00:00 da data")

    politicaInvalida := Map("accessPolicy", Map(
        "blockedWindowsUsers", "PraxisProbeBloqueado",
        "validUntil", "2099-12-31"
    ))
    estruturaRecusada := false
    try AutorizarPoliticaAcessoPartida(politicaInvalida, "PraxisProbePermitido", "2099-01-01")
    catch ValueError
        estruturaRecusada := true
    if !estruturaRecusada
        throw Error("Política com lista malformada foi aceita")

    if VerificarAcessoUsuarioPartida("OutraConta", probe_pasta "\ausente")
        throw Error("Manifesto de build ausente deveria negar acesso")
    if !AcessoPraxisPermitido()
        throw Error("Execução em source deveria ignorar a política de acesso")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
} finally {
    if DirExist(probe_pasta)
        DirDelete(probe_pasta, true)
}

FileAppend("OK: política de acesso`n", probe_marcador, "UTF-8")
if !(A_Args.Length && A_Args[1] = "--quiet")
    MsgBox("OK: política de acesso")
ExitApp()

ProbeEscreverBuffer(caminho, dados) {
    arquivo := FileOpen(caminho, "w")
    try arquivo.RawWrite(dados)
    finally arquivo.Close()
}

ProbeEscreverTexto(caminho, texto) {
    arquivo := FileOpen(caminho, "w", "UTF-8-RAW")
    try arquivo.Write(texto)
    finally arquivo.Close()
}
