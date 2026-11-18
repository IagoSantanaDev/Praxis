; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
;
; Fluxo de tela da geração de XML (FFCV, Monitoração de Faturamento - TISS).
; Ele consulta a remessa, abre a tela embarcada do XML, grava o arquivo em
; Documentos\Praxis\XML e devolve o caminho completo.
;
; O número da remessa é do macro, e é também o nome do arquivo: quem chama já
; conhece o número, e é o único que pode dizer qual remessa é esta.
;
; O fluxo abre a tela TISS e fecha no fim, e devolve o FFCV ao estado em que o
; pegou. A consulta sem registros é um resultado parcial reconhecido, não falha.

GerarXmlTiss(remessa) {
    inicio := A_TickCount
    RegistrarInicioFluxo("Gerar XML TISS", "remessa=" remessa)
    ; O nome da variavel nao pode ser o da funcao: em AutoHotkey v2 os nomes nao
    ; diferenciam caixa, e a variavel local esconderia CaminhoXml.
    caminho := CaminhoXml(remessa)
    PrepararPastaXml()

    janela := GarantirModulo(MV_JANELA_FFCV, "FFCV"
        , Configuracao.EstabilidadeTelaMs, Configuracao.TimeoutTelaMs)
    assinaturaAntes := AssinaturaTela(janela, ["hwnd", "classe", "titulo", "controles"])

    AbrirTelaTiss(janela)
    InformarRemessaTiss(janela, remessa)
    estadoConsulta := ConsultarRemessa(janela)
    if (estadoConsulta = "sem_registros")
        return EncerrarXmlTissSemRegistros(janela, assinaturaAntes, remessa, inicio)

    resultadoPainel := AbrirPainelXml(janela)
    painel := resultadoPainel["janela"]

    ; Medido antes de o MV gravar: o Windows substitui o arquivo sem perguntar, e
    ; só a hora de escrita separa o .xml desta rodada do que sobrou da anterior.
    dataAnterior := DataGravacaoPrecisa(caminho)
    GravarXml(painel, caminho)
    TratarPopupDoXml(painel)
    ConfirmarGravacaoDoXml(caminho, dataAnterior)
    if resultadoPainel["erro_mv"]
        RegistrarFato("tiss_log_erro", Map("remessa", remessa, "caminho", caminho))
    if (resultadoPainel["regerar_lotes"].Length > 0)
        RegistrarFato("tiss_regerar_lotes", Map("remessa", remessa, "caminho", caminho
            , "quantidade", resultadoPainel["regerar_lotes"].Length))
    VoltarDoPainelXml(painel)
    SairDaTelaTiss(janela, assinaturaAntes)
    Registrar(Configuracao.NivelRegistroDetalhe, "TISS: XML da remessa " remessa " concluido em " ((A_TickCount - inicio) & 0xFFFFFFFF) " ms. caminho=" caminho ".")
    RegistrarFimFluxo("Gerar XML TISS", ((A_TickCount - inicio) & 0xFFFFFFFF), "remessa=" remessa ", caminho=" caminho)
    return caminho
}
