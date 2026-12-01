; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
CaminhoImagemEnvio(tipo) {
    return CaminhoImagemConfigurada("envio", tipo
        , "Imagem da tela de envio desconhecida", "CaminhoImagemEnvio")
}

; Validação antes de tocar no MV: conta e protocolo são dígitos, com o mínimo
; que a configuração já guarda.
ContaEnvioValida(conta) {
    return DigitosValidos(conta, Configuracao.DigitosContaMin)
}

ProtocoloEnvioValido(protocolo) {
    return DigitosValidos(protocolo, Configuracao.DigitosProtocoloMin)
}

; Uma conta recusada duas vezes pelo mesmo aviso vira item de aviso, e o lote
; segue: quem avalia é o operador, o MV já avisou e a tela continua utilizável.
; A decisão é pura para ficar provada sem tela.
AvisoRepetidoRecusaConta(avisos) {
    return avisos > 1
}

; O OCR pode trocar letras em mensagens do MV como "documenta",
; "recebimenta" e "Protocola n.0"; o extrator tambem aceita "canta"/"cont4".
NormalizarParaCasarOcr(texto) {
    texto := RemoverAcentos(StrLower(ColapsarEspacos(texto)))
    for de, para in Map(
        "n.º", "n", "n°", "n", "nº", "n", "n.0", "n", "n.o", "n", "n 0", "n",
        "protocol0", "protocolo", "protoco1o", "protocolo"
    )
        texto := StrReplace(texto, de, para)
    texto := RegExReplace(texto, "\b(canta|cont4|conla)\b", "conta")
    return Trim(RegExReplace(texto, "\s+", " "))
}

ColapsarEspacos(texto) {
    return Trim(RegExReplace(StrReplace(StrReplace(texto, "`r", " "), "`n", " "), "\s+", " "))
}

RemoverAcentos(texto) {
    for de, para in Map(
        "á", "a", "à", "a", "ã", "a", "â", "a", "ä", "a",
        "é", "e", "è", "e", "ê", "e", "ë", "e",
        "í", "i", "ì", "i", "î", "i", "ï", "i",
        "ó", "o", "ò", "o", "õ", "o", "ô", "o", "ö", "o",
        "ú", "u", "ù", "u", "û", "u", "ü", "u",
        "ç", "c"
    )
        texto := StrReplace(texto, de, para)
    return texto
}

; Protocolo do documento que ficou pendente. Exige os três sinais juntos —
; "pendente", o verbo de devolução/recebimento e a palavra protocolo — porque
; "recebimento" também aparece na mensagem de setor e confundir os dois faz o
; fluxo baixar o protocolo errado.
MensagemIndicaDocumentoPendente(mensagem) {
    texto := NormalizarParaCasarOcr(mensagem)
    return InStr(texto, "pendente")
        && (InStr(texto, "devolu") || InStr(texto, "receb") || InStr(texto, "document"))
        && RegExMatch(texto, "protoc[a-z0-9]*")
}

ExtrairProtocoloPendente(mensagem) {
    texto := NormalizarParaCasarOcr(mensagem)
    if !MensagemIndicaDocumentoPendente(texto)
        return ""

    ; Aceita Protocolo, Protocola, Protocol0 e "n.º", "n.0", "nº" lidos errado.
    if RegExMatch(texto, "protoc[a-z0-9]*\s*(?:n|n\.|n0|no|numero|num)?\s*[\.:º°o0]*\s*(\d{4,})", &achado)
        return achado[1]

    ; Fallback seguro: em mensagem de pendência, o primeiro número longo depois
    ; de "protoc*" é o protocolo.
    posicao := RegExMatch(texto, "protoc[a-z0-9]*")
    if !posicao
        return ""
    if RegExMatch(SubStr(texto, posicao), "(\d{4,})", &achado)
        return achado[1]
    return ""
}

ExtrairProtocoloPendenteDaLinha(mensagem, linha) {
    if !MensagemIndicaDocumentoPendente(mensagem)
        return ""

    texto := NormalizarParaCasarOcr(linha)
    posicao := RegExMatch(texto, "protoc[a-z0-9]*", &rotulo)
    if !posicao
        return ""

    restante := SubStr(texto, posicao + StrLen(rotulo[0]))
    padraoNumero := "\b(\d{" Configuracao.DigitosProtocoloMin ",})\b"
    if RegExMatch(restante, padraoNumero, &achado)
        return achado[1]
    return ""
}

ProtocoloPendenteNaLeitura(mensagem, linhaComplementar := "") {
    protocolo := ExtrairProtocoloPendente(mensagem)
    if (StrLen(protocolo) >= Configuracao.DigitosProtocoloMin)
        return protocolo
    return ExtrairProtocoloPendenteDaLinha(mensagem, linhaComplementar)
}

ExtrairProtocoloPendenteDaLeituraComplementar(linha) {
    texto := NormalizarParaCasarOcr(linha)
    if (!(InStr(texto, "devolu") || InStr(texto, "receb") || InStr(texto, "receh")))
        return ""
    posicao := RegExMatch(texto, "protoc[a-z0-9]*", &rotulo)
    if !posicao
        return ""
    restante := SubStr(texto, posicao + StrLen(rotulo[0]))
    padraoNumero := "\b(\d{" Configuracao.DigitosProtocoloMin ",})\b"
    if RegExMatch(restante, padraoNumero, &achado)
        return achado[1]
    return ""
}

ClassificarTipoPopupPelaLinha(linha) {
    texto := NormalizarParaCasarOcr(linha)
    pendente := (InStr(texto, "devolu") || InStr(texto, "receb") || InStr(texto, "receh"))
        && RegExMatch(texto, "protoc[a-z0-9]*")
    setor := RegExMatch(texto, "\bpara\s+conta\b")

    if (pendente && !setor)
        return "pendente"
    if (setor && !pendente)
        return "setor"
    return ""
}

VotarLeituraComplementarPopup(linha) {
    protocolo := ExtrairProtocoloPendenteDaLeituraComplementar(linha)
    if (protocolo != "")
        return Map("classe", "pendente", "numero", protocolo)

    texto := NormalizarParaCasarOcr(linha)
    if RegExMatch(texto, "^\s*(\d{1,4})\s+para\s+conta\b", &setor)
        return Map("classe", "setor", "numero", setor[1])

    return Map("classe", "outro", "numero", "", "texto", texto)
}

ConfirmarLeiturasComplementaresPopup(leituras) {
    if !(leituras is Array) || leituras.Length != 3
        return ""

    votos := []
    for linha in leituras {
        VerificarParada()
        votos.Push(VotarLeituraComplementarPopup(linha))
    }

    primeiro := votos[1]
    for indice, voto in votos {
        if (indice = 1)
            continue
        if (voto["classe"] != primeiro["classe"])
            return ""
        if (primeiro["classe"] = "outro") {
            if (voto["texto"] != primeiro["texto"])
                return ""
        } else if (voto["numero"] != primeiro["numero"])
            return ""
    }

    return Map("texto", Trim(leituras[1])
        , "setorRecebido", primeiro["classe"] = "setor" ? primeiro["numero"] : ""
        , "protocoloPendente", primeiro["classe"] = "pendente" ? primeiro["numero"] : "")
}

; Setor que o MV devolve no registro de envio. Exige "setor", "diferente" e a
; palavra conta: sem os três, a mensagem não é a de divergência.
MensagemIndicaDivergenciaSetor(mensagem) {
    texto := NormalizarParaCasarOcr(mensagem)
    return InStr(texto, "setor") && InStr(texto, "diferente") && InStr(texto, "conta")
}

ExtrairSetorRecebido(mensagem) {
    texto := NormalizarParaCasarOcr(mensagem)
    if !(InStr(texto, "setor") && InStr(texto, "diferente") && InStr(texto, "conta"))
        return ""

    ; Prioridade: o número logo depois de "setor recebido".
    if RegExMatch(texto, "setor\s*(?:recebido|recebida|recebid0|receb1do|receb|receh|recen|reced)[a-z0-9]*\s*[:;.,\-]?\s*(\d{1,4})", &achado)
        return achado[1]

    ; Fallback: o trecho entre "setor receb..." e "conta", com no máximo 4
    ; dígitos, porque conta tem 7 ou mais.
    posicao := RegExMatch(texto, "setor\s*(?:receb|receh|recen|reced)[a-z0-9]*")
    if !posicao
        posicao := RegExMatch(texto, "receb[a-z0-9]*")
    if posicao {
        trecho := SubStr(texto, posicao)
        posicaoConta := InStr(trecho, "conta")
        if posicaoConta
            trecho := SubStr(trecho, 1, posicaoConta - 1)
        if RegExMatch(trecho, "\b(\d{1,4})\b", &achado)
            return achado[1]
    }

    ; Fallback para OCR muito distorcido: o último número curto entre
    ; "diferente" e "conta".
    inicio := InStr(texto, "diferente")
    fim := InStr(texto, "conta")
    if (inicio && fim && fim > inicio) {
        numeros := []
        posicaoNumero := 1
        while (posicaoNumero := RegExMatch(SubStr(texto, inicio, fim - inicio), "\b\d{1,4}\b", &achado, posicaoNumero)) {
            numeros.Push(achado[0])
            posicaoNumero += StrLen(achado[0])
        }
        if numeros.Length
            return numeros[numeros.Length]
    }
    return ""
}

ExtrairSetorRecebidoDaLinha(mensagem, linha) {
    if !MensagemIndicaDivergenciaSetor(mensagem)
        return ""
    linha := NormalizarParaCasarOcr(linha)
    if RegExMatch(linha, "^\s*(\d{1,4})\s+para\s+conta\b", &achado)
        return achado[1]
    return ""
}

SetorRecebidoNaLeitura(mensagem, linhaComplementar) {
    setor := ExtrairSetorRecebido(mensagem)
    if (setor != "")
        return setor
    return ExtrairSetorRecebidoDaLinha(mensagem, linhaComplementar)
}

NumerosDaLeituraDivergem(mensagem, linhaComplementar) {
    protocoloMensagem := ExtrairProtocoloPendente(mensagem)
    if (StrLen(protocoloMensagem) < Configuracao.DigitosProtocoloMin)
        protocoloMensagem := ""
    protocoloLinha := ExtrairProtocoloPendenteDaLinha(mensagem, linhaComplementar)
    if (protocoloMensagem != "" && protocoloLinha != ""
        && protocoloMensagem != protocoloLinha)
        return true

    setorMensagem := ExtrairSetorRecebido(mensagem)
    setorLinha := ExtrairSetorRecebidoDaLinha(mensagem, linhaComplementar)
    return setorMensagem != "" && setorLinha != "" && setorMensagem != setorLinha
}

; Classe do popup pelo texto completo. A linha complementar empresta numero,
; nunca classificacao.
ClasseMensagemPopup(mensagem) {
    if MensagemIndicaDocumentoPendente(mensagem)
        return "pendente"
    if MensagemIndicaDivergenciaSetor(mensagem)
        return "setor"
    return "outro"
}

; Voto de uma volta (mensagem + linha). "" quando a volta se contradiz: o texto
; completo diz um numero e a linha diz outro (Q14).
VotarVoltaPopup(mensagem, linhaComplementar) {
    if NumerosDaLeituraDivergem(mensagem, linhaComplementar)
        return ""

    classe := ClasseMensagemPopup(mensagem)
    numero := ""
    if (classe = "pendente")
        numero := ProtocoloPendenteNaLeitura(mensagem, linhaComplementar)
    else if (classe = "setor")
        numero := SetorRecebidoNaLeitura(mensagem, linhaComplementar)

    return Map("classe", classe
        , "numero", numero
        , "texto", mensagem
        , "textoNormalizado", NormalizarParaCasarOcr(mensagem))
}

; Duas voltas, configuracoes distintas: aceita so quando as duas chegam a mesma
; classe e ao mesmo numero. Sem maioria: maioria reintroduziria a aceitacao de
; duas leituras iguais erradas (Q2).
LeituraConfirmadaPopup(leituras, linhasComplementares := "") {
    votos := []
    Loop leituras.Length {
        VerificarParada()
        linhaComplementar := ""
        if IsObject(linhasComplementares) && linhasComplementares.Length >= A_Index
            linhaComplementar := linhasComplementares[A_Index]
        voto := VotarVoltaPopup(leituras[A_Index], linhaComplementar)
        if IsObject(voto)
            votos.Push(voto)
    }
    if (votos.Length < 2)
        return ""

    primeira := votos[1]
    for indice, voto in votos {
        if (indice = 1)
            continue
        if (voto["classe"] != primeira["classe"])
            return ""
        if (primeira["classe"] = "outro") {
            if (voto["textoNormalizado"] != primeira["textoNormalizado"])
                return ""
            continue
        }
        if (primeira["numero"] = "" || voto["numero"] != primeira["numero"])
            return ""
    }

    return Map("texto", primeira["texto"]
        , "setorRecebido", primeira["classe"] = "setor" ? primeira["numero"] : ""
        , "protocoloPendente", primeira["classe"] = "pendente" ? primeira["numero"] : "")
}

TextoConfirmadoPopup(leituras, linhasComplementares := "") {
    confirmado := LeituraConfirmadaPopup(leituras, linhasComplementares)
    return IsObject(confirmado) ? confirmado["texto"] : ""
}

; Entrada inválida é recusada antes de o MV ser tocado: uma conta com letra
; viraria protocolo errado sem sinal na tela.
ValidarEnvioDocumentos(contas, setorAtual, setorEnvio, tipo) {
    if !(contas is Array) || contas.Length = 0
        throw ValueError("A lista de contas do envio precisa ter ao menos uma conta (recebido: "
            DescreverValorRecusado(contas) ")", "ValidarEnvioDocumentos", contas)
    for conta in contas {
        if !ContaEnvioValida(conta)
            throw ValueError("Conta inválida para envio (recebido: "
                DescreverValorRecusado(conta) ")", "ValidarEnvioDocumentos", conta)
    }
    if !(setorAtual is String) || !RegExMatch(setorAtual, "^\d+$")
        throw ValueError("Setor atual inválido (recebido: "
            DescreverValorRecusado(setorAtual) ")", "ValidarEnvioDocumentos", setorAtual)
    if !(setorEnvio is String) || !RegExMatch(setorEnvio, "^\d+$")
        throw ValueError("Setor de envio inválido (recebido: "
            DescreverValorRecusado(setorEnvio) ")", "ValidarEnvioDocumentos", setorEnvio)
    if !(tipo is String) || !ENVIO_TIPO_ROTULOS.Has(tipo)
        throw ValueError("Tipo de envio inválido (recebido: "
            DescreverValorRecusado(tipo) ")", "ValidarEnvioDocumentos", tipo)
    return true
}

; Nenhum modal no prazo é o caso normal: a conta entrou. Modal que aparece é
; classificado pelo ícone, não pelo texto — a janela chega primeiro e o ícone
; diz o que é, para só o aviso de erro pagar OCR.
; Devolve "aviso", "erro" ou "" (conta aceita).
ClassificarModalEnvio(timeoutMs) {
    if !Aguardar(() => WinExist(MV_MODAL_MENSAGEM) != 0, timeoutMs)
        return ""

    ; A chegada já foi conferida acima, e o componente compartilhado confirma
    ; de novo, foca e estabiliza: é o mesmo das outras telas e nomeia as quatro
    ; causas, por isso a tela não escreve o próprio "recusou o foco". Se o
    ; popup sumir nesse intervalo, o componente diz que ele sumiu.
    ; `timeoutMs` só limita a detecção rápida de popup; depois que apareceu,
    ; a tela precisa do prazo completo para estabilizar.
    hwnd := EsperarTelaPronta(() => true, MV_MODAL_MENSAGEM
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)

    ; AguardarImagem calcula a area Client da janela antes de cada varredura.
    janela := "ahk_id " hwnd
    ; Aviso primeiro, porque os dois ícones convém no mesmo popup e o aviso é
    ; o que não custa OCR.
    tipo := ClassificarIconeModalMv(janela, ["aviso", "erro"]
        , Configuracao.TimeoutControleMs)
    if (tipo = "")
        throw ErroFatal("O popup do MV apareceu sem nenhum dos ícones de aviso ou erro. Hwnd: " hwnd, "ClassificarModalEnvio")
    return tipo
}

; A triagem seleciona o limiar pelo rótulo da mensagem. As leituras finais usam
; o mesmo recorte e confirmam classe e número antes de devolver o resultado.
LeituraComplementarConfigurada(monocromatico := ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR) {
    return Map("nome", "complementar"
        , "x", ENVIO_OCR_POPUP_ESQUERDA, "y", ENVIO_OCR_POPUP_TOPO
        , "largura", ENVIO_OCR_POPUP_DIREITA - ENVIO_OCR_POPUP_ESQUERDA
        , "altura", ENVIO_OCR_POPUP_BASE - ENVIO_OCR_POPUP_TOPO
        , "escala", ENVIO_OCR_ESCALA_COMPLEMENTAR
        , "monocromatico", monocromatico)
}

; Retangulo x1,y1,x2,y2 no Client, no mesmo formato que DescreverRegiao usa
; para a busca de imagem, para a mensagem de erro e o log dizerem onde o OCR leu.
RegiaoOcrPopup() {
    return [ENVIO_OCR_POPUP_ESQUERDA, ENVIO_OCR_POPUP_TOPO
        , ENVIO_OCR_POPUP_DIREITA, ENVIO_OCR_POPUP_BASE]
}

; Linha sem o numero do setor ("para conta: N") ou com sinais de pendencia mas
; sem o protocolo e leitura falha, nao mensagem desconhecida: o texto diz o que
; faltou e traz a regiao lida, para o operador conferir o popup na tela. Nenhum
; setor e inventado a partir da conta e nenhum protocolo, de outro numero.
DescreverFalhaPopupNaoReconhecido(conta, texto, caminhoPrint := "") {
    regiao := " Regiao OCR (Client): " DescreverRegiao(RegiaoOcrPopup()) "."
    if (caminhoPrint != "")
        regiao .= " Print do popup: " caminhoPrint "."
    normalizado := NormalizarParaCasarOcr(texto)
    if InStr(normalizado, "para conta")
        return "O setor recebido nao foi lido no popup de erro ao enviar a conta " conta
            . ": a linha veio sem o numero do setor. Texto lido: " texto "." regiao
    if (InStr(normalizado, "protoc") || InStr(normalizado, "pendente") || InStr(normalizado, "devolu"))
        return "O protocolo pendente nao foi lido no popup de erro ao enviar a conta " conta
            . ": a linha indica documento pendente sem o numero do protocolo. Texto lido: " texto "." regiao
    return "Popup não reconhecido ao enviar a conta " conta ". Texto lido: " texto "." regiao
}

; A linha complementar corre sempre (Q4): com numero errado e plausivel no texto
; completo, a condicao antiga (classificar pendencia ou divergencia) nao dispara
; nada e nao ha contra o que comparar.
LerLinhaComplementarPopup(hwnd, monocromatico := ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR) {
    leituraComplementar := LeituraComplementarConfigurada(monocromatico)
    inicio := A_TickCount
    linha := Trim(LerRegiaoOcr(hwnd, leituraComplementar["x"], leituraComplementar["y"]
        , leituraComplementar["largura"], leituraComplementar["altura"], leituraComplementar["escala"]
        , leituraComplementar["monocromatico"]).Text)
    Registrar(Configuracao.NivelRegistroDetalhe, "Envio: OCR bruto complementar"
        " escala=" leituraComplementar["escala"] " monocromatico=" leituraComplementar["monocromatico"]
        " regiao=" DescreverRegiao(RegiaoOcrPopup())
        . " tempo=" ((A_TickCount - inicio) & 0xFFFFFFFF) "ms texto=" linha ".")
    return linha
}

; Recorte errado nao da erro silencioso: da tres leituras vazias e fatal. Aqui a
; janela fora do tamanho esperado vira erro nomeado, com as medidas na mensagem.
ConfirmarTamanhoPopupParaOcr(hwnd) {
    dimensoesCliente := AreaCliente("ahk_id " hwnd)
    leituraComplementar := LeituraComplementarConfigurada()
    if (leituraComplementar["x"] + leituraComplementar["largura"] > dimensoesCliente[3]
        || leituraComplementar["y"] + leituraComplementar["altura"] > dimensoesCliente[4])
        throw ErroFatal("O popup do MV esta menor que a regiao de OCR."
            . " Recorte complementar: x=" leituraComplementar["x"]
            . ", y=" leituraComplementar["y"] ", largura=" leituraComplementar["largura"]
            . ", altura=" leituraComplementar["altura"] "; area Client: "
            . dimensoesCliente[3] "x" dimensoesCliente[4] ".", "ConfirmarTamanhoPopupParaOcr")
}

; Limiares da confirmacao na ordem em que sao tentados. Pendencia so tem o 128;
; setor tenta o 160 e, se ele nao confirmar numero, o 128.
LimiaresConfirmacaoPopup(tipoTriagem) {
    if (tipoTriagem = "pendente")
        return [ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR_PENDENCIA]
    return [ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR
        , ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR_ALTERNATIVO]
}

NumeroConfirmadoDaClasse(confirmado, tipoTriagem) {
    if !IsObject(confirmado)
        return ""
    return tipoTriagem = "pendente"
        ? confirmado["protocoloPendente"]
        : confirmado["setorRecebido"]
}

LerTresLeiturasPopup(hwnd, monocromatico) {
    leituras := []
    Loop 3 {
        VerificarParada()
        if (leituras.Length)
            Sleep(ENVIO_OCR_INTERVALO_CONFIRMACAO_MS)
        if !WinExist("ahk_id " hwnd)
            throw ErroFatal("O popup de erro do MV saiu durante a leitura.", "LerMensagemDeErro")

        leituras.Push(LerLinhaComplementarPopup(hwnd, monocromatico))
    }
    return leituras
}

; A triagem usa apenas o rotulo da linha para selecionar os limiares; seus digitos
; nunca entram no resultado. As tres leituras de cada limiar confirmam classe e
; numero; o limiar seguinte so e tentado quando o anterior nao confirma numero.
LerMensagemDeErro() {
    inicio := A_TickCount
    hwnd := WinExist(MV_MODAL_MENSAGEM)
    if !hwnd
        throw ErroFatal("O popup de erro do MV não está mais na tela.", "LerMensagemDeErro")

    ConfirmarTamanhoPopupParaOcr(hwnd)

    VerificarParada()
    linhaTriagem := LerLinhaComplementarPopup(hwnd
        , ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR_PENDENCIA)
    tipoTriagem := ClassificarTipoPopupPelaLinha(linhaTriagem)
    if (tipoTriagem = "")
        throw ErroFatal("A triagem OCR nao distinguiu pendencia de setor. Texto lido: "
            . linhaTriagem ".", "LerMensagemDeErro")

    limiares := LimiaresConfirmacaoPopup(tipoTriagem)
    Registrar(Configuracao.NivelRegistroEtapa, "Envio: triagem OCR identificou "
        tipoTriagem " no popup; limiares de confirmacao=" JoinTextos(limiares, ", ") ".")
    todasLeituras := []
    confirmouSemNumero := false
    for monocromatico in limiares {
        leituras := LerTresLeiturasPopup(hwnd, monocromatico)
        for leitura in leituras
            todasLeituras.Push(leitura)
        confirmado := ConfirmarLeiturasComplementaresPopup(leituras)
        if (NumeroConfirmadoDaClasse(confirmado, tipoTriagem) != "") {
            Registrar(Configuracao.NivelRegistroDetalhe, "Envio: três leituras OCR complementares confirmadas"
                " com limiar " monocromatico " em " ((A_TickCount - inicio) & 0xFFFFFFFF) "ms.")
            return confirmado
        }
        confirmouSemNumero := confirmouSemNumero || IsObject(confirmado)
    }

    if confirmouSemNumero
        throw ErroFatal("A triagem identificou " tipoTriagem
            ", mas as leituras nao confirmaram numero dessa classe. Triagem=["
            linhaTriagem "] leituras=[" JoinTextos(todasLeituras, " | ") "]"
            , "LerMensagemDeErro")
    throw ErroFatal("As três leituras OCR complementares divergiram. "
        . JoinTextos(todasLeituras, " | "), "LerMensagemDeErro")
}
