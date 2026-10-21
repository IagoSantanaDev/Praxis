; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
MV_JANELA_MOVDOC := "Movimentação ahk_exe ifrun60.EXE"
MV_JANELA_FFCV := "Faturamento ahk_exe ifrun60.EXE"
MV_MODAL_FORMS := "Forms ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
; O botão é acionado pelo rótulo, não por ClassNN: o Window Spy do mesmo popup
; mostra Button1 e Button2 trocados entre dumps, e ButtonN não é contrato no
; Forms. O rótulo é o que não muda, e a comparação ignora "&" e caixa.
MV_MODAL_BOTAO_OK := "OK"
; Modal de aviso ou erro do MV. É outra janela que MV_MODAL_FORMS: aquela casa
; pelo titulo "Forms", e este chega com o titulo proprio. O ahk_pid e o ahk_id
; do Window Spy ficam de fora de proposito: sao da sessao, nao da tela.
MV_MODAL_MENSAGEM := "Mensagem ao Usuário do MV 2000 ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
; Popup que o MV abre ao confirmar a entrega da remessa. Vai para a base pelo
; mesmo motivo do MV_MODAL_MENSAGEM: e janela do MV, e nao desta tela. O ahk_pid
; e o ahk_id do Window Spy ficam de fora de proposito: sao da sessao.
MV_MODAL_FECHAMENTO := "Sistema de Faturamento de Contas de Convênio ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
MV_CELULA_OFFSET_X := 15
MV_CELULA_OFFSET_Y := 8
; Faixa de status onde o MV escreve a consulta e a confirmacao, e a regiao que
; as tres telas que a mediram usam no ImageSearch. O retangulo vem do codigo
; AHK aprovado como referencia e nao foi medido nesta maquina: area fora dele e
; resolucao ou DPI de outra estacao continuam sem prova, e e por isso que as
; telas que nao mediram a posicao da imagem usam a area Client inteira em vez
; desta. Nao e alias: a decisao 1.8 proibe constante definida a partir de outra,
; e `MV_CELULA_OFFSET_*` ja e usada assim por `controles.ahk`.
MV_AREA_FAIXA_STATUS := [0, 643, 378, 659]