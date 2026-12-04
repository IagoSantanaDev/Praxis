; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Nenhum valor de execucao mora aqui: as duas datas sao do macro que chama.

FECHAMENTO_TITULO := "Cadastro: Faturas e Remessas"
; A tela e um filho MDI do FFCV, entao a classe e a do child e o titulo entra
; entre colchetes no titulo da raiz. O fluxo trabalha com a janela do modulo,
; que e a que o MV reusa entre telas.
FECHAMENTO_JANELA := "Cadastro: Faturas e Remessas ahk_class ui60MDIroot_W32 ahk_exe ifrun60.EXE"
; Alt pressionado durante o caminho inteiro, como na Baixa: soltar entre as
; teclas faz o mnemonico nao casar e a tela nao abre, sem erro visivel.
FECHAMENTO_ATALHO := "{Alt down}l{e}{Alt up}"

FECHAMENTO_CAMPO_REMESSA_ABERTA := "Edit4"
FECHAMENTO_CAMPO_DATA := "Edit1"

; Antes de confirmar, Button3 e o checkbox. O MV recria os controles depois de
; Button10; no estado seguinte, Button3 e Atendimentos da Remessa.
FECHAMENTO_CHECK_SEM_FATURAS := "Button3"
FECHAMENTO_BOTAO_CONFIRMAR := "Button10"
; Aviso de ano divergente, que chega depois do Enter de uma data e antes de
; Button10. Neste estado o OK é Button1 (Window Spy de 2026-12-04).
FECHAMENTO_BOTAO_AVISO_ANO := "Button1"
FECHAMENTO_BOTAO_ATENDIMENTOS := "Button3"
FECHAMENTO_ROTULO_ATENDIMENTOS := "&4 - Atendimentos da Remessa"
FECHAMENTO_BOTAO_RETORNA := "Button1"
FECHAMENTO_BOTAO_FECHAR := "ui60Viewcore_W326"
