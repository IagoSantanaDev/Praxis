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

ClicarBotao(janela, classNN) {
    try ControlGetPos(&x, &y, &largura, &altura, classNN, janela)
    catch
        return false
        
    if (largura <= 0 || altura <= 0)
        return false
        
    if !TrazerAFrente(janela, Configuracao.TimeoutControle)
        return false
        
    try {
        ; ControlClick envia o clique diretamente ao controle/coordenada 
        ; sem a necessidade de alterar o CoordMode ou mover o cursor físico.
        ControlClick(classNN, janela, , , 1, "NA")
        Sleep(Configuracao.AssentamentoTecla)
    } catch {
        return false
    }
    
    return true
}


CheckboxHabilitado(janela, classNN) {
    try return ControlGetEnabled(classNN, janela)
    catch
        return ""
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
    if !TrazerAFrente(janela, Configuracao.TimeoutControle)
        throw ErroFatal("Não consegui ativar a janela para clicar na grid.", "ClicarNaCelula")
    
    ; Calcula as coordenadas finais aplicando o offset
    xFinal := x + MV_CELULA_OFFSET_X
    yFinal := y + MV_CELULA_OFFSET_Y
    
    try {
        ; Envia o clique diretamente para a coordenada X e Y da janela (Client/Window)
        ; "NA" melhora a confiabilidade e evita mover o ponteiro físico do mouse.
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