; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
GarantirModulo(tituloModulo, nome, estavelMs, timeoutMs) {
    hwnd := WinExist(tituloModulo)
    if !hwnd
        throw ErroFatal("O " nome " não está aberto. Abra e autentique o " nome " manualmente no MV2000i antes de iniciar.", "GarantirModulo")
    janela := "ahk_id " hwnd
    if !TrazerAFrente(janela, timeoutMs)
        throw ErroFatal("Não consegui trazer o " nome " para frente.", "GarantirModulo")
    if !AguardarTelaEstavel(janela, estavelMs, timeoutMs)
        throw ErroFatal("O " nome " não estabilizou.", "GarantirModulo")
    return janela
}