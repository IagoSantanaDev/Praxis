; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; O numero da remessa e o nome do arquivo sao do macro que chama.

; A tela e um filho MDI do FFCV, entao o nome dela entra entre colchetes no
; titulo da raiz. O fluxo trabalha com a janela do modulo, que e a que o MV
; reusa entre telas.
TISS_TITULO := "Monitoração de Faturamento - TISS"
TISS_MODAL_FATURAMENTO := "ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
; O Alt fica pressionado durante o caminho inteiro: soltar entre as teclas pode
; impedir o mnemonico e a tela nao abrir, sem erro visivel.
TISS_ATALHO := "{Alt down}lmm{Enter}{Alt up}"

TISS_CAMPO_REMESSA := "Edit4"
TISS_BOTAO_EXECUTAR := "ui60Viewcore_W3218"
TISS_BOTAO_FECHAR := "ui60Viewcore_W323"

; A escrita no campo da remessa vem depois de cinco Tab, como o roteiro manda.
; A contagem nao entra em configuracao porque so esta tela usa esses Tab.
TISS_TABS_CAMPO_REMESSA := 5

; "&1 Faturamento" abre a tela embarcada do XML dentro da propria TISS, e e
; Button7 nela. "Voltar" e Button7 na tela embarcada: mesmo ClassNN em duas
; telas diferentes, medidos em janelas diferentes, portanto nao sao o mesmo
; controle por construcao.
TISS_BOTAO_FATURAMENTO := "Button7"
TISS_CAMPO_CAMINHO := "Edit1"
TISS_BOTAO_VISUALIZAR_LOG := "Button2"
TISS_BOTAO_OK_FATURAMENTO := "Button2"
TISS_ROTULO_VISUALIZAR_XML := "Salvar_XML"

; Rotulos do popup do MV, e nao ClassNN: o Window Spy do mesmo popup mostra
; Button1 e Button2 trocados entre si. O "&" do mnemonico e ignorado na
; comparacao, e a caixa tambem.
TISS_ROTULO_SUBSTITUIR := "&Sim"
TISS_ROTULO_SIM_REGERAR := "&Sim"
TISS_ROTULO_NAO_ABRIR := "&Não"

TISS_MODAL_CANCELAR_TITULO := "Mensagem ao Usuário do MV 2000"
TISS_MODAL_CANCELAR_TITULO_SEM_ESPACO := "Mensagem ao Usuário do Mv2000"
TISS_MODAL_CANCELAR_TITULO_GENERICO := "Mensagem ao Usuário"
TISS_MODAL_CANCELAR_SELETOR_GENERICO := TISS_MODAL_CANCELAR_TITULO_GENERICO " ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
TISS_ROTULO_CANCELAR_XML := "&5 Cancelar"
TISS_ROTULO_CANCELAR_SIM := "&Sim"
TISS_BOTAO_CANCELAR_NAO := "Button1"
TISS_ROTULO_CANCELAR_NAO := "&Não"
