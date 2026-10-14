; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Origem dos seletores: Window Spy em "Tela de Fechar Remessa\Fluxo tela de
; fechar remessa.txt" (2026-10-14). O comportamento de referencia esta em
; references\Praxis V2\scripts\fechar&xml.ahk, que nunca rodou no MV2000i.
; Nenhum valor de execucao mora aqui: as duas datas sao do macro que chama.

FECHAMENTO_TITULO := "Cadastro: Faturas e Remessas"
; A tela e um filho MDI do FFCV, entao a classe e a do child e o titulo entra
; entre colchetes no titulo da raiz. O fluxo trabalha com a janela do modulo,
; que e a que o MV reusa entre telas.
FECHAMENTO_JANELA := "Cadastro: Faturas e Remessas ahk_class ui60MDIroot_W32 ahk_exe ifrun60.EXE"
; Alt pressionado durante o caminho inteiro, como na Baixa: soltar entre as
; teclas faz o mnemonico nao casar e a tela nao abre, sem erro visivel.
FECHAMENTO_ATALHO := "{Alt down}l{e}{Alt up}"

; O campo Remessa e o mesmo campo em dois estados da tela: Edit4 quando este
; fluxo abriu a tela e Edit5 quando outro fluxo abriu. Sao ClassNN medidos em
; janelas diferentes, portanto nao sao o mesmo controle por construcao.
FECHAMENTO_CAMPO_REMESSA_ABERTA := "Edit4"
FECHAMENTO_CAMPO_REMESSA_EXISTENTE := "Edit5"
FECHAMENTO_CAMPO_DATA := "Edit1"

; Apesar do nome, e checkbox: marca com ControlSetChecked, nao com clique.
FECHAMENTO_CHECK_SEM_FATURAS := "Button3"
FECHAMENTO_BOTAO_CONFIRMAR := "Button10"
FECHAMENTO_BOTAO_ATENDIMENTOS := "Button4"
FECHAMENTO_BOTAO_RETORNA := "Button1"
FECHAMENTO_BOTAO_FECHAR := "ui60Viewcore_W326"

; A imagem do log de erro fica na tela enquanto o MV ainda esta fechando a
; remessa, e some quando ele termina. Ausencia so conta como conclusao depois
; de FECHAMENTO_AUSENCIA_LOG_ERRO_MS sem ela, porque some e reaparece durante
; o redraw. O teto de voltas limita quantas vezes o fluxo reage.
FECHAMENTO_AUSENCIA_LOG_ERRO_MS := 1000
FECHAMENTO_VOLTAS_CONFIRMACAO := 5