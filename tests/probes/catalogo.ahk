#Requires AutoHotkey v2.0
#SingleInstance Force

#Include ajudantes.ahk
#Include ..\..\lib\base\configuracao.ahk
#Include ..\..\lib\base\execucao\erros.ahk
#Include ..\..\lib\base\execucao\estado.ahk
#Include ..\..\lib\base\execucao\identificadores.ahk
#Include ..\..\lib\base\execucao\parada.ahk
#Include ..\..\lib\base\execucao\registro.ahk
#Include ..\..\lib\base\utilitarios.ahk
#Include ..\..\lib\infra\validacao_catalogo.ahk
#Include ..\..\vendor\JSON.ahk
#Include ..\..\lib\infra\catalogo.ahk

probe_entrada_chamadas := 0
probe_marcador := A_Temp "\Praxis\catalogo-" A_ScriptHwnd ".txt"
OnError(RegistrarFalhaProbe)
DirCreate(A_Temp "\Praxis")

try {
    vazio := MontarCatalogo()
    if !(vazio is Map) || vazio.Count != 0
        throw Error("Catalogo sem manifestos nao comecou vazio")
    if (CatalogoParaUI(vazio).Length != 0)
        throw Error("Catalogo vazio enviou macros para UI")

    manifesto := CriarManifestoProbe()
    catalogo := MontarCatalogo([manifesto])
    if (catalogo.Count != 1 || !catalogo.Has("macro_teste"))
        throw Error("Manifesto valido nao entrou no catalogo por id")
    manifestoIdInvalido := CriarManifestoProbe()
    manifestoIdInvalido["id"] := "../fora"
    EsperarValueError(() => MontarCatalogo([manifestoIdInvalido]), "id de macro fora do formato")

    macrosUI := CatalogoParaUI(catalogo)
    if (macrosUI.Length != 1 || macrosUI[1]["id"] != "macro_teste")
        throw Error("Catalogo publico nao preservou macro valido")
    if macrosUI[1].Has("entrada") || macrosUI[1].Has("interno")
        throw Error("Catalogo publico expoe campo interno do manifesto")
    if macrosUI[1]["parametros"][1].Has("interno")
        throw Error("Catalogo publico expoe campo interno do parametro")
    if macrosUI[1].Has("cabecalho")
        throw Error("Catalogo publico inventou cabecalho para manifesto sem registro")

    manifestoComRegistro := CriarManifestoProbe()
    manifestoComRegistro["registro"] := Map("cabeçalho", "Cabecalho proprio")
    catalogoComRegistro := MontarCatalogo([manifestoComRegistro])
    macrosUIComRegistro := CatalogoParaUI(catalogoComRegistro)
    if macrosUIComRegistro[1].Has("registro")
        throw Error("Catalogo publico expoe metadado de registro")
    if (!macrosUIComRegistro[1].Has("cabecalho") || macrosUIComRegistro[1]["cabecalho"] != "Cabecalho proprio")
        throw Error("Catalogo publico nao enviou o cabecalho do manifesto")
    ; Registro sem cabecalho: o metadado existe, mas nao ha texto a enviar.
    manifestoRegistroSemCabecalho := CriarManifestoProbe()
    manifestoRegistroSemCabecalho["registro"] := Map()
    if CatalogoParaUI(MontarCatalogo([manifestoRegistroSemCabecalho]))[1].Has("cabecalho")
        throw Error("Catalogo publico inventou cabecalho para registro sem cabecalho")
    EsperarValueError(() => MontarCatalogo([CriarManifestoComRegistro("texto")]), "registro fora de Map")
    EsperarValueError(() => MontarCatalogo([CriarManifestoComRegistro(Map("cabeçalho", ""))]), "cabecalho vazio")
    EsperarValueError(() => MontarCatalogo([CriarManifestoComRegistro(Map("cabeçalho", "   "))]), "cabecalho em branco")
    EsperarValueError(() => MontarCatalogo([CriarManifestoComRegistro(Map("cabeçalho", 7))]), "cabecalho fora de texto")
    EsperarValueError(() => MontarCatalogo([CriarManifestoComRegistro(Map("cabeçalho", "linha 1`nlinha 2"))]), "cabecalho com LF")
    EsperarValueError(() => MontarCatalogo([CriarManifestoComRegistro(Map("cabeçalho", "linha 1`rlinha 2"))]), "cabecalho com CR")
    if (MontarCatalogo([CriarManifestoComRegistro(Map())]).Count != 1)
        throw Error("Registro sem cabecalho nao usou o caminho opcional")

    opcionaisAusentes := Map("numeros", "12345, 67890", "opcao", "primeiro")
    if !ValidarParametrosMacro(manifesto, opcionaisAusentes)
        throw Error("Parametros opcionais ausentes foram recusados")

    ; Formas aceitas por `numeros`: a lista, um número só, e o espaço em volta
    ; que as dicas da interface prometem (`Ex: 12345, 67890`).
    for forma in ["12345", "12345,67890", "12345, 67890", "12345 , 67890", "  34  "] {
        if !ValidarParametrosMacro(manifesto, Map("numeros", forma, "opcao", "primeiro"))
            throw Error("Lista de numeros recusou forma valida: " forma)
    }
    for forma in ["12345,", ",12345", "12345,,67890", "12345, , 67890"] {
        if !ValidarParametrosMacro(manifesto, Map("numeros", forma, "opcao", "primeiro"))
            throw Error("Lista de numeros recusou segmento vazio: " forma)
    }
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", ", , ", "opcao", "primeiro")), "lista sem numeros validos")

    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("opcao", "primeiro")), "campo obrigatorio ausente")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "   ", "opcao", "primeiro")), "campo obrigatorio vazio")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "12345", "opcao", "primeiro", "extra", "x")), "chave extra")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "12345", "opcao", "terceiro")), "opcao select desconhecida")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "12345", "opcao", "primeiro", "marcar", "")), "checkbox vazio")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "12345", "opcao", "primeiro", "marcar", "yes")), "checkbox fora de true/false")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "12345", "opcao", "primeiro", "data", "29/02/2024")), "data fora de ISO")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "12345", "opcao", "primeiro", "data", "2023-02-29")), "data de calendario invalida")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "abc", "opcao", "primeiro")), "lista com letras")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "12345;67890", "opcao", "primeiro")), "lista com ponto e virgula")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "-125", "opcao", "primeiro")), "numero com sinal")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "1.5", "opcao", "primeiro")), "numero com ponto decimal")
    EsperarValueError(() => ValidarParametrosMacro(manifesto, Map("numeros", "12 345", "opcao", "primeiro")), "numero com espaco no meio")
    EsperarValueError(() => MontarCatalogo([manifesto, CriarManifestoProbe()]), "id de macro duplicado")
    EsperarValueError(() => MontarCatalogo([CriarManifestoProbe(Map(
        "id", "macro_invalido",
        "nome", "Invalido",
        "categoria", "Teste",
        "descricao", "Manifesto invalido",
        "entrada", EntradaProbe,
        "parametros", [Map("id", "tipo", "rotulo", "Rotulo", "obrigatorio", false, "tipo", "email")]
    ))]), "tipo de campo nao suportado")
    EsperarValueError(() => MontarCatalogo([CriarManifestoProbe(Map(
        "id", "macro_select_invalido",
        "nome", "Select invalido",
        "categoria", "Teste",
        "descricao", "Select sem opcoes",
        "entrada", EntradaProbe,
        "parametros", [Map("id", "escolha", "rotulo", "Escolha", "obrigatorio", false, "tipo", "select")]
    ))]), "select sem opcoes")
    EsperarValueError(() => MontarCatalogo([CriarManifestoProbe(Map(
        "id", "macro_select_opcoes_invalidas",
        "nome", "Select com opcoes invalidas",
        "categoria", "Teste",
        "descricao", "Select com opcoes que nao sao Array",
        "entrada", EntradaProbe,
        "parametros", [Map("id", "escolha", "rotulo", "Escolha", "obrigatorio", false, "tipo", "select", "opcoes", "primeiro")]
    ))]), "select com opcoes fora de Array")
    EsperarValueError(() => MontarCatalogo([CriarManifestoProbe(Map(
        "id", "macro_checkbox_invalido",
        "nome", "Checkbox invalido",
        "categoria", "Teste",
        "descricao", "Checkbox obrigatorio",
        "entrada", EntradaProbe,
        "parametros", [Map("id", "marcar", "rotulo", "Marcar", "obrigatorio", true, "tipo", "checkbox")]
    ))]), "checkbox obrigatorio")

    for valor in [0, 1]
        ValidarPadraoProbe(Configuracao.TipoParametroCheckbox, valor)
    ValidarPadraoProbe(Configuracao.TipoParametroNumeros, "12345, 67890")
    ValidarPadraoProbe(Configuracao.TipoParametroNumeros, "")
    ValidarPadraoProbe(Configuracao.TipoParametroData, "2024-02-29")
    ValidarPadraoProbe(Configuracao.TipoParametroData, "")
    ValidarPadraoProbe(Configuracao.TipoParametroSelect, "fora das opcoes")
    ValidarPadraoProbe(Configuracao.TipoParametroSelect, "")
    EsperarValueError(() => ValidarPadraoProbe(Configuracao.TipoParametroCheckbox, "0"), "checkbox padrao textual")
    EsperarValueError(() => ValidarPadraoProbe(Configuracao.TipoParametroCheckbox, 2), "checkbox padrao fora de 0/1")
    EsperarValueError(() => ValidarPadraoProbe(Configuracao.TipoParametroNumeros, 12345), "padrao numeros nao textual")
    EsperarValueError(() => ValidarPadraoProbe(Configuracao.TipoParametroNumeros, "abc"), "padrao numeros invalido")
    EsperarValueError(() => ValidarPadraoProbe(Configuracao.TipoParametroData, 20240229), "padrao date nao textual")
    EsperarValueError(() => ValidarPadraoProbe(Configuracao.TipoParametroData, "2023-02-29"), "padrao date invalido")
    EsperarValueError(() => ValidarPadraoProbe(Configuracao.TipoParametroSelect, 1), "padrao select nao textual")

    manifestoParametroDuplicado := CriarManifestoProbe()
    manifestoParametroDuplicado["parametros"] := [
        Map("id", "duplicado", "rotulo", "Primeiro", "obrigatorio", false, "tipo", "numeros"),
        Map("id", "duplicado", "rotulo", "Segundo", "obrigatorio", false, "tipo", "date")
    ]
    EsperarValueError(() => MontarCatalogo([manifestoParametroDuplicado]), "id de parametro duplicado no catalogo")
    EsperarValueError(
        () => ValidarParametrosMacro(manifestoParametroDuplicado, Map("duplicado", "12345")),
        "id de parametro duplicado no despacho"
    )
    EsperarValueError(
        () => CatalogoParaUI(Map(manifestoParametroDuplicado["id"], manifestoParametroDuplicado)),
        "id de parametro duplicado na projecao para UI"
    )

    ; Dependencia de checkbox: o campo dependente so pode apontar para um
    ; checkbox do mesmo manifesto, e nunca pode ser obrigatorio.
    manifestoDependencia := CriarManifestoProbe()
    manifestoDependencia["parametros"] := [
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox", "padrao", 1),
        Map("id", "copias", "rotulo", "Copias", "obrigatorio", false, "tipo", "numeros"
)
    ]
    ValidarManifestoMacro(manifestoDependencia)
    MontarCatalogo([manifestoDependencia])

    manifestoDependenciaDesconhecida := CriarManifestoProbe()
    manifestoDependenciaDesconhecida["parametros"] := [
        Map("id", "copias", "rotulo", "Copias", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_marcado", "imprimir")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoDependenciaDesconhecida)
        , "dependencia aponta para campo inexistente")

    manifestoDependenciaNaoCheckbox := CriarManifestoProbe()
    manifestoDependenciaNaoCheckbox["parametros"] := [
        Map("id", "setor", "rotulo", "Setor", "obrigatorio", false, "tipo", "numeros"),
        Map("id", "copias", "rotulo", "Copias", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_marcado", "setor")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoDependenciaNaoCheckbox)
        , "dependencia aponta para campo que nao e checkbox")

    manifestoDependenciaPropria := CriarManifestoProbe()
    manifestoDependenciaPropria["parametros"] := [
        Map("id", "marcar", "rotulo", "Marcar", "obrigatorio", false, "tipo", "checkbox"
            , "so_quando_marcado", "marcar")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoDependenciaPropria)
        , "dependencia aponta para o proprio campo")

    manifestoDependenciaObrigatoria := CriarManifestoProbe()
    manifestoDependenciaObrigatoria["parametros"] := [
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "copias", "rotulo", "Copias", "obrigatorio", true, "tipo", "numeros"
            , "so_quando_marcado", "imprimir")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoDependenciaObrigatoria)
        , "parametro obrigatorio nao pode depender de outro campo")

    manifestoMesmaLinhaInvalida := CriarManifestoProbe()
    manifestoMesmaLinhaInvalida["parametros"] := [
        Map("id", "setor", "rotulo", "Setor", "obrigatorio", false, "tipo", "numeros", "mesma_linha", 2)
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoMesmaLinhaInvalida)
        , "chave mesma_linha deve ser 0 ou 1")
    manifestoDependenciaVazia := CriarManifestoProbe()
    manifestoDependenciaVazia["parametros"] := [
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "copias", "rotulo", "Copias", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_marcado", "")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoDependenciaVazia)
        , "dependencia deve ser texto nao vazio")

    ; Relacao por valor: o campo segue o valor de um select. As quatro recusas
    ; sao as que a tela tambem faz — se um lado aceitar o que o outro recusa, a
    ; divergencia so aparece em execucao.
    manifestoValorValido := CriarManifestoProbe()
    manifestoValorValido["parametros"] := [
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", true, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Hospitalar"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_valor", "tipo:Hospitalar"
            , "obrigatorio_quando_valor", "tipo:Hospitalar")
    ]
    ValidarManifestoMacro(manifestoValorValido)

    manifestoValorFormato := CriarManifestoProbe()
    manifestoValorFormato["parametros"] := [
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", true, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Hospitalar"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_valor", "Hospitalar")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoValorFormato)
        , "relacao por valor deve ser texto no formato id:valor")

    manifestoValorSemCampo := CriarManifestoProbe()
    manifestoValorSemCampo["parametros"] := [
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", true, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Hospitalar"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_valor", ":Hospitalar")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoValorSemCampo)
        , "relacao por valor nao nomeia o campo governante")

    manifestoValorSemValor := CriarManifestoProbe()
    manifestoValorSemValor["parametros"] := [
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", true, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Hospitalar"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "obrigatorio_quando_valor", "tipo:")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoValorSemValor)
        , "relacao por valor nao nomeia o valor comparado")

    manifestoValorDesconhecido := CriarManifestoProbe()
    manifestoValorDesconhecido["parametros"] := [
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", true, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Hospitalar"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_valor", "outro:Hospitalar")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoValorDesconhecido)
        , "relacao por valor aponta para campo inexistente")

    manifestoValorProprio := CriarManifestoProbe()
    manifestoValorProprio["parametros"] := [
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", true, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Hospitalar"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_valor", "convenio:Hospitalar")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoValorProprio)
        , "relacao por valor aponta para o proprio campo")

    manifestoValorNaoSelect := CriarManifestoProbe()
    manifestoValorNaoSelect["parametros"] := [
        Map("id", "setor", "rotulo", "Setor", "obrigatorio", true, "tipo", "numeros"),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_valor", "setor:930")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoValorNaoSelect)
        , "relacao por valor so pode apontar para um select")

    manifestoValorOpcaoInexistente := CriarManifestoProbe()
    manifestoValorOpcaoInexistente["parametros"] := [
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", true, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Hospitalar"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "obrigatorio_quando_valor", "tipo:Internado")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoValorOpcaoInexistente)
        , "relacao por valor usa valor que nao e opcao do select")

    manifestoValorObrigatorio := CriarManifestoProbe()
    manifestoValorObrigatorio["parametros"] := [
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", true, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Hospitalar"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", true, "tipo", "numeros"
            , "so_quando_valor", "tipo:Hospitalar")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoValorObrigatorio)
        , "parametro obrigatorio nao pode depender do valor de outro campo")

    ; As tres relacoes novas seguem a mesma regra de forma e de destino, e cada
    ; uma tem de recusar sozinha: um id que aponta para lugar nenhum e um id que
    ; aponta para o proprio campo viram campo que nunca desliga e nunca exige,
    ; que e falha silenciosa.
    manifestoRelacoes := CriarManifestoProbe()
    manifestoRelacoes["parametros"] := [
        Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date"
            , "exige_quando", ["vencimento"]),
        Map("id", "vencimento", "rotulo", "Vencimento", "obrigatorio", false, "tipo", "date"
            , "exige_quando", ["entrega"]),
        Map("id", "copias", "rotulo", "Copias", "obrigatorio", false, "tipo", "numeros"
            , "desligado_quando", ["entrega", "vencimento"]),
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "ligado_quando", ["marcar"]),
        Map("id", "marcar", "rotulo", "Marcar", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "tipo", "rotulo", "Tipo", "obrigatorio", false, "tipo", "select"
            , "opcoes", ["Ambulatorial", "Internamento"]),
        Map("id", "convenio", "rotulo", "Convenio", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_valor", "tipo:Internamento"
            , "obrigatorio_quando_valor", "tipo:Internamento"),
        Map("id", "quantidade", "rotulo", "Quantidade", "obrigatorio", false, "tipo", "numeros"
            , "so_quando_marcado", "marcar")
    ]
    ValidarManifestoMacro(manifestoRelacoes)
    MontarCatalogo([manifestoRelacoes])

    ; Toda chave de relacao declarada no manifesto tem de chegar a tela: a tela
    ; nao conhece campo de macro pelo nome, ela so le a regra. Uma regra que
    ; fica no manifesto e nao viaja vira campo que nunca desliga, em silencio.
    ; O harness da interface nao pega esse desvio, porque o manifesto dele e
    ; sintetico e ja vem com a regra dentro.
    parametrosCatalogo := CatalogoParaUI(MontarCatalogo([manifestoRelacoes]))[1]["parametros"]
    Loop manifestoRelacoes["parametros"].Length {
        original := manifestoRelacoes["parametros"][A_Index]
        projetado := parametrosCatalogo[A_Index]
        for chave in ["so_quando_marcado", "exige_quando", "desligado_quando"
            , "ligado_quando", "so_quando_valor", "obrigatorio_quando_valor"] {
            if !original.Has(chave)
                continue
            if !projetado.Has(chave)
                throw Error("Catalogo publico nao enviou a chave " chave
                    " do parametro " original["id"] " para a interface")
            if (projetado[chave] is Array) {
                if (projetado[chave].Length != original[chave].Length)
                    throw Error("Catalogo publico mandou a chave " chave " do parametro "
                        original["id"] " com outro tamanho")
            } else if (projetado[chave] != original[chave]) {
                throw Error("Catalogo publico mandou a chave " chave " do parametro "
                    original["id"] " com outro valor")
            }
        }
    }

    manifestoExigeDesconhecida := CriarManifestoProbe()
    manifestoExigeDesconhecida["parametros"] := [
        Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date"
            , "exige_quando", ["vencimento"])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoExigeDesconhecida)
        , "exige_quando aponta para campo inexistente")

    manifestoDesligadoProprio := CriarManifestoProbe()
    manifestoDesligadoProprio["parametros"] := [
        Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date"
            , "desligado_quando", ["entrega"])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoDesligadoProprio)
        , "desligado_quando aponta para ele mesmo")

    manifestoDesligadoNaoLista := CriarManifestoProbe()
    manifestoDesligadoNaoLista["parametros"] := [
        Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date"
            , "desligado_quando", "vencimento")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoDesligadoNaoLista)
        , "desligado_quando do parametro deve ser lista nao vazia de ids")

    manifestoExigeListaVazia := CriarManifestoProbe()
    manifestoExigeListaVazia["parametros"] := [
        Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date"
            , "exige_quando", [])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoExigeListaVazia)
        , "exige_quando do parametro deve ser lista nao vazia de ids")

    manifestoExigeIdNaoTexto := CriarManifestoProbe()
    manifestoExigeIdNaoTexto["parametros"] := [
        Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date"
            , "exige_quando", [7])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoExigeIdNaoTexto)
        , "exige_quando do parametro so aceita ids em texto")

    ; O regente pode ser de qualquer tipo: data tambem marca e trava o checkbox.
    manifestoLigadoRegenteData := CriarManifestoProbe()
    manifestoLigadoRegenteData["parametros"] := [
        Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date"),
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "ligado_quando", ["entrega"])
    ]
    ValidarManifestoMacro(manifestoLigadoRegenteData)

    manifestoLigadoEmCampoDeTexto := CriarManifestoProbe()
    manifestoLigadoEmCampoDeTexto["parametros"] := [
        Map("id", "marcar", "rotulo", "Marcar", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "copias", "rotulo", "Copias", "obrigatorio", false, "tipo", "numeros"
            , "ligado_quando", ["marcar"])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoLigadoEmCampoDeTexto)
        , "ligado_quando so pode existir em um checkbox")

    manifestoLigadoVazio := CriarManifestoProbe()
    manifestoLigadoVazio["parametros"] := [
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "ligado_quando", [])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoLigadoVazio)
        , "ligado_quando do parametro deve ser lista nao vazia de ids")

    manifestoLigadoTexto := CriarManifestoProbe()
    manifestoLigadoTexto["parametros"] := [
        Map("id", "marcar", "rotulo", "Marcar", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "ligado_quando", "marcar")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoLigadoTexto)
        , "ligado_quando do parametro deve ser lista nao vazia de ids")

    manifestoLigadoIdNaoTexto := CriarManifestoProbe()
    manifestoLigadoIdNaoTexto["parametros"] := [
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "ligado_quando", [7])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoLigadoIdNaoTexto)
        , "ligado_quando do parametro so aceita ids em texto")

    manifestoLigadoInexistente := CriarManifestoProbe()
    manifestoLigadoInexistente["parametros"] := [
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "ligado_quando", ["marcar"])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoLigadoInexistente)
        , "ligado_quando aponta para campo inexistente")

    manifestoLigadoProprio := CriarManifestoProbe()
    manifestoLigadoProprio["parametros"] := [
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "ligado_quando", ["imprimir"])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoLigadoProprio)
        , "ligado_quando aponta para ele mesmo")

    ; `desligado_quando` e `so_quando_marcado` sao de campo de valor: num
    ; checkbox o valor ja e o estado marcado, e o contrato novo recusa.
    manifestoCheckboxDesligado := CriarManifestoProbe()
    manifestoCheckboxDesligado["parametros"] := [
        Map("id", "marcar", "rotulo", "Marcar", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "desligado_quando", ["marcar"])
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoCheckboxDesligado)
        , "Checkbox nao pode usar desligado_quando")

    manifestoCheckboxSoMarcado := CriarManifestoProbe()
    manifestoCheckboxSoMarcado["parametros"] := [
        Map("id", "marcar", "rotulo", "Marcar", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "imprimir", "rotulo", "Imprimir", "obrigatorio", false, "tipo", "checkbox"
            , "so_quando_marcado", "marcar")
    ]
    EsperarValueError(() => ValidarManifestoMacro(manifestoCheckboxSoMarcado)
        , "Checkbox nao pode usar so_quando_marcado")

    ; O grupo macro-level "ao menos um": a tela re marca, o host recusa o pedido
    ; sem nenhum marcado. A chave nao e relacao entre dois campos, e sim regra do
    ; pedido, entao a prova e na projecao e em ValidarParametrosMacro.
    manifestAoMenosUm := CriarManifestoProbe()
    manifestAoMenosUm["parametros"] := [
        Map("id", "fechar", "rotulo", "Fechar Remessa", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "gerar", "rotulo", "Gerar XML", "obrigatorio", false, "tipo", "checkbox")
    ]
    manifestAoMenosUm["exige_ao_menos_um"] := ["fechar", "gerar"]
    ValidarManifestoMacro(manifestAoMenosUm)

    grupoTela := CatalogoParaUI(MontarCatalogo([manifestAoMenosUm]))[1]["exige_ao_menos_um"]
    if (!(grupoTela is Array) || grupoTela.Length != 2
        || grupoTela[1] != "fechar" || grupoTela[2] != "gerar")
        throw Error("exige_ao_menos_um nao chegou a projecao da UI")

    casosInvalidos := Map(
        "nao lista", "fechar",
        "lista vazia", [],
        "um id", ["fechar"],
        "duplicata", ["fechar", "fechar"],
        "id inexistente", ["fechar", "inexistente"],
        "id que nao e checkbox", ["fechar", "entrega"]
    )
    for caso, grupo in casosInvalidos {
        copia := CriarManifestoProbe()
        copia["parametros"] := [
            Map("id", "fechar", "rotulo", "Fechar Remessa", "obrigatorio", false, "tipo", "checkbox"),
            Map("id", "gerar", "rotulo", "Gerar XML", "obrigatorio", false, "tipo", "checkbox"),
            Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date")
        ]
        copia["exige_ao_menos_um"] := grupo
        EsperarValueError(() => ValidarManifestoMacro(copia), "exige_ao_menos_um " caso)
    }

    EsperarValueErrorContexto(() => ValidarParametrosMacro(manifestAoMenosUm, Map())
        , "Marque ao menos um destes campos: Fechar Remessa, Gerar XML."
        , "ValidarParametrosMacro", "macro_teste", true)
    EsperarValueError(() => ValidarParametrosMacro(manifestAoMenosUm
        , Map("fechar", "false", "gerar", "false")), "exige_ao_menos_um todos desmarcados")
    if !ValidarParametrosMacro(manifestAoMenosUm, Map("fechar", "true", "gerar", "false"))
        throw Error("exige_ao_menos_um recusou pedido com o primeiro marcado")
    if !ValidarParametrosMacro(manifestAoMenosUm, Map("fechar", "false", "gerar", "true"))
        throw Error("exige_ao_menos_um recusou pedido com o segundo marcado")

    ; Campo desligado por relacao e legal na definicao: com o campo indicado
    ; preenchido, a tela desliga o dependente e o macro sabe ignorar o valor.
    ; Quem recusa o valor vazio e a regra do pedido, conferida abaixo.
    manifestoDesligadoObrigatorio := CriarManifestoProbe()
    manifestoDesligadoObrigatorio["parametros"] := [
        Map("id", "entrega", "rotulo", "Entrega", "obrigatorio", false, "tipo", "date"),
        Map("id", "copias", "rotulo", "Copias", "obrigatorio", true, "tipo", "numeros"
            , "desligado_quando", ["entrega"])
    ]
    ValidarManifestoMacro(manifestoDesligadoObrigatorio)
    ; "entrega" preenchida desliga "copias": o valor vazio de "copias" nao pode
    ; ser exigido.
    if !ValidarParametrosMacro(manifestoDesligadoObrigatorio
        , Map("entrega", "2026-10-01", "copias", ""))
        throw Error("Campo desligado por relacao foi exigido no pedido")
    ; Sem "entrega", o campo fica habilitado e segue obrigatorio.
    EsperarValueError(() => ValidarParametrosMacro(manifestoDesligadoObrigatorio
        , Map("entrega", "", "copias", "")), "campo obrigatorio ausente")

    ; O caso do unir_remessas: "remessas de origem" e obrigatorio e some
    ; quando o operador marca "usar arquivo de contas ja gerado".
    manifestoDesligadoPorCheckbox := CriarManifestoProbe()
    manifestoDesligadoPorCheckbox["parametros"] := [
        Map("id", "usar_arquivo", "rotulo", "Usar arquivo", "obrigatorio", false, "tipo", "checkbox"),
        Map("id", "remessas", "rotulo", "Remessas de origem", "obrigatorio", true, "tipo", "numeros"
            , "desligado_quando", ["usar_arquivo"])
    ]
    if !ValidarParametrosMacro(manifestoDesligadoPorCheckbox
        , Map("usar_arquivo", "true", "remessas", ""))
        throw Error("Remessas vazias com o arquivo marcado foram recusadas")
    EsperarValueError(() => ValidarParametrosMacro(manifestoDesligadoPorCheckbox
        , Map("usar_arquivo", "false", "remessas", "")), "campo obrigatorio ausente")

    if (probe_entrada_chamadas != 0)
        throw Error("Validacao do catalogo executou entrada de macro")
    FileAppend("OK: catalogo`n", probe_marcador, "UTF-8")
} catch Any as erro {
    RegistrarFalhaProbe(erro)
}

if (A_Args.Length && A_Args[1] = "--quiet")
    ExitApp()

MsgBox("OK: catalogo")
ExitApp()

CriarManifestoProbe(campos := "") {
    if !IsObject(campos)
        campos := Map(
            "id", "macro_teste",
            "nome", "Macro de teste",
            "categoria", "Teste",
            "descricao", "Descricao de teste",
            "entrada", EntradaProbe,
            "interno", "nao enviar",
            "parametros", [
                Map("id", "numeros", "rotulo", "Numeros", "obrigatorio", true, "tipo", "numeros"),
                Map("id", "opcao", "rotulo", "Opcao", "obrigatorio", true, "tipo", "select", "opcoes", ["primeiro", "segundo"], "padrao", "primeiro", "interno", "nao enviar"),
                Map("id", "data", "rotulo", "Data", "obrigatorio", false, "tipo", "date"),
                Map("id", "marcar", "rotulo", "Marcar", "obrigatorio", false, "tipo", "checkbox", "padrao", false)
            ]
        )
    return campos
}

ValidarPadraoProbe(tipo, padrao) {
    parametro := Map(
        "id", "valor",
        "rotulo", "Valor",
        "obrigatorio", false,
        "tipo", tipo,
        "padrao", padrao
    )
    if (tipo = Configuracao.TipoParametroSelect)
        parametro["opcoes"] := ["primeiro", "segundo"]
    manifesto := CriarManifestoProbe()
    manifesto["parametros"] := [parametro]
    return ValidarManifestoMacro(manifesto)
}

CriarManifestoComRegistro(registro) {
    manifesto := CriarManifestoProbe()
    manifesto["registro"] := registro
    return manifesto
}

EntradaProbe(parametros) {
    global probe_entrada_chamadas
    probe_entrada_chamadas += 1
    return "executado"
}

RegistrarFalhaProbe(erro, *) {
    global probe_marcador
    DirCreate(A_Temp "\Praxis")
    detalhe := Type(erro)
    if (erro is Error)
        detalhe := erro.Message "`n" erro.What " @ " erro.File ":" erro.Line
    else if !IsObject(erro)
        detalhe .= " " erro
    FileAppend("FAIL: catalogo`n" detalhe "`n", probe_marcador, "UTF-8")
    ExitApp(1)
}
