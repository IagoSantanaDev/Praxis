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
FFCV_REMESSA_ATALHO := "{Alt down}lm{Alt up}{Enter}"

; A tela nao tem titulo proprio (Para fluxo de ffcv.txt:89), entao a chegada e
; por controle: "Button10 - &1 - Inserir Conta" so existe no menu da manutencao
; de remessa. A V2 nao serve aqui: MV_WIN_FFCV_REMESSA (mv_session.ahk:33) casa
; "MV2000i - Faturamento" fora dos colchetes, ou seja, a raiz do modulo, que ja
; existe antes de navegar, e a espera da V2 (remessa_protocolo.ahk:749) passava
; no primeiro instante.
FFCV_REMESSA_BOTAO_SENTINELA := "Button10"

; Botoes do menu da manutencao de remessa (Para fluxo de ffcv.txt:15-34).
FFCV_REMESSA_BOTAO_INSERIR := "Button10"
FFCV_REMESSA_BOTAO_DESVINCULAR := "Button9"
FFCV_REMESSA_BOTAO_CRIAR := "Button8"
FFCV_REMESSA_BOTAO_ABRIR := "Button4"
FFCV_REMESSA_BOTAO_ENTREGAR := "Button6"
FFCV_REMESSA_BOTAO_RELATORIO := "Button7"
FFCV_REMESSA_BOTAO_NOTA_FISCAL := "Button5"

; Atalhos da tela. F7 habilita a consulta e o texto "Entre com uma consulta,
; pressione F8 para executar" e a prova; F8 executa. O mesmo par de ClassNN e o
; que a 1.34 mediu na tela de XML.
FFCV_REMESSA_TECLA_CONSULTA := "ui60Viewcore_W3223"
; O mesmo botao de lista de valores, no campo do numero da remessa. Os dois
; passos esperam a mesma imagem depois de clicar em cada um deles
; (Para fluxo de ffcv.txt:91 e :105), e a V2 validada fazia F7 -> digita a
; remessa -> F8 sem clicar em nada antes (remessa_protocolo.ahk:770-777).
FFCV_REMESSA_TECLA_CONSULTA_REMESSA := "ui60Viewcore_W3219"
FFCV_REMESSA_TECLA_EXECUTA := "ui60Viewcore_W3224"
FFCV_REMESSA_TECLA_PROXIMO_BLOCO := "ui60Viewcore_W3213"
; Bloco anterior e Del sao usados so pela desvinculacao: depois de desvincular
; todas as contas o fluxo volta ao bloco da remessa e apaga a remessa, que ficou
; vazia (Para fluxo de ffcv para desvincular.txt:99-101).
FFCV_REMESSA_TECLA_BLOCO_ANTERIOR := "ui60Viewcore_W3214"
FFCV_REMESSA_TECLA_EXCLUIR := "ui60Viewcore_W3217"
FFCV_REMESSA_TECLA_NOVA_REMESSA := "ui60Viewcore_W3220"
FFCV_REMESSA_TECLA_SALVAR := "ui60Viewcore_W3221"
FFCV_REMESSA_BOTAO_FECHAR := "ui60Viewcore_W329"

; Campos do cabecalho. O codigo do convenio e sempre Edit1 (Para fluxo de
; ffcv.txt:74-75).
FFCV_REMESSA_CAMPO_CONVENIO := "Edit1"

; A competencia e sempre Edit3, com ou sem competencia informada: e o mesmo
; campo nas duas situacoes (decisao de 2026-10-14). Ja a data de hoje da remessa
; nova e o tipo mudam de ClassNN conforme exista competencia
; (Para fluxo de ffcv.txt:113-118).
FFCV_REMESSA_CAMPO_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_DATA_SEM_COMPETENCIA := "Edit2"
FFCV_REMESSA_CAMPO_DATA_COM_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_TIPO_SEM_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_TIPO_COM_COMPETENCIA := "Edit4"

; O campo de conta do popup e a combinacao de dois estados: remessa existente
; ou criada nesta execucao, e com ou sem competencia
; (Para fluxo de ffcv.txt:141-144). Sao quatro ClassNN medidos em janelas
; diferentes, portanto nao sao o mesmo controle por construcao.
FFCV_REMESSA_CAMPO_CONTA_EXISTENTE_SEM_COMPETENCIA := "Edit2"
FFCV_REMESSA_CAMPO_CONTA_EXISTENTE_COM_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_CONTA_NOVA_SEM_COMPETENCIA := "Edit3"
FFCV_REMESSA_CAMPO_CONTA_NOVA_COM_COMPETENCIA := "Edit4"

; Navegacao por teclado entre os campos. O roteiro mede dois Tabs antes da
; competencia e tres antes do tipo (Para fluxo de ffcv.txt:93,115).
FFCV_REMESSA_TABS_COMPETENCIA := 2
FFCV_REMESSA_TABS_TIPO := 3

; Popup "Informacoes da Conta": e embarcado na tela do FFCV e nao tem janela
; propria (Para fluxo de ffcv.txt:37). A V2 confirmou o mesmo
; (remessa_protocolo.ahk:79-83).
FFCV_REMESSA_COMBO_BARCODE := "ComboBox2"
FFCV_REMESSA_COMBO_TIPO := "ComboBox1"
FFCV_REMESSA_POPUP_CONFIRMAR := "Button2"
FFCV_REMESSA_POPUP_RETORNA := "Button1"

; Texto das opcoes dos dois dropdowns. O barcode vai sempre para o mesmo valor
; (Para fluxo de ffcv.txt:39,138).
FFCV_REMESSA_COMBO_BARCODE_TEXTO := "3 OF 9 BARCODE"

; Tipo de conta. O valor semantico vem do macro; o codigo e o rotulo do combo
; sao detalhe desta tela. O codigo e o mesmo da V2 (remessa_protocolo.ahk:794-801)
; e o rotulo segue Para fluxo de ffcv.txt:42-43,139: ambulatorio e emergencia
; viram "Ambulatorial", internamento vira "Hospitalar".
FFCV_REMESSA_TIPO_CODIGO := Map("emergencia", "1", "internamento", "2", "ambulatorio", "3")
FFCV_REMESSA_TIPO_COMBO := Map("emergencia", "Ambulatorial", "internamento", "Hospitalar", "ambulatorio", "Ambulatorial")

; Celula com o numero da remessa recem criada, em coordenada de cliente. A V2
; lia esse valor com Ctrl+C depois do clique (remessa_protocolo.ahk:689) e a
; coordenada e bruta: o deslocamento de grid e o de MV_CELULA_OFFSET_X/Y, que
; LerCampoPorClique ja aplica.
FFCV_REMESSA_CELULA_REMESSA_X := 16
FFCV_REMESSA_CELULA_REMESSA_Y := 196

; O popup de conta fecha quando a imagem some e os controles somem. Ausencia no
; primeiro instante e redraw, entao so conta depois deste tempo sem nenhum dos
; dois, pelo mesmo motivo de FECHAMENTO_AUSENCIA_LOG_ERRO_MS e
; TISS_AUSENCIA_PAINEL_MS.
FFCV_REMESSA_AUSENCIA_POPUP_MS := 1000

; Teto de cliques em "&2-Desvincular Cta". O roteiro clica 100 vezes sem
; condicao (Para fluxo de ffcv para desvincular.txt:97); aqui o laço para
; quando a grade fica sem registro, e o numero vira o limite do erro — 100
; cliques que nao esvaziam a grade nao sao uma remessa grande, sao um clique
; que o MV nao aceitou.
FFCV_REMESSA_DESVINCULAR_TETO := 100

; "Campo Obrigatorio - Preencha o Campo Conta" significa que o Button2 foi
; clicado antes do texto chegar: nao e recusa do MV. O roteiro fecha o popup e
; reenvia a conta (Para fluxo de ffcv.txt:160), uma vez so.
FFCV_REMESSA_REENVIO_CAMPO_VAZIO := 1

; Espera do desfecho de cada conta. Os tres tempos sao da V2 validada
; (remessa_protocolo.ahk:120-123) e cada um segura um sinal diferente: o piso
; impede que o popup, que continua aberto logo apos o clique, seja lido como
; "aceitou" no primeiro instante; a estabilidade exige que o popup fique ali;
; o esvaziamento do campo e a prova de que o MV aceitou de fato.
FFCV_REMESSA_CONTA_PRONTO_MIN_MS := 180
FFCV_REMESSA_CONTA_ESTAVEL_MS := 100
FFCV_REMESSA_CONTA_CAMPO_VAZIO_MS := 100