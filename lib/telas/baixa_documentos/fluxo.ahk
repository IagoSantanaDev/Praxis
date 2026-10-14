; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
BaixarProtocolo(protocolo, coletarContas := true, notificarUI := true) {
    if !ProtocoloBaixaValido(protocolo)
        throw ValueError("Protocolo invalido: " protocolo, "BaixarProtocolo", protocolo)

    clipboardSalvo := ClipboardAll()
    try {
        janela := GarantirModulo(MV_JANELA_MOVDOC, "MOV DOC"
            , Configuracao.EstabilidadeTela, Configuracao.TimeoutTela)
        assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])
        AbrirTelaBaixa(janela)
        ConsultarProtocolo(janela, protocolo)
        coleta := coletarContas
            ? ColetarGrid(janela, protocolo)
            : PercorrerGrid(janela, protocolo, notificarUI)
        FinalizarBaixa(janela, protocolo, coleta, coletarContas, notificarUI)
        SairDaBaixa(janela, assinaturaAntes)
        return coleta["linhas"]
    } finally {
        A_Clipboard := clipboardSalvo
    }
}