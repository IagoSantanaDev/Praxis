; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Devolve falso quando a janela não está, em vez de estourar: WinGetMinMax
; lança "Target window not found" em alvo que não é janela, e essa exceção
; pularia o estado "nao_ativou" de EsperarTelaPronta e o ErroFatal nomeado da
; tela que o chama.
TrazerAFrente(janela, timeoutMs) {
    try {
        ; Ativa só quando ela não está na frente. Com a janela já ativa o
        ; custo desta função é inteiro o `WinActivate`: `Aguardar` confere a
        ; condição antes de dormir (esperas.ahk:8), então não há espera nenhuma.
        ; Dez `EnviarAtalho` na janela ativa custavam
        ; 1563 ms reativando sempre e ~500 ms com este desvio — 106 ms por
        ; chamada. O guard fica aqui e não no chamador porque reativar é um
        ; detalhe desta função, e replicar `!WinActive && !TrazerAFrente` em
        ; cada chamada é a mesma regra escrita três vezes.
        if WinActive(janela)
            return true
        if (WinGetMinMax(janela) = -1)
            WinRestore(janela)
        WinActivate(janela)
    } catch {
        return false
    }
    return Aguardar(() => WinActive(janela), timeoutMs)
}

; Area Client inteira da janela, para quando o ImageSearch nao tem recorte
; medido. WinGetClientPos devolve X e Y de tela e a largura e a altura do
; client, entao so a medida entra: com CoordMode Pixel Client o ImageSearch
; espera o canto do client, e passar a posicao da janela desloca a regiao.
AreaCliente(janela) {
    if !WinExist(janela)
        throw ErroFatal("A janela nao esta disponivel para calcular a area cliente", "AreaCliente")
    WinGetClientPos(&xTela, &yTela, &largura, &altura, janela)
    return [0, 0, largura, altura]
}

AssinaturaTela(janela, campos := ["hwnd", "classe", "titulo"]) {
    assinatura := Map()
    for campo in campos {
        switch campo {
            case "hwnd":      assinatura[campo] := WinGetID(janela)
            case "classe":    assinatura[campo] := WinGetClass(janela)
            case "titulo":    assinatura[campo] := WinGetTitle(janela)
            case "controles": assinatura[campo] := WinGetControlsHwnd(janela).Length
            default: throw ValueError("Campo de assinatura desconhecido", "AssinaturaTela", campo)
        }
    }
    return assinatura
}

AssinaturasIguais(a, b) {
    if (a.Count != b.Count)
        return false
    for campo, valor in a {
        if !b.Has(campo) || b[campo] !== valor
            return false
    }
    return true
}

AguardarTelaEstavel(janela, estavelMs, timeoutMs) {
    campos := ["hwnd", "classe", "titulo", "controles"]
    inicio := A_TickCount
    ultima := ""
    estavelDesde := 0
    Loop {
        VerificarParada()
        atual := AssinaturaTela(janela, campos)
        if IsObject(ultima) && AssinaturasIguais(atual, ultima) {
            if (((A_TickCount - estavelDesde) & 0xFFFFFFFF) >= estavelMs)
                return true
        } else {
            estavelDesde := A_TickCount
        }
        ultima := atual
        if (((A_TickCount - inicio) & 0xFFFFFFFF) >= timeoutMs)
            return false
        Sleep(Configuracao.PollEsperaMs)
    }
}

AguardarAssinatura(janela, esperada, timeoutMs) {
    campos := []
    for campo in esperada
        campos.Push(campo)
    return Aguardar(() => AssinaturasIguais(AssinaturaTela(janela, campos), esperada), timeoutMs)
}

; "Esperar estabilizar/aparecer" e o par que toda tela usa: primeiro a tela
; chega, depois ela fica com a mesma assinatura por estavelMs. Quem diz que a
; tela chegou e o chamador, porque no MV a troca de tela acontece no mesmo
; HWND — mudam o titulo e a contagem de controles — e o que muda depende de
; cada tela. AguardarTelaEstavel nao espera a janela existir por si: ela chama
; AssinaturaTela, que lanca em janela inexistente.
;
; A ordem e aparecer, trazer para frente e estabilizar: nao da para ativar o
; que ainda nao apareceu, e ativacao move o foco, o que numa tela que vai
; receber texto e tecla precisa acontecer antes de confirmar a estabilidade.
;
; Devolve o hwnd da tela pronta e lanca ErroFatal em cada uma das quatro
; causas. Quem lanca aqui, e nao a tela, porque a tela que traduz o estado em
; quatro mensagens repetidas em oito lugares erra uma das quatro pelo menos
; uma vez — e um estado nao tratado passa em silencio. O texto nomeia a janela
; recebida e o hwnd, que e o que identifica a tela no relato.
EsperarTelaPronta(chegou, janela, estavelMs, timeoutMs) {
    if !Aguardar(chegou, timeoutMs)
        throw ErroFatal(StrReplace(StrReplace(Configuracao.TextoMvTelaNaoApareceu, "{tela}", janela)
            , "{timeout}", timeoutMs), "EsperarTelaPronta")
    hwnd := WinExist(janela)
    if !hwnd
        throw ErroFatal(StrReplace(Configuracao.TextoMvTelaSumiu, "{tela}", janela), "EsperarTelaPronta")
    janelaPronta := "ahk_id " hwnd
    if !TrazerAFrente(janelaPronta, timeoutMs)
        throw ErroFatal(StrReplace(StrReplace(Configuracao.TextoMvTelaFocoRecusado, "{tela}", janela)
            , "{hwnd}", hwnd), "EsperarTelaPronta")
    if !AguardarTelaEstavel(janelaPronta, estavelMs, timeoutMs)
        throw ErroFatal(StrReplace(StrReplace(StrReplace(Configuracao.TextoMvTelaNaoEstabilizou
            , "{tela}", janela), "{estavel}", estavelMs), "{hwnd}", hwnd), "EsperarTelaPronta")
    if !TrazerAFrente(janelaPronta, timeoutMs)
        throw ErroFatal(StrReplace(StrReplace(Configuracao.TextoMvTelaFocoRecusado, "{tela}", janela)
            , "{hwnd}", hwnd), "EsperarTelaPronta")
    return hwnd
}

; Espera uma janela que está na frente da tela do fluxo sair e, só então,
; espera a tela do fluxo voltar a ficar pronta. O critério da janela de fora
; é parâmetro porque quem chama conhece a impressão; a parte não consulta
; constantes de outra tela, para não ganhar include novo nem diálogo na carga.
EsperarTelaVoltar(janela, criterioDeFora, chegou
    , estavelMs := Configuracao.EstabilidadeTelaMs
    , timeoutMs := Configuracao.TimeoutTelaMs) {
    if (criterioDeFora != "") {
        if !AguardarAusenciaEstavel(() => WinExist(criterioDeFora)
            , Configuracao.AusenciaEstavelMs, timeoutMs) {
            titulo := criterioDeFora
            try {
                titulo := WinGetTitle(criterioDeFora)
            } catch {
                ; Sem título legível: o próprio critério identifica a janela.
            }
            throw ErroFatal(StrReplace(Configuracao.TextoMvJanelaDeForaNaoFechou
                , "{janela}", titulo), "EsperarTelaVoltar")
        }
    }
    return EsperarTelaPronta(chegou, janela, estavelMs, timeoutMs)
}