; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Origem dos seletores: Window Spy e roteiro em
; "Tela FFCV\Para fluxo de ffcv.txt" (2026-10-14). O comportamento de
; referencia esta em references\Praxis V2\scripts\remessa_protocolo.ahk, o
; unico dos tres fluxos da V2 que rodou no MV2000i. Nenhum valor de execucao
; mora aqui: convenio, competencia, remessa, tipo, contas, impressao e as duas
; datas chegam do macro.

; Atalho validado no MV pela V2 (remessa_protocolo.ahk:747), que o descreve
; como "Lancamentos -> Manutencao de Remessa". O Alt fica pressionado durante
; as duas letras, como na Baixa e no fechamento de remessa: soltar entre as
; teclas faz o mnemonico nao casar e a tela nao abre, sem erro visivel.
FFCV_REMESSA_ATALHO := "{Alt down}lm{Enter}{Alt up}"

; A tela nao tem titulo proprio (Para fluxo de ffcv.txt:89), entao a chegada e
; por controle: "Button10 - &1 - Inserir Conta" so existe no menu da manutencao
; de remessa. A V2 nao serve aqui: MV_WIN_FFCV_REMESSA (mv_session.ahk:33) casa
; "MV2000i - Faturamento" fora dos colchetes, ou seja, a raiz do modulo, que ja
; existe antes de navegar, e a espera da V2 (remessa_protocolo.ahk:749) passava
; no primeiro instante.
FFCV_REMESSA_BOTAO_SENTINELA := "Button10"
FFCV_REMESSA_BOTAO_INSERIR_POPUP := "Button12"
FFCV_REMESSA_BOTAO_INSERIR_TEXTO := "&1 - Inserir Conta"
FFCV_REMESSA_IMG_AREA := [0, 643, 378, 659]
FFCV_REMESSA_EXCLUSAO_IMG_AREA := [13, 170, 362, 242]

; Botoes do menu da manutencao de remessa (Para fluxo de ffcv.txt:15-34).
FFCV_REMESSA_BOTAO_INSERIR := "Button10"
FFCV_REMESSA_BOTAO_DESVINCULAR := "Button9"
FFCV_REMESSA_BOTAO_CRIAR := "Button8"
FFCV_REMESSA_BOTAO_ABRIR := "Button4"
FFCV_REMESSA_BOTAO_ENTREGAR := "Button6"
FFCV_REMESSA_BOTAO_RELATORIO := "Button7"
FFCV_REMESSA_BOTAO_NOTA_FISCAL := "Button5"

FFCV_REMESSA_TECLA_CONSULTA := "ui60Viewcore_W3219"
FFCV_REMESSA_TECLA_EXECUTA := "ui60Viewcore_W3224"
FFCV_REMESSA_TECLA_PROXIMO_BLOCO := "ui60Viewcore_W3213"
FFCV_REMESSA_TECLA_BLOCO_ANTERIOR := "ui60Viewcore_W3214"
FFCV_REMESSA_TECLA_EXCLUIR := "ui60Viewcore_W3217"
FFCV_REMESSA_TECLA_NOVA_REMESSA := "ui60Viewcore_W3220"
FFCV_REMESSA_TECLA_SALVAR := "ui60Viewcore_W3221"
FFCV_REMESSA_BOTAO_FECHAR := "ui60Viewcore_W329"

FFCV_REMESSA_CAMPO_CONVENIO := "Edit1"
FFCV_REMESSA_CAMPO_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_DATA_SEM_COMPETENCIA := "Edit2"
FFCV_REMESSA_CAMPO_DATA_COM_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_TIPO_SEM_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_TIPO_COM_COMPETENCIA := "Edit4"
FFCV_REMESSA_CAMPO_CONTA_EXISTENTE_SEM_COMPETENCIA := "Edit2"
FFCV_REMESSA_CAMPO_CONTA_EXISTENTE_COM_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_CONTA_NOVA_SEM_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_CONTA_NOVA_COM_COMPETENCIA := "Edit4"

FFCV_REMESSA_TABS_COMPETENCIA := 2
FFCV_REMESSA_TABS_TIPO := 3

FFCV_REMESSA_COMBO_BARCODE := "ComboBox2"
FFCV_REMESSA_COMBO_TIPO := "ComboBox1"
FFCV_REMESSA_POPUP_CONFIRMAR := "Button2"
FFCV_REMESSA_POPUP_RETORNA := "Button1"
FFCV_REMESSA_COMBO_BARCODE_TEXTO := "3 OF 9 BARCODE"
FFCV_REMESSA_TIPO_CODIGO := Map("emergencia", "1", "internamento", "2", "ambulatorio", "3")
FFCV_REMESSA_TIPO_COMBO := Map("emergencia", "Ambulatorial", "internamento", "Hospitalar", "ambulatorio", "Ambulatorial")

FFCV_REMESSA_CELULA_REMESSA_X := 16
FFCV_REMESSA_CELULA_REMESSA_Y := 196

FFCV_REMESSA_AUSENCIA_POPUP_MS := 500
FFCV_REMESSA_ASSENTAMENTO_DROPDOWN_MS := 500

FFCV_REMESSA_DESVINCULAR_TETO := 100

FFCV_REMESSA_REENVIO_CAMPO_VAZIO := 1

FFCV_REMESSA_CONTA_PRONTO_MIN_MS := 180
FFCV_REMESSA_CONTA_ESTAVEL_MS := 100
FFCV_REMESSA_CONTA_CAMPO_VAZIO_MS := 100