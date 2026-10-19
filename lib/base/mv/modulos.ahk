; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
GarantirModulo(tituloModulo, nome, estavelMs, timeoutMs) {
    hwnd := WinExist(tituloModulo)
    if !hwnd
        throw ErroFatal(StrReplace(Configuracao.TextoMvModuloFechado, "{modulo}", nome), "GarantirModulo")
    janela := "ahk_id " hwnd
    EsperarTelaPronta(() => WinExist(janela) != 0, janela, estavelMs, timeoutMs)
    return janela
}