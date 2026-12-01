; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Nenhum valor de execucao mora aqui: os setores, o tipo e a quantidade de
; copias chegam do macro, que e quem conhece a operacao.

ENVIO_TITULO := "Protocolação de Envio de Documentos"
; Alt fica pressionado durante o caminho inteiro; soltar entre as letras pode
; impedir o mnemonico sem erro visivel.
ENVIO_ATALHO := "{Alt down}mpe{Alt up}"

; Setor Atual e Setor de Envio sao o mesmo controle da tela.
ENVIO_CAMPO_SETOR := "Edit1"
; Despite o nome, e checkbox: marca com ControlSetChecked, nao com clique.
ENVIO_CHECK_CODIGO_BARRAS := "Button2"
ENVIO_COMBO_TIPO := "ComboBox5"

ENVIO_BOTAO_EXCLUIR := "ui60Viewcore_W3211"
ENVIO_BOTAO_SALVAR := "ui60Viewcore_W3215"
ENVIO_BOTAO_FECHAR := "ui60Viewcore_W323"
ENVIO_BOTAO_IMPRIMIR := "Button3"

; Celula com o protocolo recem criado, em coordenada de cliente.
ENVIO_PROTOCOLO_X := 60
ENVIO_PROTOCOLO_Y := 115

ENVIO_OCR_INTERVALO_CONFIRMACAO_MS := 150
; Recorte Client da segunda linha, medido pelo usuario em 2026-11-04.
; Usa a ancora topo do ImageSearch: os cantos sao relativos ao Client do popup.
ENVIO_OCR_POPUP_ESQUERDA := 68
ENVIO_OCR_POPUP_TOPO := 35
ENVIO_OCR_POPUP_DIREITA := 351
ENVIO_OCR_POPUP_BASE := 78
; No popup medido em 2026-10-19, escala 2 perdeu um digito do protocolo;
; escala 3 recuperou o numero, sem alterar a escala da leitura principal.
ENVIO_OCR_ESCALA_COMPLEMENTAR := 3
; A triagem e a confirmacao de pendencia usam 128; setor usa 160 e, quando o 160
; nao confirma numero, 128.
ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR_PENDENCIA := 128
ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR := 160
; Em 2026-11-04 o 160 leu o setor 1016 e o 128 nao; em 2026-11-26 o 160 perdeu o
; setor 392 que o 128 leu. Nenhum limiar unico cobre os dois popups medidos.
ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO_SETOR_ALTERNATIVO := 128

; Tentativas de correção do popup de erro para a mesma conta. Sem teto, o laço
; de erro nunca termina: cada volta reenvia a conta e cria protocolo de verdade
; no MV. Estourando, o macro para com o nome da conta.
ENVIO_TENTATIVAS_CORRECAO := 3

; Texto das opcoes do combo, por tipo. O valor semantico vem do macro; o
; texto e detalhe desta tela. "Ambulatorial" veio do teste validado de
; dropdown; "Hospitalar" segue o roteiro e precisa ser conferido na primeira
; rodada no MV — se o MV mostrar outro texto, ControlChooseString recusa com
; erro nomeado e a correcao e uma linha aqui.
ENVIO_TIPO_ROTULOS := Map("ambulatorial", "A", "hospitalar", "H")