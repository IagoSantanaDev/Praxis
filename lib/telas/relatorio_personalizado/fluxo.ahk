; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.

; Gera um relatório pelo modal "Relatórios Personalizado" do FFCV e devolve o
; caminho do .csv em Documentos\Praxis\Planilhas. O texto enviado ao gerador e
; o nome do arquivo são independentes: quem os produz é o macro, não a tela.
;
; O fluxo abre uma instância nova do modal e fecha a dele, e deixa o FFCV no
; estado em que pegou. O gerador (EXECUTASQL.EXE) fecha sozinho depois do OK.
GerarRelatorioPersonalizado(quantidadeDowns, rotuloRelatorio, textoGerador, nomeArquivo) {
    inicio := A_TickCount
    RegistrarInicioFluxo("Relatorio Personalizado", "quantidadeDowns=" quantidadeDowns ", rotulo=" rotuloRelatorio ", arquivo=" nomeArquivo)
    ; Validação inteira antes de tocar no MV: um nome recusado aqui não deixa
    ; o FFCV com o modal aberto.
    caminhoCsv := CaminhoRelatorioCsv(nomeArquivo)
    SelecaoRelatorioValida(quantidadeDowns, rotuloRelatorio)
    TextoGeradorValido(textoGerador)
    if !DirExist(Configuracao.PastaPlanilhas) {
        DirCreate(Configuracao.PastaPlanilhas)
        if !DirExist(Configuracao.PastaPlanilhas)
            throw ErroFatal("Não foi possível preparar a pasta de planilhas."
                , "GerarRelatorioPersonalizado", Configuracao.PastaPlanilhas)
    }

    Registrar(Configuracao.NivelRegistroEtapa, "Relatorio: garantindo FFCV e pasta de planilhas.")
    inicioFfcv := A_TickCount
    ffcv := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    Registrar(Configuracao.NivelRegistroDetalhe, "Relatorio: FFCV garantido em "
        ((A_TickCount - inicioFfcv) & 0xFFFFFFFF) " ms. hwnd=" ffcv ".")
    assinaturaAntes := AssinaturaTela(ffcv, ["hwnd", "classe", "titulo", "controles"])
    modalAnterior := WinExist(RELATORIO_JANELA_MODAL)
    modal := AbrirRelatorioPersonalizado(ffcv, modalAnterior)
    SelecionarRelatorio(modal, quantidadeDowns, rotuloRelatorio)
    ExecutarRelatorio(modal)
    SalvarRelatorioCsv(textoGerador, caminhoCsv)
    SairDoRelatorioPersonalizado(modal, ffcv, assinaturaAntes)
    Registrar(Configuracao.NivelRegistroDetalhe, "Relatorio: CSV gravado em " caminhoCsv " em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms.")
    RegistrarFimFluxo("Relatorio Personalizado", ((A_TickCount - inicio) & 0xFFFFFFFF), "arquivo=" caminhoCsv)
    return caminhoCsv
}