; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Utilitarios compartilhados por base/, telas/ e infra/: texto, caminho,
; hash de arquivo e decodificacao. Nenhum destes depende de estado de execucao.

; ─── Texto e erro Win32 ───────────────────────────────────────────────────

JoinTextos(textos, separador) {
    resultado := ""
    for indice, texto in textos
        resultado .= (indice = 1 ? "" : separador) texto
    return resultado
}

; Texto de um valor recusado por guarda, para entrar na Message do erro. O
; construtor Error(msg, what, extra) coerce Extra para String e objeto vira
; texto vazio, medido em 2.0.30: por isso o valor vai na mensagem e nao no
; Extra. Array e Map viram texto recursivo com limites; qualquer outro objeto
; mostra so o tipo, como DescreverErro faz para valor nao-Error. Elementos de
; Array nao recebem colchete individual: ['--testes', 42] e nao
; [['--testes'], [42]], porque o caso comum e Array de texto e o colchete
; interno vira ruido.
DescreverValorRecusado(valor) {
    static sufixoTruncado := "[truncado]"

    limiteProfundidade := Configuracao.LimiteProfundidadeValorRecusado
    limiteTexto := Configuracao.LimiteUnidadesUtf16ValorRecusado
    contexto := Map(
        "texto", "",
        "truncado", false,
        "ativos", Map()
    )
    DescreverValorRecusadoInterno(valor, contexto, 1, limiteProfundidade, limiteTexto)

    if contexto["truncado"] {
        prefixo := SubStr(contexto["texto"], 1, limiteTexto - StrLen(sufixoTruncado))
        ; Evita terminar no surrogate alto se o limite cortar um par UTF-16.
        ultimaUnidade := StrLen(prefixo) ? Ord(SubStr(prefixo, -1)) : 0
        if (ultimaUnidade >= 0xD800 && ultimaUnidade <= 0xDBFF)
            prefixo := SubStr(prefixo, 1, StrLen(prefixo) - 1)
        return prefixo sufixoTruncado
    }
    return contexto["texto"]
}

ErroListaRemessas(tipo, valor, minimo, perfil) {
    switch perfil {
        case "protocolacao":
            what := "ValidarListaRemessasProtocolacao"
        case "unir":
            what := "ValidarListaRemessasUnir"
        case "fechar_e_xml":
            what := "ListaDeRemessasFecharEGerarXml"
        default:
            throw Error("Perfil de erro desconhecido: " perfil, "ErroListaRemessas", perfil)
    }

    if (perfil = "fechar_e_xml") {
        switch tipo {
            case "vazia":
                mensagem := "Informe ao menos uma remessa"
            case "invalida":
                mensagem := "Remessa deve conter somente digitos e no minimo " minimo " caracteres"
            case "duplicada":
                mensagem := "A lista contem remessa duplicada"
            default:
                throw Error("Tipo de recusa desconhecido: " tipo, what, tipo)
        }
    } else {
        recebido := DescreverValorRecusado(valor)
        switch tipo {
            case "vazia":
                mensagem := "Informe ao menos uma remessa (recebido: " recebido ")"
            case "invalida":
                mensagem := "Remessa deve conter somente dígitos e no mínimo " minimo " dígitos (recebido: " recebido ")"
            case "duplicada":
                mensagem := "A lista contém remessa repetida (recebido: " recebido ")"
            default:
                throw Error("Tipo de recusa desconhecido: " tipo, what, tipo)
        }
    }
    return ValueError(mensagem, what, valor)
}

DescreverValorRecusadoInterno(valor, contexto, profundidade, limiteProfundidade, limiteTexto) {
    if (valor is Array) || (valor is Map) {
        identidade := ObjPtr(valor)
        ativos := contexto["ativos"]
        if ativos.Has(identidade)
            return AnexarTextoRecusado(contexto, "[ciclo]", limiteTexto)
        if (profundidade > limiteProfundidade)
            return AnexarTextoRecusado(contexto, "<profundidade>", limiteTexto)

        ativos[identidade] := true
        try {
            if (valor is Array) {
                if !AnexarTextoRecusado(contexto, "[", limiteTexto)
                    return false
                separador := ""
                for item in valor {
                    if !AnexarTextoRecusado(contexto, separador, limiteTexto)
                        return false
                    if !DescreverValorRecusadoInterno(
                        item,
                        contexto,
                        profundidade + 1,
                        limiteProfundidade,
                        limiteTexto
                    )
                        return false
                    separador := ", "
                }
                return AnexarTextoRecusado(contexto, "]", limiteTexto)
            }

            if !AnexarTextoRecusado(contexto, "{", limiteTexto)
                return false
            separador := ""
            for chave, conteudo in valor {
                if !AnexarTextoRecusado(contexto, separador, limiteTexto)
                    return false
                chaveTexto := IsObject(chave) ? Type(chave) : chave ""
                if !AnexarTextoRecusado(contexto, chaveTexto, limiteTexto)
                    return false
                if !AnexarTextoRecusado(contexto, "=", limiteTexto)
                    return false
                if !DescreverValorRecusadoInterno(
                    conteudo,
                    contexto,
                    profundidade + 1,
                    limiteProfundidade,
                    limiteTexto
                )
                    return false
                separador := ", "
            }
            return AnexarTextoRecusado(contexto, "}", limiteTexto)
        } finally {
            ativos.Delete(identidade)
        }
    }

    return AnexarTextoRecusado(contexto, IsObject(valor) ? Type(valor) : valor "", limiteTexto)
}

AnexarTextoRecusado(contexto, trecho, limiteTexto) {
    texto := contexto["texto"]
    if (Type(trecho) != "String")
        trecho := trecho ""
    disponivel := limiteTexto - StrLen(texto)

    if (StrLen(trecho) > disponivel) {
        contexto["texto"] := texto SubStr(trecho, 1, disponivel)
        contexto["truncado"] := true
        return false
    }

    contexto["texto"] .= trecho
    return true
}

; Formata A_LastError. Nao serve para API que devolve NTSTATUS no valor de
; retorno (o CNG e o caso registrado em ErroCng): as duas origens de erro nao
; tem o mesmo formato e o status do CNG nao passa por A_LastError.
ErroWin32(funcao, codigoErro, contexto := "") {
    mensagem := funcao " falhou (erro Win32 " codigoErro ")"
    if (contexto != "")
        mensagem .= ": " contexto
    return Error(mensagem, funcao, codigoErro)
}

; ─── Caminho ──────────────────────────────────────────────────────────────

ObterCaminhoCompleto(caminho) {
    if (Type(caminho) != "String")
        throw ValueError("Caminho deve ser texto", "ObterCaminhoCompleto", caminho)

    tamanho := DllCall("GetFullPathNameW", "Str", caminho, "UInt", 0, "Ptr", 0, "Ptr", 0, "UInt")
    if !tamanho {
        codigoErro := A_LastError
        throw ErroWin32("GetFullPathNameW", codigoErro, caminho)
    }

    bufferCaminho := Buffer((tamanho + 1) * 2, 0)
    escritos := DllCall("GetFullPathNameW", "Str", caminho, "UInt", bufferCaminho.Size // 2, "Ptr", bufferCaminho, "Ptr", 0, "UInt")
    if !escritos || (escritos >= bufferCaminho.Size // 2) {
        codigoErro := A_LastError
        throw ErroWin32("GetFullPathNameW", codigoErro, caminho)
    }
    return StrGet(bufferCaminho, "UTF-16")
}

; ─── Prova de gravacao em disco ───────────────────────────────────────────

; Mesmo instante de escrita com precisao de 100 ns, que e o que o Windows
; guarda. FileGetTime so devolve segundo: medido em AutoHotkey 2.0.30, duas
; escritas dentro do mesmo segundo ficam identicas em "M" e diferentes no
; FILETIME (cerca de 1 ms), e e isso que evita o falso negativo de um arquivo
; gravado no mesmo segundo da medicao.
;
; Sai como texto de 19 digitos porque a comparacao e de texto: um inteiro
; desse tamanho nao cabe na precisao de double, e os dois valores diferem por
; unidades de 100 ns. O valor bruto nao tem calendario, entao quem precisa de
; data legivel usa o "M" do FileGetTime.
DataGravacaoPrecisa(caminho) {
    if !FileExist(caminho)
        return ""
    ; CreateFileW: GENERIC_READ, compartilhamento total, sem descritor de
    ; seguranca, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, sem template.
    handle := DllCall("CreateFileW", "Str", caminho, "UInt", 0x80000000, "UInt", 7
        , "Ptr", 0, "UInt", 3, "UInt", 0x80, "Ptr", 0, "Ptr")
    if (handle = -1 || handle = 0xFFFFFFFFFFFFFFFF)
        return ""
    criacao := 0, acesso := 0, escrita := 0
    DllCall("GetFileTime", "Ptr", handle, "UInt64*", &criacao, "UInt64*", &acesso
        , "UInt64*", &escrita, "Int")
    DllCall("CloseHandle", "Ptr", handle)
    return Format("{:019}", escrita)
}

GravacaoAtualizada(caminho, dataAnterior) {
    atual := DataGravacaoPrecisa(caminho)
    if atual == ""
        return false
    if dataAnterior == ""
        return true
    ; ">=" entre dois textos compara numero no AutoHotkey; a hora de gravacao e
    ; texto de largura fixa e a comparacao de texto e a explicita.
    return StrCompare(atual, dataAnterior, true) > 0
}

; ─── Argumento de linha de comando ────────────────────────────────────────

; Aspas e barras conforme o parsing de CreateProcessW. O quoting fica num
; lugar so porque quoting escrito em dois pontos divergem e o sintoma
; (caminho partido no espaco) so aparece em runtime.
CitarArgumentoWindows(argumento) {
    saida := Chr(34)
    barras := 0
    loop StrLen(argumento) {
        caractere := SubStr(argumento, A_Index, 1)
        if (caractere = "\") {
            barras += 1
            continue
        }
        if (caractere = Chr(34)) {
            loop (barras * 2 + 1)
                saida .= "\"
            saida .= Chr(34)
        } else {
            loop barras
                saida .= "\"
            saida .= caractere
        }
        barras := 0
    }
    loop (barras * 2)
        saida .= "\"
    return saida Chr(34)
}

; ─── Hash ─────────────────────────────────────────────────────────────────

; Le o arquivo inteiro em um buffer so e entrega ao BCryptHashData. Medido
; em 2026-10-06: FileRead com "RAW" devolve Buffer, e ele vai inteiro; quando
; as imagens de ImageSearch entrarem na allowlist, isto cresce sem limite e
; a decisao precisa ser reavaliada.
SHA256Arquivo(caminho) {
    if (Type(caminho) != "String" || caminho == "")
        throw ValueError("Caminho do arquivo deve ser texto nao vazio", "SHA256Arquivo", caminho)

    dados := FileRead(caminho, "RAW")

    algoritmo := 0
    hash := 0
    digest := Buffer(32, 0)

    status := DllCall("bcrypt\BCryptOpenAlgorithmProvider", "Ptr*", &algoritmo,
        "WStr", "SHA256", "Ptr", 0, "UInt", 0, "Int")
    if (status != 0)
        throw ErroCng("BCryptOpenAlgorithmProvider", status)

    try {
        ; pbHashObject e cbHashObject a zero mandam o Windows alocar o objeto do
        ; hash, e BCryptDestroyHash libera. Medido em 2026-10-06: ponteiro nulo
        ; com tamanho 512 devolve STATUS_INVALID_PARAMETER (0xC000000D), e
        ; ponteiro nao-nulo com 512 funciona, entao o par tem de ser 0 e 0.
        status := DllCall("bcrypt\BCryptCreateHash", "Ptr", algoritmo,
            "Ptr*", &hash,
            "Ptr", 0, "UInt", 0,
            "Ptr", 0, "UInt", 0,
            "UInt", 0,
            "Int")
        if (status != 0)
            throw ErroCng("BCryptCreateHash", status)

        try {
            status := DllCall("bcrypt\BCryptHashData", "Ptr", hash,
                "Ptr", dados, "UInt", dados.Size, "UInt", 0, "Int")
            if (status != 0)
                throw ErroCng("BCryptHashData", status)

            status := DllCall("bcrypt\BCryptFinishHash", "Ptr", hash,
                "Ptr", digest, "UInt", digest.Size, "UInt", 0, "Int")
            if (status != 0)
                throw ErroCng("BCryptFinishHash", status)
        } finally {
            DllCall("bcrypt\BCryptDestroyHash", "Ptr", hash, "Int")
            hash := 0
        }
    } finally {
        DllCall("bcrypt\BCryptCloseAlgorithmProvider", "Ptr", algoritmo, "UInt", 0, "Int")
        algoritmo := 0
    }

    return ConverterBufferParaHex(digest)
}

; O parametro se chama "origem" e nao "buffer": nomes em AutoHotkey v2 sao
; case-insensitive, e "buffer" e o mesmo nome da classe embutida Buffer.
ConverterBufferParaHex(origem) {
    hex := ""
    loop origem.Size {
        byte := NumGet(origem, A_Index - 1, "UChar")
        hex .= Format("{:02x}", byte)
    }
    return hex
}

; ─── Encoding ─────────────────────────────────────────────────────────────

; O build embute a UI como Base64 UTF-8; em source o HTML vem do disco. Esta
; e a unica fronteira que traduz a base64 do build para texto. A falha vira
; ErroFatal na partida, porque ali e falha de partida e a protecao unica
; precisa da mesma classe que o resto da partida.
;
; O buffer se chama "destino" e nao "buffer": nomes em AutoHotkey v2 sao
; case-insensitive, e "buffer" e o mesmo nome da classe embutida Buffer. A
; colisao so quebra no executavel compilado — medido em 2026-10-07 —, e o
; sintoma e enganoso: a falha aparece na atribuicao do buffer, com "This local
; variable has not been assigned a value", lancada por DllCall na linha de
; baixo, e nao onde a variavel foi declarada.
DecodificarBase64Utf8(base64Texto) {
    ; CRYPT_STRING_BASE64
    tamanho := 0
    if !DllCall("Crypt32\CryptStringToBinary", "Str", base64Texto, "UInt", 0,
        "UInt", 1, "Ptr", 0, "UIntP", &tamanho, "Ptr", 0, "Ptr", 0)
        throw ErroFatal("Falha ao medir o tamanho da interface embutida", "DecodificarBase64Utf8")

    destino := Buffer(tamanho)
    if !DllCall("Crypt32\CryptStringToBinary", "Str", base64Texto, "UInt", 0,
        "UInt", 1, "Ptr", destino, "UIntP", &tamanho, "Ptr", 0, "Ptr", 0)
        throw ErroFatal("Falha ao decodificar a interface embutida", "DecodificarBase64Utf8")

    return StrGet(destino, tamanho, Configuracao.CodificacaoUtf8)
}

; ─── Erro do CNG ──────────────────────────────────────────────────────────

; O CNG devolve NTSTATUS no valor de retorno, e nao em A_LastError. Por isso
; isto nao reusa ErroWin32: sao origens de erro diferentes, com formatos
; diferentes.
class ErroCng extends Error {
    __New(funcao, status) {
        super.__New(
            funcao " falhou (status CNG 0x" Format("{:08x}", status) ")",
            funcao,
            status
        )
    }
}