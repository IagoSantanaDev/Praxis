; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Origem dos seletores: Window Spy em "Para fluxo relatorio personalizado.txt".
; Nenhum nome de relatório mora aqui: o rótulo comparado e a quantidade de
; Downs chegam do macro, porque a ordem do relatório varia por estação.

RELATORIO_JANELA_MODAL := "Relatórios Personalizado ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
RELATORIO_CAMPO_ROTULO := "Edit1"
RELATORIO_BOTAO_EXECUTAR := "Button2"
RELATORIO_BOTAO_SAIR := "Button1"
; "{Enter 2x}" repete a tecla: medido em AutoHotkey 2.0.30, o mesmo que
; "{Enter 2}" e que "{Enter}{Enter}" (duas quebras no controle de destino).
RELATORIO_ALTALHO := "{Alt up}E{Enter 2x}{Alt down}"

RELATORIO_JANELA_GERADOR := "TFPrincipal ahk_exe EXECUTASQL.exe"
RELATORIO_CAMPO_TEXTO := "TEdit1"
RELATORIO_BOTAO_GERAR := "TBitBtn2"

RELATORIO_JANELA_SALVAR := "Salvar como #32770 ahk_exe EXECUTASQL.exe"
RELATORIO_CAMPO_CAMINHO := "Edit1"
RELATORIO_BOTAO_SALVAR := "Button2"

RELATORIO_JANELA_CONCLUSAO := "Information ahk_class TMessageForm ahk_exe EXECUTASQL.exe"
RELATORIO_BOTAO_OK := "TButton1"