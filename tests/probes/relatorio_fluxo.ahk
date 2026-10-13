#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\mv\constantes.ahk
#Include ..\..\lib\base\mv\esperas.ahk
#Include ..\..\lib\base\mv\janelas.ahk
#Include ..\..\lib\base\mv\modulos.ahk
#Include ..\..\lib\base\mv\controles.ahk
#Include ..\..\lib\telas\relatorio_personalizado\constantes.ahk
#Include ..\..\lib\telas\relatorio_personalizado\auxiliares.ahk
#Include ..\..\lib\telas\relatorio_personalizado\partes.ahk
#Include ..\..\lib\telas\relatorio_personalizado\fluxo.ahk

probe_marcador := A_Temp "\Praxis\relatorio_fluxo-" A_ScriptHwnd ".txt"
probe_csv := A_Temp "\Praxis\relatorio-fluxo-" A_ScriptHwnd ".csv"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    if (CaminhoRelatorioCsv("12345") != Configuracao.PastaTrabalho "\12345.csv")
        throw Error("Caminho do relatorio nao ficou na pasta de trabalho com extensao .csv")
    if (CaminhoRelatorioCsvParaSalvar(CaminhoRelatorioCsv("relatorio_teste"))
        != Configuracao.PastaTrabalho "\relatorio_teste")
        throw Error("Dialogo Salvar como deveria receber o caminho sem .csv final")
    if (CaminhoRelatorioCsv("relatorio 2026") != Configuracao.PastaTrabalho "\relatorio 2026.csv")
        throw Error("Nome com espaco deveria ser aceito")

    nomesRecusados := ["", "   ", "a/b", "a\b", "a:b", "a*b", "a?b", 'a"b', "a<b", "a>b"
        , "a|b", "con", "NUL", "com1", "lpt9", "relatorio.", "relatorio "]
    for nome in nomesRecusados {
        try {
            CaminhoRelatorioCsv(nome)
            throw Error("Nome recusado deveria ter falhado: " DescreverValorRecusado(nome))
        } catch ValueError as erro {
            if (erro.What != "CaminhoRelatorioCsv")
                throw Error("Nome recusado nao identificou CaminhoRelatorioCsv")
        }
    }
    try {
        CaminhoRelatorioCsv(42)
        throw Error("Nome nao textual deveria ter falhado")
    } catch ValueError as erro {
        if (erro.What != "CaminhoRelatorioCsv")
            throw Error("Nome nao textual nao identificou CaminhoRelatorioCsv")
        if InStr(erro.Message, "recebido: 42") = 0
            throw Error("Mensagem de nome recusado nao trouxe o valor recebido")
    }

    SelecaoRelatorioValida(3, "REL  ATENDIMENTOS REMESSA  AMB")
    downsRecusados := [0, -1, 2.5, "3"]
    for downs in downsRecusados {
        try {
            SelecaoRelatorioValida(downs, "rotulo")
            throw Error("Quantidade de Downs recusada deveria ter falhado: " DescreverValorRecusado(downs))
        } catch ValueError as erro {
            if (erro.What != "SelecaoRelatorioValida")
                throw Error("Quantidade de Downs recusada nao identificou SelecaoRelatorioValida")
        }
    }
    for rotulo in ["", "   "] {
        try {
            SelecaoRelatorioValida(3, rotulo)
            throw Error("Rotulo recusado deveria ter falhado")
        } catch ValueError as erro {
            if (erro.What != "SelecaoRelatorioValida")
                throw Error("Rotulo recusado nao identificou SelecaoRelatorioValida")
        }
    }
    TextoGeradorValido("12345")
    for texto in ["", "   "] {
        try {
            TextoGeradorValido(texto)
            throw Error("Texto do gerador recusado deveria ter falhado")
        } catch ValueError as erro {
            if (erro.What != "TextoGeradorValido")
                throw Error("Texto do gerador recusado nao identificou TextoGeradorValido")
        }
    }

    if (DataGravacaoCsv(probe_csv) != "")
    if (DataGravacaoCsv(probe_csv) != "")
        throw Error("Arquivo inexistente nao deveria ter data de gravacao")
    if (DataGravacaoCsvPrecisa(probe_csv) != "")
        throw Error("Arquivo inexistente nao deveria ter hora de escrita precisa")
    FileAppend("conteudo", probe_csv, "UTF-8")
    if (DataGravacaoCsv(probe_csv) == "" || DataGravacaoCsvPrecisa(probe_csv) == "")
        throw Error("Arquivo existente nao devolveu hora de escrita")
    if (StrLen(DataGravacaoCsvPrecisa(probe_csv)) != 19)
        throw Error("Hora de escrita precisa deveria sair em 19 digitos para ordenar como texto")
    dataAntes := DataGravacaoCsvPrecisa(probe_csv)
    if (GravacaoAtualizada(probe_csv, dataAntes))
        throw Error("Arquivo sem reescrita nao deveria contar como gravacao nova")
    ; O caso que separa as duas leituras: reescrever dentro do MESMO segundo.
    ; Com FileGetTime, que so devolve segundo, nenhuma tentativa passa; com a
    ; leitura de 100 ns, a primeira ja passa. O lafo existe para nao depender
    ; de o par de escritas cair no mesmo segundo por acaso.
    mesmoSegundo := false
    tentativas := 0
    while (tentativas < 80 && !mesmoSegundo) {
        tentativas += 1
        segundoAntes := FileGetTime(probe_csv, "M")
        dataAntes := DataGravacaoCsvPrecisa(probe_csv)
        FileAppend("conteudo numero " tentativas, probe_csv, "UTF-8")
        mesmoSegundo := FileGetTime(probe_csv, "M") = segundoAntes
            && GravacaoAtualizada(probe_csv, dataAntes)
    }
    if !mesmoSegundo
        throw Error("Reescrita dentro do mesmo segundo nao foi reconhecida apos " tentativas " tentativas")
    if !GravacaoAtualizada(probe_csv, "")
        throw Error("Arquivo novo (sem hora anterior) deveria contar como gravacao")
    if (GravacaoAtualizada(probe_csv, "9999999999999999999"))
        throw Error("Hora posterior nao deveria contar como gravacao")
    if (GravacaoAtualizada(A_Temp "\Praxis\nao-existe-" A_ScriptHwnd ".csv", ""))
        throw Error("Arquivo inexistente nunca conta como gravacao")
    FileDelete(probe_csv)

    ; Entrada com nome invalido aborta antes de qualquer tela do MV.
    try {
        GerarRelatorioPersonalizado(3, "rotulo", "12345", "a/b")
        throw Error("Nome invalido na entrada nao foi recusado")
    } catch ValueError as erro {
        if (erro.What != "CaminhoRelatorioCsv")
            throw Error("Nome invalido na entrada nao identificou CaminhoRelatorioCsv")
    }

    ; Modal com hwnd morto e a falha do ultimo passo: e o que acontece se o MV
    ; recria o modal e o fluxo tentar clicar no Sair com o id antigo.
    try {
        SairDoRelatorioPersonalizado("ahk_id " A_ScriptHwnd, "ahk_id " A_ScriptHwnd, "")
        throw Error("Sair com hwnd inexistente nao foi recusado")
    } catch ErroFatal as erro {
        if (erro.What != "SairDoRelatorioPersonalizado")
            throw Error("Falha do Sair nao veio de SairDoRelatorioPersonalizado")
    }

    ; Com entrada valida e sem FFCV aberto, a falha vem de GarantirModulo: o
    ; fluxo nao fabrica erro proprio quando o modulo nao existe.
    if WinExist(MV_JANELA_FFCV)
        throw Error("Ha FFCV aberto nesta maquina; o caso so vale sem ele")
    try {
        GerarRelatorioPersonalizado(3, "rotulo", "12345", "12345")
        throw Error("Fluxo aceitou rodar sem o FFCV aberto")
    } catch ErroFatal as erro {
        if (erro.What != "GarantirModulo")
            throw Error("Falha sem FFCV nao veio de GarantirModulo")
    }

    FileAppend("OK: validacao e gravacao do relatorio personizado`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: relatorio_fluxo")
ExitApp()

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: relatorio_fluxo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
