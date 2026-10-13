; Copyright (c) 2026 Iago Santana Lima. Todos os direitos reservados.
; Origem dos seletores: Window Spy em "Para fluxo relatorio personalizado.txt".
; Nenhum nome de relatório mora aqui: o rótulo comparado e a quantidade de
; Downs chegam do macro, porque a ordem do relatório varia por estação.

RELATORIO_JANELA_MODAL := "Relatórios Personalizado ahk_class ui60Modal_W32 ahk_exe ifrun60.EXE"
RELATORIO_CAMPO_ROTULO := "Edit1"
RELATORIO_BOTAO_EXECUTAR := "Button2"
RELATORIO_BOTAO_SAIR := "Button1"
; Letra minúscula evita Shift: Alt+E, solta Alt e envia dois Enter.
RELATORIO_ALTALHO := "{Alt down}e{Alt up}{Enter}{Enter}"

RELATORIO_JANELA_GERADOR := "ahk_class TFPrincipal ahk_exe EXECUTASQL.exe"
RELATORIO_CAMPO_TEXTO := "TEdit1"
RELATORIO_BOTAO_GERAR := "TBitBtn2"

RELATORIO_JANELA_SALVAR := "Salvar como ahk_class #32770 ahk_exe EXECUTASQL.exe"
RELATORIO_CAMPO_CAMINHO := "Edit1"
RELATORIO_BOTAO_SALVAR := "Button2"

RELATORIO_JANELA_CONCLUSAO := "Information ahk_class TMessageForm ahk_exe EXECUTASQL.exe"
RELATORIO_BOTAO_OK := "TButton1"