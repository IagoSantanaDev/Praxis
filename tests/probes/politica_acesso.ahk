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

    raizRepositorio := A_ScriptDir "\..\.."
    if VerificarAcessoUsuarioPartida("carlosp.ferreira", raizRepositorio)
        throw Error("Usuário configurado como bloqueado foi autorizado")
    if !VerificarAcessoUsuarioPartida("PraxisProbePermitido", raizRepositorio)
        throw Error("Política assinada do repositório não autorizou usuário não listado")

    caminhoPolitica := probe_pasta "\praxis.runtime.json"
    caminhoAssinatura := probe_pasta "\praxis.runtime.sig"
    politicaValida := "{`"usuarios_bloqueados`":[`"ProbeBloqueado`"]}"
    assinaturaValida := "5D52B0B784B0546BB3264E60925D0B759349C8265320E441B910EA894E9EAB1F82C4382CC47EF51208CCCAFD757B73BCDF8673C1EC9D49C9D738601558DDF4E8F21A083C383CD294EA5D777861732E951D549134FBFBD6E7C1E51527C1952A0ACD874445FC4AEB83756F766CCAA73FA7F9BC473375C5DC034A77999299AA5AF62CF6956E8A021AF085C5C5A79386FF3FFBA98846CD32F283A422A550EFD8A29C360DF63BFC752044A40C198EBDB82D34EDBC2283FCF15F5589E62FC349E00D9214B0C01DE0A961772BE155C2B85DBC1C7B8606DAB1B7DCEFD232856DD2E547723D1E090BB2013198CC98A04024280DDC2EFE743D29EC62FB408A641C1C816ADB"

    ProbeEscreverBuffer(caminhoPolitica, ProbeBufferAscii(politicaValida))
    assinatura := ConverterHexParaBuffer(assinaturaValida, "assinatura de teste")
    ProbeEscreverBuffer(caminhoAssinatura, assinatura)

    if VerificarAcessoUsuarioPartida("probebloqueado", probe_pasta)
        throw Error("Usuário bloqueado com diferença de caixa foi autorizado")
    if !VerificarAcessoUsuarioPartida("OutraConta", probe_pasta)
        throw Error("Usuário permitido foi recusado")

    assinaturaCorrompida := ConverterHexParaBuffer(assinaturaValida, "assinatura de teste")
    NumPut("UChar", NumGet(assinaturaCorrompida, 0, "UChar") ^ 1,
        assinaturaCorrompida, 0)
    ProbeEscreverBuffer(caminhoAssinatura, assinaturaCorrompida)
    if VerificarAcessoUsuarioPartida("OutraConta", probe_pasta)
        throw Error("Política com assinatura alterada foi aceita")

    politicaInvalida := "{`"usuarios_bloqueados`":`"ProbeBloqueado`"}"
    assinaturaPoliticaInvalida := "9DE932658B311E76E3219B893F78C39CB5EB2C8AD5CB5DFF6F11B5F40851E81460FCEE8B36FB86EBA5E8F9875F5B0238682372B22C7F5A3047EAC6D4A80D54D89EC47B7C1CE67724E876B3E4779FB090B81E42294C52875862BD55623D47BCEDB3FCCAEB27C697713432261A2BA1B366198C8C350E0E4ADC82E00928A283DB4B557EDBA0DCCAB59195F278F06FA154C10753D8C83CC811099DBDFB47D616F83EEAA0A9862204196DC84AE7D79FE35AE031C4DDFB8526DE3534587CADFBD10DAF9964F785827385279BB374C9A4B5BD9D7462671926E4D3A2D28C03B4112F56A00F5E9957A943754A549B2DD3AE71626C183745122FFA5D28504B3142FA37D4CB"
    ProbeEscreverBuffer(caminhoPolitica, ProbeBufferAscii(politicaInvalida))
    ProbeEscreverBuffer(caminhoAssinatura,
        ConverterHexParaBuffer(assinaturaPoliticaInvalida, "assinatura de teste"))
    if VerificarAcessoUsuarioPartida("OutraConta", probe_pasta)
        throw Error("Política com estrutura inválida foi aceita")

    if VerificarAcessoUsuarioPartida("OutraConta", probe_pasta "\ausente")
        throw Error("Política ausente deveria negar acesso")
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

ProbeBufferAscii(texto) {
    dados := Buffer(StrLen(texto), 0)
    Loop StrLen(texto)
        NumPut("UChar", Ord(SubStr(texto, A_Index, 1)), dados, A_Index - 1)
    return dados
}
