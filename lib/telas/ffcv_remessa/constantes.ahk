; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Nenhum valor de execucao mora aqui: convenio, competencia, remessa, tipo,
; contas, impressao e as duas datas chegam do macro.

; O Alt fica pressionado durante as duas letras: soltá-lo entre elas pode
; impedir o mnemonico sem erro visivel.
FFCV_REMESSA_ATALHO := "{Alt down}lm{Alt up}{Enter}"

; A tela nao tem titulo proprio, entao a chegada e por controle:
; "Button10 - &1 - Inserir Conta" so existe no menu da manutencao de remessa.
; A raiz "MV2000i - Faturamento" existe antes de navegar e nao
; confirma que a tela de manutencao abriu.
FFCV_REMESSA_BOTAO_SENTINELA := "Button10"
FFCV_REMESSA_BOTAO_INSERIR_POPUP := "Button12"
FFCV_REMESSA_BOTAO_INSERIR_TEXTO := "&1 - Inserir Conta"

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

; O formulario de fatura nova reaproveita o mesmo Edit3 em cada pergunta: o
; texto anterior e confirmado pelo Tab, e a pergunta seguinte aparece no
; rodape da mesma janela. Por isso o campo e um so, e nao um por passo.
FFCV_REMESSA_CAMPO_FATURA := "Edit3"

FFCV_REMESSA_TABS_COMPETENCIA := 2
FFCV_REMESSA_TABS_TIPO := 3
FFCV_REMESSA_TABS_INICIO_FATURA := 2
FFCV_REMESSA_TABS_FATURA := 1

FFCV_REMESSA_MESES := Map(
    "01", "JANEIRO", "02", "FEVEREIRO", "03", "MARÇO", "04", "ABRIL",
    "05", "MAIO", "06", "JUNHO", "07", "JULHO", "08", "AGOSTO",
    "09", "SETEMBRO", "10", "OUTUBRO", "11", "NOVEMBRO", "12", "DEZEMBRO")

FFCV_REMESSA_COMBO_BARCODE := "ComboBox2"
FFCV_REMESSA_COMBO_TIPO := "ComboBox1"
FFCV_REMESSA_POPUP_CONFIRMAR := "Button2"
FFCV_REMESSA_POPUP_RETORNA := "Button1"
FFCV_REMESSA_COMBO_BARCODE_TEXTO := "3 OF 9 BARCODE"
FFCV_REMESSA_TIPO_CODIGO := Map("emergencia", "1", "internamento", "2", "ambulatorio", "3")
FFCV_REMESSA_TIPO_COMBO := Map("emergencia", "Ambulatorial", "internamento", "Hospitalar", "ambulatorio", "Ambulatorial")

FFCV_REMESSA_CELULA_REMESSA_X := 16
FFCV_REMESSA_CELULA_REMESSA_Y := 196

; A remessa que nasce junto com a competencia nova e a unica da grade e cai na
; primeira linha; a remessa criada sobre uma competencia que ja existia fica na
; segunda. Mesma coluna, altura diferente.
FFCV_REMESSA_CELULA_REMESSA_NOVA_X := 16
FFCV_REMESSA_CELULA_REMESSA_NOVA_Y := 173

FFCV_REMESSA_CELULA_CONTA_X := 350
FFCV_REMESSA_CELULA_CONTA_Y := 154

FFCV_REMESSA_DESVINCULAR_TETO := 100

FFCV_REMESSA_REENVIO_CAMPO_VAZIO := 1

FFCV_REMESSA_CONTA_PRONTO_MIN_MS := 180
FFCV_REMESSA_CONTA_ESTAVEL_MS := 100
FFCV_REMESSA_CONTA_CAMPO_VAZIO_MS := 100