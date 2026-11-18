; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Lista explícita de includes do projeto, em ordem de camadas: dependência
; só para baixo. Este é o único arquivo do projeto que faz #Include.
;
; Os artefatos gerados vêm primeiro porque são fonte única de dados que muda
; entre source e executável (versão, UI embutida, allowlist de integridade).
; São opcionais no source, onde a versão ausente vira "versão desconhecida" na
; tela e a integridade pode ser ignorada. O build exige que existam antes de
; compilar.

; ─── Artefatos gerados ─────────────────────────────────────────────────────
#Include *i ..\build\generated\Praxis_Version.ahk
#Include *i ..\build\generated\Praxis_Ui.ahk
#Include *i ..\build\generated\Praxis_IntegrityManifest.ahk

; ─── vendor ───────────────────────────────────────────────────────────────
; WebView2.ahk traz ComVar e Promise por include próprio, com caminho irmão.
#Include ..\vendor\WebView2.ahk
#Include ..\vendor\JSON.ahk
#Include ..\vendor\OCR.ahk

; Configuracao gerada a partir de lib\base\configuracao.json.
#Include base\configuracao.ahk

; ─── base/execucao ────────────────────────────────────────────────────────
; Erros vem antes de utilitarios porque DecodificarBase64Utf8 lanca ErroFatal.
; O dono do estado vem antes do log porque o log lê o id da execução vigente.
#Include base\execucao\erros.ahk
#Include base\execucao\estado.ahk

; Utilitarios compartilhados. ValidarDatasFechamento (identificadores) e ocr.ahk
; usam DescreverValorRecusado: o #Include e textual, entao utilitarios precisa
; vir antes de quem o usa.
#Include base\utilitarios.ahk

; A mesma regra de id protege o manifesto e o nome do arquivo de log.
#Include base\execucao\identificadores.ahk

; ─── base/mv ──────────────────────────────────────────────────────────────
#Include base\mv\constantes.ahk
#Include base\mv\ocr\ocr.ahk

#Include base\execucao\registro.ahk
#Include base\execucao\resultados.ahk
#Include base\execucao\parada.ahk

#Include base\mv\esperas.ahk
#Include base\mv\janelas.ahk
#Include base\mv\modulos.ahk
#Include base\mv\controles.ahk
#Include base\mv\imagens.ahk
#Include base\mv\popups.ahk
#Include base\mv\captura.ahk

; ─── telas ───────────────────────────────────────────────────────────────
#Include telas\baixa_documentos\constantes.ahk
#Include telas\baixa_documentos\auxiliares.ahk
#Include telas\baixa_documentos\partes.ahk
#Include telas\baixa_documentos\fluxo.ahk
#Include telas\janela_impressao\constantes.ahk
#Include telas\janela_impressao\auxiliares.ahk
#Include telas\janela_impressao\partes.ahk
#Include telas\janela_impressao\fluxo.ahk
#Include telas\relatorio_personalizado\constantes.ahk
#Include telas\relatorio_personalizado\auxiliares.ahk
#Include telas\relatorio_personalizado\partes.ahk
#Include telas\relatorio_personalizado\fluxo.ahk
#Include telas\envio_documentos\constantes.ahk
#Include telas\envio_documentos\auxiliares.ahk
#Include telas\envio_documentos\partes.ahk
#Include telas\envio_documentos\fluxo.ahk
#Include telas\fechar_remessa\constantes.ahk
#Include telas\fechar_remessa\auxiliares.ahk
#Include telas\fechar_remessa\partes.ahk
#Include telas\fechar_remessa\fluxo.ahk
#Include telas\tiss_xml\constantes.ahk
#Include telas\tiss_xml\auxiliares.ahk
#Include telas\tiss_xml\partes.ahk
#Include telas\tiss_xml\fluxo.ahk
#Include telas\ffcv_remessa\constantes.ahk
#Include telas\ffcv_remessa\auxiliares.ahk
#Include telas\ffcv_remessa\partes.ahk
#Include telas\ffcv_remessa\fluxo.ahk
#Include telas\imprimir_relatorio\constantes.ahk
#Include telas\imprimir_relatorio\partes.ahk
#Include telas\imprimir_relatorio\fluxo.ahk

; ─── macros ──────────────────────────────────────────────────────────────
#Include macros\relatorios_ffcv.ahk
#Include macros\parametros_manifesto.ahk
#Include macros\regras_ffcv.ahk
#Include macros\eventos_impressao.ahk
#Include macros\baixa_documentos\macro.ahk
#Include macros\baixa_documentos\manifesto.ahk
#Include macros\protocolacao_documentos\regras.ahk
#Include macros\protocolacao_documentos\macro.ahk
#Include macros\protocolacao_documentos\manifesto.ahk
#include macros\remessa_protocolo\regras.ahk
#include macros\remessa_protocolo\macro.ahk
#include macros\remessa_protocolo\manifesto.ahk
#include macros\unir_remessas\regras.ahk
#include macros\unir_remessas\macro.ahk
#include macros\unir_remessas\manifesto.ahk
#include macros\fechar_e_xml\regras.ahk
#include macros\fechar_e_xml\macro.ahk
#include macros\fechar_e_xml\manifesto.ahk
#include macros\cancelar_abrir_remessa\macro.ahk
#include macros\cancelar_abrir_remessa\manifesto.ahk
#include macros\imprimir_relatorio_remessa\macro.ahk
#include macros\imprimir_relatorio_remessa\manifesto.ahk

; ─── infra ────────────────────────────────────────────────────────────────
; Única camada que conhece os macros e a ponte. A partida fica por último:
; é ela que executa a ordem de partida do Anexo D.
#Include infra\validacao_catalogo.ahk
#Include infra\catalogo.ahk
#Include infra\integridade.ahk
#Include infra\janela_ui.ahk
#Include infra\encerramento.ahk
#Include infra\erros.ahk
#Include infra\execucao_macro.ahk
#Include infra\mensagens_ui.ahk
#Include infra\contrato_ui.ahk
#Include infra\aplicacao_ui.ahk
#Include infra\recepcao_ui.ahk
#Include infra\ponte_ui.ahk
#Include infra\partida.ahk
