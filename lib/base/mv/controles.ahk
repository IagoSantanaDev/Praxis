; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
LerTexto(janela, classNN) {
    try return ControlGetText(classNN, janela)
    catch
        return ""
}

EscreverTexto(janela, classNN, texto) {
    try ControlSetText(texto, classNN, janela)
    catch
        return false
    return Aguardar(() => StrCompare(LerTexto(janela, classNN), texto, "On") = 0
        , Configuracao.TimeoutControle, Configuracao.PollControle)
}

; Traz a tela para frente e só depois digita. A ordem é o contrato: uma tecla
; enviada com a tela em segundo plano vai para a janela que estiver na frente,
; e o Forms engole a tecla sem dar sinal nenhum.
EnviarAtalho(janela, atalho) {
    if !TrazerAFrente(janela, Configuracao.TimeoutControle)
        return false
    Send(atalho)
    Sleep(Configuracao.AssentamentoTecla)
    return true
}

; Mesma ordem de EnviarAtalho, com SendText: o texto entra literal e nenhum
; caractere dele vira tecla. Texto com {Enter}, ^ ou + é conteúdo, não comando.
EnviarTexto(janela, texto) {
    if !TrazerAFrente(janela, Configuracao.TimeoutControle)
        return false
    SendText(texto)
    Sleep(Configuracao.AssentamentoTecla)
    return true
}

ClicarBotao(janela, classNN) {
    try {
        if !TrazerAFrente(janela, Configuracao.TimeoutControle)
            return false
        ControlClick(classNN, janela, , , 1, "NA")
        Sleep(Configuracao.AssentamentoTecla)
    } catch {
        return false
    }

    return true
}

; Clica pelo rotulo que o operador ve, e nao por ClassNN. No MV o ButtonN e
; reatribuido a cada render e o Window Spy do mesmo popup mostra Button1 e
; Button2 com rotulos trocados; o rotulo e o que nao muda. O "&" do mnemonico
; e ignorado, e a comparacao ignora a caixa: o mesmo botao aparece como "&Sim"
; e como "SIM" nos dumps, e a V2 comparava o texto exato (mv_session.ahk:732),
; o que so casaria com uma das duas formas. StrCompare recebe false, e nao
; "On": medido em 2.0.30, "On" vale como verdadeiro e compara com caixa.
; Devolve falso quando a janela nao esta ou nenhum botao tem o rotulo, para o
; chamador nomear a falha.
ClicarBotaoPorTexto(janela, texto) {
    try {
        if !TrazerAFrente(janela, Configuracao.TimeoutControle)
            return false
        for hwnd in WinGetControlsHwnd(janela) {
            try {
                if (SubStr(ControlGetClassNN(hwnd), 1, 6) != "Button")
                    continue
                if (StrCompare(StrReplace(ControlGetText(hwnd), "&"), StrReplace(texto, "&"), false) != 0)
                    continue
                ControlClick(hwnd, , , , 1, "NA")
                Sleep(Configuracao.AssentamentoTecla)
                return true
            } catch {
                continue
            }
        }
    } catch {
        return false
    }

    return false
}

CheckboxHabilitado(janela, classNN) {
    try return ControlGetEnabled(classNN, janela)
    catch
        return ""
}

; ComboBox devolve o texto da opcao selecionada, nunca o indice. Texto vazio
; significa "nao leu", e quem chama decide o que fazer com isso.
LerEscolhaCombo(janela, classNN) {
    try return ControlGetChoice(classNN, janela)
    catch
        return ""
}

; Escolher por texto e a unica forma que nao depende de foco: a letra digitada
; vai para o controle que estiver com foco, e no Forms isso pode ser um campo
; de texto que ja estava preenchido.
EscolherOpcaoCombo(janela, classNN, opcao) {
    try ControlChooseString(opcao, classNN, janela)
    catch
        return false
    return true
}

LerCheckbox(janela, classNN) {
    try return ControlGetChecked(classNN, janela)
    catch
        return ""
}

MarcarCheckbox(janela, classNN, marcado) {
    if (CheckboxHabilitado(janela, classNN) != 1)
        return false
    try ControlSetChecked(marcado, classNN, janela)
    catch
        return false
    esperado := marcado ? 1 : 0
    return Aguardar(() => LerCheckbox(janela, classNN) = esperado
        , Configuracao.TimeoutControle, Configuracao.PollControle)
}

ClicarNaCelula(janela, x, y) {
    ; Ativar só quando a janela não está na frente. O `ControlClick` é
    ; endereçado à janela e não depende de foco; o que depende de foco é o
    ; `Send` que `LerCampoPorClique` faz logo depois. Medido em 2026-10-16 na
    ; grade sintética do probe `baixa_grade`: reativar a cada célula custava
    ; 109 ms, oito vezes por bloco na grade da Baixa, sem ganho nenhum — com a
    ; janela já na frente o clique saía igual. Quando o foco **não** está aqui,
    ; `WinActive` é falso e a ativação acontece como sempre; minimizada também
    ; cai no mesmo caminho, porque minimizada não está ativa.
    if !WinActive(janela) && !TrazerAFrente(janela, Configuracao.TimeoutControle)
        throw ErroFatal("Não consegui ativar a janela para clicar na grid.", "ClicarNaCelula")
    
    ; Calcula as coordenadas finais aplicando o offset
    xFinal := x + MV_CELULA_OFFSET_X
    yFinal := y + MV_CELULA_OFFSET_Y
    
    try {
        ControlClick("X" xFinal " Y" yFinal, janela, , , 1, "NA")
        Sleep(Configuracao.AssentamentoTecla)
    } catch Error as err {
        throw ErroFatal("Falha ao enviar ControlClick para a célula: " err.Message, "ClicarNaCelula")
    }
}

CopiarTextoSelecionado(timeoutMs) {
    A_Clipboard := ""
    Send("^c")
    if !ClipWait(timeoutMs / 1000)
        return ""
    return Trim(A_Clipboard)
}

LerCampoPorClique(janela, x, y, valida) {
    ClicarNaCelula(janela, x, y)
    Send("{Home}{Shift down}{End}{Shift up}")
    valor := CopiarTextoSelecionado(Configuracao.BaixaClipboardPrimeiraLeitura)
    if valida(valor)
        return valor
    valor := CopiarTextoSelecionado(Configuracao.BaixaClipboardSegundaLeitura)
    return valida(valor) ? valor : ""
}