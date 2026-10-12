; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
TrazerAFrente(janela, timeoutMs) {
    if (WinGetMinMax(janela) = -1)
        WinRestore(janela)
    WinActivate(janela)
    return Aguardar(() => WinActive(janela), timeoutMs)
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
    limite := A_TickCount + timeoutMs
    ultima := ""
    estavelDesde := 0
    Loop {
        VerificarParada()
        atual := AssinaturaTela(janela, campos)
        if IsObject(ultima) && AssinaturasIguais(atual, ultima) {
            if (A_TickCount - estavelDesde >= estavelMs)
                return true
        } else {
            estavelDesde := A_TickCount
        }
        ultima := atual
        if (A_TickCount >= limite)
            return false
        Sleep(Configuracao.BaixaPollEspera)
    }
}

AguardarAssinatura(janela, esperada, timeoutMs) {
    campos := []
    for campo in esperada
        campos.Push(campo)
    return Aguardar(() => AssinaturasIguais(AssinaturaTela(janela, campos), esperada), timeoutMs)
}