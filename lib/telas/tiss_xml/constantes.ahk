; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Origem dos seletores: Window Spy em "Tela de Gerar XML\Fluxo tela de xml.txt"
; (2026-10-14). O comportamento de referencia esta em
; references\Praxis V2\scripts\remessa_protocolo.ahk (GerarXML), que nunca rodou
; no MV2000i. O numero da remessa e o nome do arquivo sao do macro que chama.

; A tela e um filho MDI do FFCV, entao o nome dela entra entre colchetes no
; titulo da raiz. O fluxo trabalha com a janela do modulo, que e a que o MV
; reusa entre telas.
TISS_TITULO := "Monitoração de Faturamento - TISS"
; Atalho medido e confirmado pelo operador na V2 (mv_session.ahk:67), que e o
; caminho do mesmo "fechar&gerarxml" citado no arquivo de fluxo. O Alt fica
; pressionado durante o caminho inteiro: soltar entre as teclas faz o mnemonico
; nao casar e a tela nao abre, sem erro visivel.
TISS_ATALHO := "{Alt down}lmm{Enter}{Alt up}"

TISS_CAMPO_REMESSA := "Edit4"
; Despite o nome, e o botao de F7 da tela: e ele que habilita a busca da
; remessa. Sem essa tela mostrar o texto de consulta, a remessa nao e buscada.
TISS_BOTAO_BUSCA := "ui60Viewcore_W3223"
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
TISS_BOTAO_VOLTAR := "Button7"
TISS_CAMPO_CAMINHO := "Edit1"
TISS_BOTAO_VISUALIZAR := "Button4"

; Rotulos do popup do MV, e nao ClassNN: o Window Spy do mesmo popup mostra
; Button1 e Button2 trocados entre si. O "&" do mnemonico e ignorado na
; comparacao, e a caixa tambem.
TISS_ROTULO_SUBSTITUIR := "&Sim"
TISS_ROTULO_NAO_ABRIR := "&Não"

; A tela embarcada pode levar de alguns segundos a minutos, bem mais que o
; prazo de tela do projeto. O valor e exclusivo desta tela, como
; FECHAMENTO_AUSENCIA_LOG_ERRO_MS.
TISS_TIMEOUT_TELA_XML_MS := 180000

; Tempo sem a imagem do painel antes de dar o Voltar por eficaz: a imagem
; some e volta no redraw, e absence no primeiro instante fecharia a tela antes
; da hora.
TISS_AUSENCIA_PAINEL_MS := 1000