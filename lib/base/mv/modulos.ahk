; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
GarantirModulo(tituloModulo, nome, estavelMs, timeoutMs) {
    hwnd := WinExist(tituloModulo)
    if !hwnd
        throw ErroFatal("O " nome " não está aberto. Abra e autentique o " nome " manualmente no MV2000i antes de iniciar.", "GarantirModulo")
    janela := "ahk_id " hwnd
    resultado := EsperarTelaPronta(() => WinExist(janela) != 0, janela, estavelMs, timeoutMs)
    if (resultado["estado"] != "estabilizou")
        throw ErroFatal("O " nome " não ficou pronto: " resultado["estado"]
            (resultado["estado"] = "nao_ativou" ? " — o Windows recusou o foco" : ""), "GarantirModulo")
    return janela
}