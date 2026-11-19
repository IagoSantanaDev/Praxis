; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Gerado por tools/gerar-configuracao.ps1 a partir de configuracao.json.
class Configuracao {
    ; Caminhos resolvidos: segmentos relativos ficam no JSON para o build.
    static CaminhosImagem := Map(
        "baixa.salvou", ["assets\mv\mv_salvo.png", "ImageSearch\mv_salvo.png"],
        "envio.setor_atual", ["assets\envio_documentos\envio_setor_atual.png", "ImageSearch\envio_setor_atual.png"],
        "envio.setor_envio", ["assets\envio_documentos\envio_setor_envio.png", "ImageSearch\envio_setor_envio.png"],
        "envio.campo_conta", ["assets\envio_documentos\envio_campo_conta.png", "ImageSearch\envio_campo_conta.png"],
        "mv.consulta_habilitada", ["assets\mv\mv_consulta_habilitada.png", "ImageSearch\mv_consulta_habilitada.png"],
        "mv.consulta", ["assets\mv\mv_consulta.png", "ImageSearch\mv_consulta.png"],
        "mv.consulta_sem_registros", ["assets\mv\mv_consulta_sem_registros.png", "ImageSearch\mv_consulta_sem_registros.png"],
        "mv.modal_aviso", ["assets\mv\mv_modal_aviso.png", "ImageSearch\mv_modal_aviso.png"],
        "mv.modal_erro", ["assets\mv\mv_modal_erro.png", "ImageSearch\mv_modal_erro.png"],
        "mv.modal_info", ["assets\mv\mv_modal_info.png", "ImageSearch\mv_modal_info.png"],
        "fechamento.log_erro", ["assets\fechar_remessa\log_erro.png", "ImageSearch\log_erro.png"],
        "fechamento.data_entrega", ["assets\fechar_remessa\fechamento_data_entrega.png", "ImageSearch\fechamento_data_entrega.png"],
        "fechamento.data_vencimento", ["assets\fechar_remessa\fechamento_data_vencimento.png", "ImageSearch\fechamento_data_vencimento.png"],
        "fechamento.lote_referencia", ["assets\fechar_remessa\fechamento_lote_referencia.png", "ImageSearch\fechamento_lote_referencia.png"],
        "fechamento.campo_remessa", ["assets\fechar_remessa\fechamento_campo_remessa.png", "ImageSearch\fechamento_campo_remessa.png"],
        "tiss_xml.codigo_cliente", ["assets\tiss_xml\tiss_codigo_cliente.png", "ImageSearch\tiss_codigo_cliente.png"],
        "tiss_xml.codigo_convenio", ["assets\tiss_xml\tiss_codigo_convenio.png", "ImageSearch\tiss_codigo_convenio.png"],
        "tiss_xml.regerar_lotes", ["assets\tiss_xml\tiss_regerar_lotes.png", "ImageSearch\tiss_regerar_lotes.png"],
        "tiss_xml.tela_tiss", ["assets\tiss_xml\tela_tiss.png", "ImageSearch\tela_tiss.png"],
        "tiss_xml.log_evento", ["assets\tiss_xml\tiss_log_evento.png", "ImageSearch\tiss_log_evento.png"],
        "tiss_xml.painel_gerado", ["assets\tiss_xml\tiss_xml_gerado.png", "ImageSearch\tiss_xml_gerado.png"],
        "tiss_xml.substituir", ["assets\tiss_xml\xml_substituir.png", "ImageSearch\xml_substituir.png"],
        "tiss_xml.gerado_sucesso", ["assets\tiss_xml\xml_gerado_sucesso.png", "ImageSearch\xml_gerado_sucesso.png"],
        "ffcv_remessa.lista_valores", ["assets\mv\mv_consulta.png", "ImageSearch\mv_consulta.png"],
        "ffcv_remessa.dados_controles", ["assets\ffcv_remessa\ffcv_foco_grid.png", "ImageSearch\ffcv_foco_grid.png"],
        "ffcv_remessa.campo_tipo", ["assets\ffcv_remessa\ffcv_campo_tipo.png", "ImageSearch\ffcv_campo_tipo.png"],
        "ffcv_remessa.remessa_criada", ["assets\mv\mv_salvo.png", "ImageSearch\mv_salvo.png"],
        "ffcv_remessa.conta_inserida", ["assets\ffcv_remessa\ffcv_f10_sem_alteracao.png", "ImageSearch\ffcv_f10_sem_alteracao.png"],
        "ffcv_remessa.erro_conta_aberta", ["assets\ffcv_remessa\erro_conta_aberta.png", "ImageSearch\erro_conta_aberta.png"],
        "ffcv_remessa.erro_campo_obrigatorio", ["assets\ffcv_remessa\erro_campo_obrigatorio.png", "ImageSearch\erro_campo_obrigatorio.png"],
        "ffcv_remessa.erro_conta_ja_inclusa", ["assets\ffcv_remessa\erro_conta_ja_inclusa.png", "ImageSearch\erro_conta_ja_inclusa.png"],
        "ffcv_remessa.erro_fora_do_filtro", ["assets\ffcv_remessa\erro_fora_do_filtro.png", "ImageSearch\erro_fora_do_filtro.png"],
        "ffcv_remessa.erro_conta_outra_remessa", ["assets\ffcv_remessa\erro_conta_outra_remessa.png", "ImageSearch\erro_conta_outra_remessa.png"],
        "ffcv_remessa.erro_conta_remessa_conflitante", ["assets\ffcv_remessa\erro_conta_remessa_conflitante.png", "ImageSearch\erro_conta_remessa_conflitante.png"],
        "ffcv_remessa.erro_tipo_diferente_remessa", ["assets\ffcv_remessa\erro_tipo_diferente_remessa.png", "ImageSearch\erro_tipo_diferente_remessa.png"],
        "ffcv_remessa.competencia_formulario", ["assets\ffcv_remessa\ffcv_competencia_formulario.png", "ImageSearch\ffcv_competencia_formulario.png"],
        "ffcv_remessa.competencia_descricao", ["assets\ffcv_remessa\ffcv_competencia_descricao.png", "ImageSearch\ffcv_competencia_descricao.png"],
        "ffcv_remessa.competencia_campo", ["assets\ffcv_remessa\ffcv_competencia_campo.png", "ImageSearch\ffcv_competencia_campo.png"],
        "ffcv_remessa.sinal", ["assets\ffcv_remessa\ffcv_remessa_sinal.png", "ImageSearch\ffcv_remessa_sinal.png"],
        "ffcv_remessa.campo_conta", ["assets\ffcv_remessa\ffcv_campo_conta.png", "ImageSearch\ffcv_campo_conta.png"],
        "ffcv_remessa.popup_aberto", ["assets\ffcv_remessa\ffcv_popup_aberto.png", "ImageSearch\ffcv_popup_aberto.png"],
        "ffcv_remessa.dropdown_tipo", ["assets\ffcv_remessa\ffcv_dropdown_tipo.png", "ImageSearch\ffcv_dropdown_tipo.png"]
    )
    ; Cor de fundo que a busca trata como curinga, por arquivo.
    static TransparenciaImagem := Map(
        "tiss_log_evento.png", "C0C0C0",
        "tela_tiss.png", "C0C0C0",
        "tiss_xml_gerado.png", "C0C0C0",
        "ffcv_popup_aberto.png", "C0C0C0",
        "log_erro.png", "C0C0C0"
    )
    ; Regiao de busca de cada imagem, em coordenadas client. "ancora" = base ou
    ; topo monta o retangulo da medida do client; "client" e a area toda.
    static RegiaoImagem := Map(
        "tiss_codigo_cliente.png", Map("ancora", "client"),
        "mv_consulta.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "mv_salvo.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "mv_consulta_habilitada.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "envio_setor_atual.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "envio_setor_envio.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "envio_campo_conta.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_foco_grid.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_campo_tipo.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_campo_conta.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "mv_consulta_sem_registros.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_competencia_formulario.png", Map("ancora", "topo", "topo", 33, "altura", 220, "direita", 989),
        "ffcv_competencia_descricao.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_competencia_campo.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_f10_sem_alteracao.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_remessa_sinal.png", Map("ancora", "topo", "topo", 134, "altura", 114, "esquerda", 8, "direita", 386),
        "erro_campo_obrigatorio.png", Map("ancora", "client"),
        "erro_conta_aberta.png", Map("ancora", "client"),
        "erro_conta_ja_inclusa.png", Map("ancora", "client"),
        "erro_conta_outra_remessa.png", Map("ancora", "client"),
        "erro_conta_remessa_conflitante.png", Map("ancora", "client"),
        "erro_fora_do_filtro.png", Map("ancora", "client"),
        "erro_tipo_diferente_remessa.png", Map("ancora", "client"),
        "fechamento_campo_remessa.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "fechamento_data_entrega.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "fechamento_data_vencimento.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "fechamento_lote_referencia.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_dropdown_tipo.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "ffcv_popup_aberto.png", Map("ancora", "topo", "topo", 33, "altura", 220, "direita", 989),
        "log_erro.png", Map("ancora", "topo", "topo", 33, "altura", 220, "direita", 989),
        "mv_modal_aviso.png", Map("ancora", "client"),
        "mv_modal_erro.png", Map("ancora", "client"),
        "mv_modal_info.png", Map("ancora", "client"),
        "tela_tiss.png", Map("ancora", "topo", "topo", 33, "altura", 220, "direita", 989),
        "tiss_codigo_convenio.png", Map("ancora", "base", "altura", 38, "direita", 404),
        "tiss_log_evento.png", Map("ancora", "topo", "topo", 33, "altura", 220, "direita", 989),
        "tiss_regerar_lotes.png", Map("ancora", "client"),
        "tiss_xml_gerado.png", Map("ancora", "topo", "topo", 33, "altura", 220, "direita", 989),
        "xml_gerado_sucesso.png", Map("ancora", "client"),
        "xml_substituir.png", Map("ancora", "client")
    )
    static PastaTrabalho => A_MyDocuments "\" "Praxis"
    static PastaLogs => Configuracao.PastaTrabalho "\" "Logs"
    static PastaXml => Configuracao.PastaTrabalho "\" "XML"
    static PastaPlanilhas => Configuracao.PastaTrabalho "\" "Planilhas"
    static PastaAplicacao => A_ScriptDir
    static CaminhoUi => Configuracao.PastaAplicacao "\" "lib\ui\index.html"
    static CaminhoLoaderDistribuicao => Configuracao.PastaAplicacao "\" "WebView2Loader\WebView2Loader-x64.dll"
    static CaminhoLoaderSource => Configuracao.PastaAplicacao "\" "vendor\WebView2Loader\WebView2Loader-x64.dll"
    static CaminhoLogIntegridade => Configuracao.PastaLogs "\" Configuracao.ArquivoLogIntegridade
    static ArquivoLogIntegridade => "integridade.txt"
    static LimiteHtmlWebViewBytes => 2097152
    static LimiteProfundidadeValorRecusado => 8
    static LimiteLogsRetidosPorMacro => 5
    static LimiteRelatoriosUnirRemessasRetidos => 5
    static LimiteUnidadesUtf16ValorRecusado => 256
    static TituloJanela => "Praxis"
    static LarguraJanela => 920
    static AlturaJanela => 640
    static LarguraMinimaJanela => 640
    static RaioCantosJanela => 10
    static CorFundoJanela => "0xD4D0C8"
    static TeclaPararMacro => "$F3"
    static CodigoSaidaSucesso => 0
    static CodigoSaidaFalhaPartida => 1
    static CodigoSaidaArgumentoInvalido => 2
    static CodigoSaidaFalhaIntegridade => 70
    static Idioma => "pt-BR"
    static EscalaOcr => 2
    static ImagemVariacao => 60
    static CodificacaoUtf8 => "UTF-8"
    static AusenciaEstavelMs => 200
    static TimeoutHandshakeMs => 60000
    static TimeoutControllerWebviewMs => 60000
    static PollHandshakeMs => 20
    static TimeoutModalEnvioMs => 200
    static VerificacaoControleMs => 500
    static TimeoutTelaMs => 180000
    static EstabilidadeTelaMs => 300
    static PollEsperaMs => 50
    static TimeoutControleMs => 60000
    static PollControleMs => 50
    static PollImagemMs => 50
    static AssentamentoTeclaMs => 50
    static BaixaClipboardPrimeiraLeituraMs => 100
    static BaixaClipboardSegundaLeituraMs => 200
    static BaixaBlocosGrid => 50
    static BaixaBlocosRepetidosSemContas => 25
    static BaixaBlocosSemNovoComContas => 2
    static DigitosProtocoloMin => 7
    static DigitosContaMin => 6
    static DigitosRemessaMin => 6
    static DigitosConvenioMin => 2
    static DigitosConvenioMax => 4
    static TextoBaixaSemRegistros => "Nenhuma conta encontrada para o protocolo."
    static TextoBaixaF10NaoAcionado => "Nenhuma conta nova para marcar; F10 não acionado."
    static TextoBaixaParadaAntecipada => "Grid encerrada após {quantidade} blocos iguais sem marcas; confira se restam contas."
    static TextoBaixaContagensProtocolo => "Marcadas: {marcadas}; já recebidas: {recebidas} (aprox.); devolvidas: {devolvidas} (aprox.)."
    static TextoBaixaConfirmacaoSalvamentoAusente => "Confirmação visual não observada em {timeout}s; o salvamento pode ter ocorrido."
    static TextoBaixaResumoMacro => "Baixa concluída para {quantidade} protocolo(s)."
    static TextoMvFechamentoSaida => "Não consegui acionar a saída da tela {tela}."
    static TextoMvFechamentoRetorno => "A tela {tela} não voltou ao estado anterior em {timeout}s."
    static TextoMvGradeAtivacao => "Não consegui ativar a janela para clicar na grid."
    static TextoMvGradeClique => "Falha ao enviar ControlClick para a célula: {erro}"
    static TextoMvImagemAusente => "Imagem não encontrada: {caminho}"
    static TextoMvImagemEsperaSemFoco => "A janela do MV deixou de estar ativa durante a espera da imagem."
    static TextoMvTelaNaoApareceu => "A tela {tela} não apareceu em {timeout} ms."
    static TextoMvTelaSumiu => "A tela {tela} sumiu antes de ficar pronta."
    static TextoMvTelaFocoRecusado => "A tela {tela} apareceu, mas o Windows recusou o foco. Hwnd: {hwnd}"
    static TextoMvTelaNaoEstabilizou => "A tela {tela} apareceu, mas não estabilizou em {estavel} ms. Hwnd: {hwnd}"
    static TextoMvModuloFechado => "O {modulo} não está aberto. Abra e autentique o {modulo} manualmente no MV2000i antes de iniciar."
    static TextoMvJanelaDeForaNaoFechou => "A janela {janela} não fechou depois de ficar na frente da tela."
    static TextoImpressaoAndamentoNaoApareceu => "A janela de andamento da impressão não apareceu em {timeout}s; a impressão pode ter ocorrido."
    static TextoImpressaoRotuloItem => "Impressão"
    static TextoEnvioContaAvisoRepetido => "A tela de envio continuou avisando depois do reenvio; a conta não entrou."
    static TextoEnvioDocumentoPendenteBaixado => "Documento pendente baixado antes do envio da conta."
    static TextoEnvioSetorDivergenteCorrigido => "Setor divergente corrigido e a conta reenviada com os setores trocados."
    static TextoEnvioProtocoloGerado => "Protocolo gerado com {quantidade} conta(s)."
    static TextoEnvioRemessaForaDaLista => "{quantidade} conta(s) não entraram no envio porque a remessa não foi informada."
    static TextoEnvioRemessaSemContas => "A remessa informada não tem conta no relatório; nada foi enviado para ela."
    static TextoEnvioResumoUmProtocolo => "Envio concluído: 1 protocolo gerado com {quantidade} conta(s)."
    static TextoEnvioResumoVariosProtocolos => "Envio concluído: {quantidade} protocolos gerados com {contas} conta(s)."
    static TextoEnvioResumoSemEnvio => "Nenhuma conta das remessas informadas foi enviada."
    static TextoFfcvRemessaMotivoJaInclusa => "a conta já consta nesta remessa"
    static TextoFfcvRemessaMotivoContaAberta => "a conta está com atendimento aberto"
    static TextoFfcvRemessaMotivoForaDoFiltro => "a conta está fora do filtro da remessa"
    static TextoFfcvRemessaMotivoOutraRemessa => "a conta está em outra remessa"
    static TextoFfcvRemessaMotivoRemessaConflitante => "a conta já consta nesta remessa ou em outra remessa"
    static TextoFfcvRemessaMotivoTipoDiferente => "a conta tem tipo diferente do tipo da remessa"
    static TextoRemessaContaInserida => "Conta {conta} inserida na remessa."
    static TextoRemessaContaRecusada => "Conta {conta} recusada pela tela: {motivo}."
    static TextoRemessaPoupada => "Remessa não fechada e sem XML: houve aviso ou conta que exige ação."
    static TextoRemessaJaFechadaAntesDaTentativa => "Remessa já estava fechada."
    static TextoRemessaFechada => "Remessa fechada; entrega {entrega}, vencimento {vencimento}."
    static TextoRemessaXmlGerado => "XML salvo em {caminho}."
    static TextoRemessaXmlRegerado => "XML regerado salvo em {caminho}."
    static TextoRemessaXmlErroMv => "Erro no MV; XML salvo em {caminho}."
    static TextoRemessaXmlErroMvRegerado => "Erro no MV; XML regerado salvo em {caminho}."
    static TextoRemessaXmlSemRegistros => "Consulta TISS sem registros; XML não gerado."
    static TextoRemessaXmlNaoCanceladoSemRegistros => "Remessa não estava fechada; XML não cancelado."
    static TextoRemessaProtocoloContaConvenioDiferente => "Conta {conta} do convênio {convenio} não segue para a remessa."
    static TextoRemessaProtocoloDevolvidaConta => "Conta {conta} devolvida; não segue para remessa."
    static TextoRemessaProtocoloResumoRemessa => "{quantidade} conta(s) do convênio {convenio}."
    static TextoRemessaProtocoloProtocoloSemContas => "Nenhuma conta a receber deste protocolo."
    static TextoRemessaProtocoloCompetenciaCriada => "A competência {competencia} não existia e foi criada. A remessa {informada} não foi usada; a remessa {nova} foi criada."
    static TextoRemessaProtocoloResumoMacro => "Remessa concluída para {quantidade} protocolo(s)."
    static TextoUnirRemessasRemessaSemContas => "A remessa informada não tem conta no relatório; nada foi desvinculado dela."
    static TextoUnirRemessasResumoRemessa => "{quantidade} conta(s) na remessa unida."
    static TextoUnirRemessasResumoMacro => "Remessa única montada a partir de {quantidade} remessa(s)."
    static TextoUnirRemessasResumoSemConta => "Nenhuma conta encontrada nas remessas informadas."
    static TextoFecharEXmlResumoMacro => "Fechamento e XML concluídos para {quantidade} remessa(s)."
    static EstadoOciosa => "ociosa"
    static EstadoRodando => "rodando"
    static EstadoParando => "parando"
    static EstadoParado => "parado"
    static EstadoErro => "erro"
    static CategoriaOk => "ok"
    static CategoriaOkComAvisos => "ok_com_avisos"
    static CategoriaErro => "erro"
    static CategoriaParado => "parado"
    static NivelRegistroDetalhe => "detalhe"
    static NivelRegistroEtapa => "etapa"
    static NivelRegistroAviso => "aviso"
    static NivelRegistroErro => "erro"
    static NivelItemInformativo => "informativo"
    static NivelItemAviso => "aviso"
    static NivelItemExigeAcao => "exige_acao"
    static TipoParametroNumeros => "numeros"
    static TipoParametroData => "date"
    static TipoParametroMes => "month"
    static TipoParametroSelect => "select"
    static TipoParametroCheckbox => "checkbox"
    static MensagemInterfacePronta => "interface_pronta"
    static MensagemExecutarMacro => "executar_macro"
    static MensagemPararMacro => "parar_macro"
    static MensagemArrastarJanela => "arrastar_janela"
    static MensagemMinimizarJanela => "minimizar_janela"
    static MensagemFecharJanela => "fechar_janela"
    static MensagemCatalogo => "catalogo"
    static MensagemEstado => "estado"
    static MensagemRegistro => "registro"
    static MensagemFim => "fim"
}
