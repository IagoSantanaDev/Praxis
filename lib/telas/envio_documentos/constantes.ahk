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

; Mesma area da tela Baixa: as duas telas leem a faixa do
; codigo de barras na mesma faixa do cliente. A area e a da base,
; MV_AREA_FAIXA_STATUS.

; Cantos Client do recorte em teste: (76,20)-(386,53). LerRegiaoOcr recebe
; origem e dimensões, não coordenadas do canto inferior direito.
ENVIO_OCR_X := 76
ENVIO_OCR_Y := 20
ENVIO_OCR_LARGURA := 310
ENVIO_OCR_ALTURA := 33
ENVIO_OCR_ESCALA := 2
ENVIO_OCR_ESCALA_CONFERENCIA := 2
; Terceira configuracao de leitura: mesma mensagem da principal, escala
; diferente. A diversidade e o que confirma: repetir a mesma escala concordaria
; no mesmo erro (medido em 2026-10-19, protocolo 3338055 perdido em escala 2).
ENVIO_OCR_ESCALA_ALTERNATIVA := 3
ENVIO_OCR_INTERVALO_CONFIRMACAO_MS := 150
ENVIO_OCR_COMPLEMENTAR_X := 61
ENVIO_OCR_COMPLEMENTAR_Y := 32
ENVIO_OCR_COMPLEMENTAR_LARGURA := 325
ENVIO_OCR_COMPLEMENTAR_ALTURA := 25
; No popup medido em 2026-10-19, escala 2 perdeu um digito do protocolo;
; escala 3 recuperou o numero, sem alterar a escala da leitura principal.
ENVIO_OCR_ESCALA_COMPLEMENTAR := 3
ENVIO_OCR_COMPLEMENTAR_MONOCROMATICO := 128
; Leituras do popup de erro. Duas convivendo ja era a regra; a terceira
; arbitra quando as duas divergem. Motivo medido: a captura vem vazia em
; cerca de 1 leitura em 400 e o motor perde digito em fonte pequena, e nenhum
; dos dois e falha do fluxo. Com dois, qualquer um dos dois mata o lote
; (fluxo.ahk:104). A terceira so corre quando ha divergencia.
ENVIO_OCR_LEITURAS := 3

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