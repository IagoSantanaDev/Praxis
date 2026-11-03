// Driver do harness de UI. É injetado no `lib/ui/index.html` de produção
// antes do `</body>` por `tests/ui_harness/rodar.py`, sem alterar o arquivo de
// produção: o driver entra depois do `<script>` que declara `ahk`, `CONTRATO`,
// `current`, `running` e as funções de tela, no mesmo escopo global.
//
// Ele substitui o `devSim`, que simulava a ponte pelo lado do `ahk.send`. Aqui a
// simulação é pelo lado do `ahk.receive`: o driver alimenta a tela com as
// mensagens que o AutoHotkey mandaria e afirma sobre o que a tela fez. Os macros
// `exemplo_*` saem do `index.html` e passam a existir só aqui.
//
// O resultado é escrito em `<pre id="__harness__">` como JSON, que o runner lê
// do `--dump-dom`: `--dump-dom` não tem `--evaluate`, então o caminho de volta
// só existe por dentro do documento.

(function () {
  const resultado = { passos: [], falhas: 0 };

  const ok = (nome, condicao, detalhe) => {
    resultado.passos.push({ nome, ok: !!condicao, detalhe: detalhe || '' });
    if (!condicao) resultado.falhas++;
  };

  const linhasLog = () => Array.from(document.querySelectorAll('#log > div')).map(d => d.textContent);
  const novasLinhas = (desde) => linhasLog().slice(desde);
  const contaLog = () => linhasLog().length;

  // O `ahk.send` de produção só tem para onde ir dentro do WebView2; aqui quem
  // fala com a tela é o próprio driver, então cada mensagem entra por
  // `ahk.receive`.
  const alimenta = (dados) => ahk.receive(dados);

  const macro = (id, nome, parametros) => ({
    id, nome, categoria: 'Exemplo', descricao: 'Macro de exemplo do harness', parametros
  });

  // Cada macro carrega exatamente um defeito de manifesto, menos o primeiro.
  // A ordem segue a sequência das regras de `problemaNoManifesto`, que para na
  // primeira que encontra.
  const EXEMPLO_SEM_PARAMETROS = macro('exemplo_sem_parametros', 'Sem parâmetros', []);
  const EXEMPLO_CAMPOS = macro('exemplo_campos', 'Campos', [
    { id: 'numeros', rotulo: 'Números', tipo: CONTRATO.tipos_parametro.numeros, obrigatorio: false },
    { id: 'setor', rotulo: 'Setor', tipo: CONTRATO.tipos_parametro.select, opcoes: ['A', 'B'], obrigatorio: false },
    { id: 'data', rotulo: 'Data', tipo: CONTRATO.tipos_parametro.data, obrigatorio: false }
  ]);
  const EXEMPLO_COM_CABECALHO = {
    ...macro('exemplo_com_cabecalho', 'Com cabeçalho', []),
    cabecalho: 'COLUNA A | COLUNA B',
    principal: 'Remessa'
  };
  const EXEMPLO_MANIFESTO_INVALIDO = macro('exemplo_manifesto_invalido', 'Manifesto inválido', [
    { id: 'setor', rotulo: 'Setor', tipo: CONTRATO.tipos_parametro.select, obrigatorio: true }
  ]);
  const EXEMPLO_PARAMETRO_NULO = macro('exemplo_parametro_nulo', 'Parâmetro nulo', [
    { id: 'protocolos', rotulo: 'Protocolos', tipo: CONTRATO.tipos_parametro.numeros, obrigatorio: true },
    null
  ]);
  const EXEMPLO_TIPO_INVALIDO = macro('exemplo_tipo_invalido', 'Tipo inválido', [
    { id: 'email', rotulo: 'E-mail', tipo: 'email', obrigatorio: false }
  ]);
  const EXEMPLO_CHECKBOX_OBRIGATORIO = macro('exemplo_checkbox_obrigatorio', 'Checkbox obrigatório', [
    { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox, obrigatorio: true }
  ]);

  // As relações entre campos, na forma em que o manifesto vai declarar.
  // `imprimir` é checkbox e só usa `ligado_quando`; `copias` é campo de valor e
  // usa `desligado_quando`, que desliga e esvazia.
  const EXEMPLO_RELACOES = macro('exemplo_relacoes', 'Relações', [
    { id: 'data_entrega', rotulo: 'Entrega', tipo: CONTRATO.tipos_parametro.data, exige_quando: ['data_vencimento'] },
    { id: 'data_vencimento', rotulo: 'Vencimento', tipo: CONTRATO.tipos_parametro.data, exige_quando: ['data_entrega'] },
    { id: 'remessa', rotulo: 'Remessa', tipo: CONTRATO.tipos_parametro.numeros, so_quando_marcado: 'uma_por_protocolo' },
    { id: 'competencia', rotulo: 'Competência', tipo: CONTRATO.tipos_parametro.data, so_quando_marcado: 'uma_por_protocolo' },
    { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox,
      ligado_quando: ['uma_por_protocolo', 'data_entrega', 'data_vencimento'] },
    { id: 'uma_por_protocolo', rotulo: 'Um protocolo = uma remessa', tipo: CONTRATO.tipos_parametro.checkbox },
    { id: 'copias', rotulo: 'Cópias', tipo: CONTRATO.tipos_parametro.numeros,
      desligado_quando: ['data_entrega'] }
  ]);
  // Grupo macro-level "ao menos um checkbox". Os ids são arbitrários de
  // propósito: se o listener ainda olhasse `p-fechar_remessa`/`p-gerar_xml`,
  // este cenário não remarcaria nada e o teste falharia.
  const EXEMPLO_AO_MENOS_UM = {
    ...macro('exemplo_ao_menos_um', 'Ao menos um', [
      { id: 'fechar', rotulo: 'Fechar', tipo: CONTRATO.tipos_parametro.checkbox, padrao: 1 },
      { id: 'gerar', rotulo: 'Gerar', tipo: CONTRATO.tipos_parametro.checkbox, padrao: 1 }
    ]),
    exige_ao_menos_um: ['fechar', 'gerar']
  };

  const CATALOGO = {
    tipo: CONTRATO.mensagens.catalogo,
    versao: '3.0.0',
    macros: [
      EXEMPLO_SEM_PARAMETROS,
      EXEMPLO_CAMPOS,
      EXEMPLO_COM_CABECALHO,
      EXEMPLO_MANIFESTO_INVALIDO,
      EXEMPLO_PARAMETRO_NULO,
      EXEMPLO_TIPO_INVALIDO,
      EXEMPLO_CHECKBOX_OBRIGATORIO,
      EXEMPLO_RELACOES,
      EXEMPLO_AO_MENOS_UM
    ]
  };

  // `exemplo_fim_invalido` e `exemplo_fim_sem_lista` são `fim`s defeituosos:
  // não são macros, são as mensagens que chegam no lugar delas.
    //
    // `appendLog` prefixa `[HH:mm:ss]` em toda linha, então as afirmações
    // procuram por substring, nunca por igualdade com o texto inteiro.
    const FIM_ITEM_INVALIDO = {
      tipo: CONTRATO.mensagens.fim,
      categoria: CONTRATO.categorias_fim.ok,
      resumo: { nao_e_texto: true },
      itens: [
        null,
        { nivel: CONTRATO.niveis_item.aviso },
        { rotulo: 'Somente rotulo', nivel: CONTRATO.niveis_item.aviso },
        { mensagem: 'Somente mensagem', nivel: CONTRATO.niveis_item.aviso }
      ]
    };
  const FIM_SEM_LISTA = {
    tipo: CONTRATO.mensagens.fim,
    categoria: CONTRATO.categorias_fim.ok,
    resumo: 'Exemplo de fim sem lista',
    itens: { nao_e_lista: true }
  };

  function verificarProblemasDoManifesto() {
    ok('problemaNoManifesto: select sem opcoes é recusado',
      problemaNoManifesto(EXEMPLO_MANIFESTO_INVALIDO) !== null,
      problemaNoManifesto(EXEMPLO_MANIFESTO_INVALIDO));
    ok('problemaNoManifesto: parametro nulo é recusado',
      problemaNoManifesto(EXEMPLO_PARAMETRO_NULO) !== null,
      problemaNoManifesto(EXEMPLO_PARAMETRO_NULO));
    ok('problemaNoManifesto: tipo fora do contrato é recusado',
      problemaNoManifesto(EXEMPLO_TIPO_INVALIDO) !== null,
      problemaNoManifesto(EXEMPLO_TIPO_INVALIDO));
    ok('problemaNoManifesto: checkbox obrigatorio é recusado',
      problemaNoManifesto(EXEMPLO_CHECKBOX_OBRIGATORIO) !== null,
      problemaNoManifesto(EXEMPLO_CHECKBOX_OBRIGATORIO));
    ok('problemaNoManifesto: manifesto valido passa',
      problemaNoManifesto(EXEMPLO_SEM_PARAMETROS) === null,
      problemaNoManifesto(EXEMPLO_SEM_PARAMETROS));
    ok('problemaNoManifesto: macro sem lista de parametros é recusado',
      problemaNoManifesto({ id: 'exemplo', nome: 'Sem lista' }) !== null,
      problemaNoManifesto({ id: 'exemplo', nome: 'Sem lista' }));

    // As relações só são seguras se o id apontado existir e não for o próprio
    // campo: sem isso o campo nunca desliga e ninguém vê.
    const relacao = (chave, valor) => macro('exemplo_relacao', 'Relação', [
      { id: 'data_entrega', rotulo: 'Entrega', tipo: CONTRATO.tipos_parametro.data },
      { id: 'copias', rotulo: 'Cópias', tipo: CONTRATO.tipos_parametro.numeros, [chave]: valor }
    ]);
    ok('problemaNoManifesto: relação apontando para campo inexistente é recusada',
      problemaNoManifesto(relacao('desligado_quando', ['inexistente'])) !== null);
    ok('problemaNoManifesto: relação que não é lista é recusada',
      problemaNoManifesto(relacao('desligado_quando', 'data_entrega')) !== null);
    ok('problemaNoManifesto: lista vazia é recusada',
      problemaNoManifesto(relacao('exige_quando', [])) !== null);
    ok('problemaNoManifesto: lista com id que não é texto é recusada',
      problemaNoManifesto(relacao('exige_quando', [7])) !== null);
    ok('problemaNoManifesto: relação apontando para si mesmo é recusada',
      problemaNoManifesto(macro('exemplo_si', 'Si mesmo', [
        { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox, desligado_quando: ['imprimir'] }
      ])) !== null);

    // O regente de `ligado_quando` pode ser de qualquer tipo; o dependente é que
    // precisa ser checkbox.
    ok('problemaNoManifesto: ligado_quando com regente data passa',
      problemaNoManifesto(macro('exemplo_ligado', 'Ligado em data', [
        { id: 'data', rotulo: 'Data', tipo: CONTRATO.tipos_parametro.data },
        { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox, ligado_quando: ['data'] }
      ])) === null);
    ok('problemaNoManifesto: ligado_quando em campo que não é checkbox é recusado',
      problemaNoManifesto(macro('exemplo_ligado_texto', 'Ligado em texto', [
        { id: 'marcar', rotulo: 'Marcar', tipo: CONTRATO.tipos_parametro.checkbox },
        { id: 'copias', rotulo: 'Cópias', tipo: CONTRATO.tipos_parametro.numeros, ligado_quando: ['marcar'] }
      ])) !== null);
    ok('problemaNoManifesto: ligado_quando como texto único é recusado',
      problemaNoManifesto(macro('exemplo_ligado_texto_unico', 'Ligado texto único', [
        { id: 'marcar', rotulo: 'Marcar', tipo: CONTRATO.tipos_parametro.checkbox },
        { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox, ligado_quando: 'marcar' }
      ])) !== null);
    ok('problemaNoManifesto: ligado_quando com lista vazia é recusado',
      problemaNoManifesto(macro('exemplo_ligado_vazio', 'Ligado vazio', [
        { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox, ligado_quando: [] }
      ])) !== null);
    ok('problemaNoManifesto: ligado_quando apontando para campo inexistente é recusado',
      problemaNoManifesto(macro('exemplo_ligado_inexistente', 'Ligado inexistente', [
        { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox, ligado_quando: ['data'] }
      ])) !== null);
    ok('problemaNoManifesto: ligado_quando apontando para si mesmo é recusado',
      problemaNoManifesto(macro('exemplo_ligado_si', 'Ligado em si', [
        { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox, ligado_quando: ['imprimir'] }
      ])) !== null);
    ok('problemaNoManifesto: checkbox com desligado_quando é recusado',
      problemaNoManifesto(macro('exemplo_checkbox_desligado', 'Checkbox desligado', [
        { id: 'marcar', rotulo: 'Marcar', tipo: CONTRATO.tipos_parametro.checkbox },
        { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox,
          desligado_quando: ['marcar'] }
      ])) !== null);
    ok('problemaNoManifesto: checkbox com so_quando_marcado é recusado',
      problemaNoManifesto(macro('exemplo_checkbox_so_marcado', 'Checkbox só marcado', [
        { id: 'marcar', rotulo: 'Marcar', tipo: CONTRATO.tipos_parametro.checkbox },
        { id: 'imprimir', rotulo: 'Imprimir', tipo: CONTRATO.tipos_parametro.checkbox,
          so_quando_marcado: 'marcar' }
      ])) !== null);
    ok('problemaNoManifesto: relações bem declaradas passam',
      problemaNoManifesto(EXEMPLO_RELACOES) === null,
      problemaNoManifesto(EXEMPLO_RELACOES));

    // Grupo macro-level: o host e a tela validam a mesma chave.
    const comGrupo = (grupo, parametros) => ({
      ...macro('exemplo_grupo', 'Grupo', parametros),
      exige_ao_menos_um: grupo
    });
    const doisCheckboxes = [
      { id: 'marcar', rotulo: 'Marcar', tipo: CONTRATO.tipos_parametro.checkbox },
      { id: 'outro', rotulo: 'Outro', tipo: CONTRATO.tipos_parametro.checkbox }
    ];
    ok('problemaNoManifesto: grupo de ao menos um bem declarado passa',
      problemaNoManifesto(EXEMPLO_AO_MENOS_UM) === null,
      problemaNoManifesto(EXEMPLO_AO_MENOS_UM));
    ok('problemaNoManifesto: grupo de ao menos um que não é lista é recusado',
      problemaNoManifesto(comGrupo('marcar', doisCheckboxes)) !== null);
    ok('problemaNoManifesto: grupo de ao menos um com lista vazia é recusado',
      problemaNoManifesto(comGrupo([], doisCheckboxes)) !== null);
    ok('problemaNoManifesto: grupo de ao menos um com um id só é recusado',
      problemaNoManifesto(comGrupo(['marcar'], doisCheckboxes)) !== null);
    ok('problemaNoManifesto: grupo de ao menos um com id duplicado é recusado',
      problemaNoManifesto(comGrupo(['marcar', 'marcar'], doisCheckboxes)) !== null);
    ok('problemaNoManifesto: grupo de ao menos um com id inexistente é recusado',
      problemaNoManifesto(comGrupo(['marcar', 'inexistente'], doisCheckboxes)) !== null);
    ok('problemaNoManifesto: grupo de ao menos um com campo que não é checkbox é recusado',
      problemaNoManifesto(comGrupo(['marcar', 'data'], [
        ...doisCheckboxes,
        { id: 'data', rotulo: 'Data', tipo: CONTRATO.tipos_parametro.data }
      ])) !== null);

    // As relações por valor: um select define, o campo segue.
    const valorDe = (chave, valor) => macro('exemplo_valor', 'Por valor', [
      { id: 'tipo', rotulo: 'Tipo', tipo: CONTRATO.tipos_parametro.select,
        opcoes: ['Ambulatorial', 'Hospitalar'] },
      { id: 'convenio', rotulo: 'Convênio', tipo: CONTRATO.tipos_parametro.numeros,
        [chave]: valor }
    ]);
    ok('problemaNoManifesto: relação por valor fora do formato id:valor é recusada',
      problemaNoManifesto(valorDe('so_quando_valor', 'Hospitalar')) !== null);
    ok('problemaNoManifesto: relação por valor sem campo governante é recusada',
      problemaNoManifesto(valorDe('so_quando_valor', ':Hospitalar')) !== null);
    ok('problemaNoManifesto: relação por valor sem valor comparado é recusada',
      problemaNoManifesto(valorDe('obrigatorio_quando_valor', 'tipo:')) !== null);
    ok('problemaNoManifesto: relação por valor apontando para campo inexistente é recusada',
      problemaNoManifesto(valorDe('so_quando_valor', 'outro:Hospitalar')) !== null);
    ok('problemaNoManifesto: relação por valor apontando para si mesmo é recusada',
      problemaNoManifesto(valorDe('so_quando_valor', 'convenio:Hospitalar')) !== null);
    ok('problemaNoManifesto: relação por valor sobre campo que não é select é recusada',
      problemaNoManifesto(macro('exemplo_valor_texto', 'Valor em texto', [
        { id: 'tipo', rotulo: 'Tipo', tipo: CONTRATO.tipos_parametro.numeros },
        { id: 'convenio', rotulo: 'Convênio', tipo: CONTRATO.tipos_parametro.numeros,
          so_quando_valor: 'tipo:930' }
      ])) !== null);
    ok('problemaNoManifesto: valor que não é opção do select é recusado',
      problemaNoManifesto(valorDe('obrigatorio_quando_valor', 'tipo:Internado')) !== null);
    ok('problemaNoManifesto: campo obrigatório com so_quando_valor é recusado',
      problemaNoManifesto(macro('exemplo_valor_obrigatorio', 'Obrigatório por valor', [
        { id: 'tipo', rotulo: 'Tipo', tipo: CONTRATO.tipos_parametro.select,
          opcoes: ['Ambulatorial', 'Hospitalar'] },
        { id: 'convenio', rotulo: 'Convênio', tipo: CONTRATO.tipos_parametro.numeros,
          obrigatorio: true, so_quando_valor: 'tipo:Hospitalar' }
      ])) !== null);
    ok('problemaNoManifesto: relações por valor bem declaradas passam',
      problemaNoManifesto(valorDe('so_quando_valor', 'tipo:Hospitalar')) === null,
      problemaNoManifesto(valorDe('so_quando_valor', 'tipo:Hospitalar')));
  }

  // As quatro relações juntas, como o macro de remessa vai declarar, mais as
  // duas por valor: o convênio só vale quando o select manda em Hospitalar.
  const EXEMPLO_VALOR = macro('exemplo_valor', 'Por valor', [
    { id: 'tipo', rotulo: 'Tipo', tipo: CONTRATO.tipos_parametro.select,
      opcoes: ['Ambulatorial', 'Hospitalar'], obrigatorio: true },
    { id: 'convenio', rotulo: 'Convênio', tipo: CONTRATO.tipos_parametro.numeros,
      so_quando_valor: 'tipo:Hospitalar',
      obrigatorio_quando_valor: 'tipo:Hospitalar',
      dica: 'Ex: 930' }
  ]);

  function verificarRelacoesPorValor() {
    selectScript('exemplo_valor');
    const campo = id => document.getElementById(`p-${id}`);
    const escolher = (id, valor) => {
      campo(id).value = valor;
      campo(id).dispatchEvent(new Event('change', { bubbles: true }));
    };
    const digitar = (id, valor) => {
      campo(id).value = valor;
      campo(id).dispatchEvent(new Event('input', { bubbles: true }));
    };

    // Em Ambulatorial o convênio não existe: desligado e vazio.
    escolher('tipo', 'Ambulatorial');
    ok('so_quando_valor: campo desliga no valor que não é o declarado',
      campo('convenio').disabled === true && campo('convenio').value === '',
      'convenio.disabled=' + campo('convenio')?.disabled +
      ' valor="' + campo('convenio')?.value + '"');
    ok('so_quando_valor: campo desligado não entra na execução',
      campoPreenchido('convenio') === false);

    // Em Hospitalar ele passa a valer e a ser exigido.
    escolher('tipo', 'Hospitalar');
    ok('so_quando_valor: campo vale no valor declarado',
      campo('convenio').disabled === false);

    const antes = contaLog();
    ok('obrigatorio_quando_valor: campo vazio no valor declarado não collecta',
      collectParams() === null);
    ok('obrigatorio_quando_valor: o aviso cai no campo que falta',
      document.getElementById('erro-convenio').textContent === 'Campo obrigatório');
    ok('obrigatorio_quando_valor: o aviso também vai para o log',
      novasLinhas(antes).some(t => t.includes('Convênio')));

    digitar('convenio', '930');
    ok('obrigatorio_quando_valor: campo preenchido collecta',
      collectParams() !== null);
    ok('obrigatorio_quando_valor: valor chega no envelope',
      collectParams().convenio === '930');

    // Voltar ao outro valor desliga o campo e dispensa a obrigatoriedade: o
    // operador que mudou o select não pode ficar travado por um campo que a
    // tela mesma acabou de desligar.
    escolher('tipo', 'Ambulatorial');
    ok('obrigatorio_quando_valor: campo desligado não exige preenchimento',
      collectParams() !== null);
    ok('obrigatorio_quando_valor: campo desligado vai vazio no envelope',
      collectParams().convenio === '');
    escolher('tipo', 'Hospitalar');
  }

  // As quatro relações juntas, como o macro de remessa vai declarar.
  function verificarRelacoesEntreCampos() {
    selectScript('exemplo_relacoes');
    const campo = id => document.getElementById(`p-${id}`);
    const digitar = (id, valor) => {
      campo(id).value = valor;
      campo(id).dispatchEvent(new Event('input', { bubbles: true }));
    };
    const marcar = (id, marcado) => {
      campo(id).checked = marcado;
      campo(id).dispatchEvent(new Event('change', { bubbles: true }));
    };

    // Uma data preenchida marca e trava o Imprimir (checkbox) e desliga e
    // esvazia Cópias (campo de valor).
    marcar('uma_por_protocolo', false);
    digitar('data_entrega', '2026-02-01');
    ok('ligado_quando: data preenchida marca e trava o imprimir',
      campo('imprimir').checked === true && campo('imprimir').disabled === true);
    // O par exige o vencimento, então o envelope só sai com os dois preenchidos.
    digitar('data_vencimento', '2026-03-01');
    ok('ligado_quando: o imprimir travado chega marcado no envelope',
      collectParams()?.imprimir === 'true',
      'imprimir=' + collectParams()?.imprimir);
    ok('desligado_quando: campo de valor desliga e vai vazio para a execução',
      campo('copias').disabled === true && campo('copias').value === '' &&
      campoPreenchido('copias') === false);

    digitar('data_vencimento', '');
    digitar('data_entrega', '');
    ok('ligado_quando: data limpa libera o imprimir sem desmarcar',
      campo('imprimir').disabled === false && campo('imprimir').checked === true);
    ok('desligado_quando: data limpa volta a liberar o campo de valor',
      campo('copias').disabled === false);

    // O checkbox regente também força, e ao liberar o dependente continua
    // marcado: só volta a ser editável (D4).
    marcar('uma_por_protocolo', true);
    ok('ligado_quando: checkbox regente marca e trava o imprimir',
      campo('imprimir').checked === true && campo('imprimir').disabled === true);
    marcar('uma_por_protocolo', false);
    ok('ligado_quando: liberar não desmarca o imprimir',
      campo('imprimir').checked === true && campo('imprimir').disabled === false);

    // Regra do collectParams isolada do que a tela produz. O estado é montado à
    // mão de propósito: quem desabilita um checkbox já marcado é o `ligado_quando`,
    // que é o passo seguinte, e esse caminho tem asserção própria.
    campo('imprimir').disabled = true;
    campo('imprimir').checked = true;
    ok('collectParams: checkbox travado marcado ainda manda true',
      collectParams()?.imprimir === 'true',
      'imprimir=' + collectParams()?.imprimir);
    campo('imprimir').disabled = false;

    // so_quando_marcado continua valendo: o campo some sem o checkbox.
    marcar('uma_por_protocolo', true);
    ok('so_quando_marcado: campo vale com o checkbox regente marcado',
      campo('remessa').disabled === false && campo('competencia').disabled === false,
      'remessa.disabled=' + campo('remessa')?.disabled +
      ' competencia.disabled=' + campo('competencia')?.disabled +
      ' marca.checked=' + campo('uma_por_protocolo')?.checked);
    // O imprimir fica marcado e desabilitado: marcado porque o checkbox manda,
    // desabilitado porque ninguém pode desmarcar. É o que o operador vê, então
    // é o que o envelope tem de levar.
    ok('ligado_quando: o imprimir forcado fica travado em marcado',
      campo('imprimir').disabled === true && campo('imprimir').checked === true,
      'imprimir.disabled=' + campo('imprimir')?.disabled +
      ' imprimir.checked=' + campo('imprimir')?.checked);
    ok('ligado_quando: o imprimir travado chega marcado no envelope',
      collectParams()?.imprimir === 'true',
      'imprimir=' + collectParams()?.imprimir);
    marcar('uma_por_protocolo', false);
    ok('so_quando_marcado: campo some com o checkbox desmarcado',
      campo('remessa').disabled === true,
      'remessa.disabled=' + campo('remessa')?.disabled);

    // O par que se exige para a execução, com aviso no campo que falta.
    const antes = contaLog();
    digitar('data_entrega', '2026-02-01');
    ok('exige_quando: par incompleto não collecta',
      collectParams() === null);
    ok('exige_quando: o aviso cai no campo que falta',
      document.getElementById('erro-data_vencimento').textContent === 'Campo obrigatório');
    ok('exige_quando: o aviso também vai para o log',
      novasLinhas(antes).some(t => t.includes('Vencimento')));

    digitar('data_vencimento', '2026-03-01');
    ok('exige_quando: par completo collecta',
      collectParams() !== null);
    digitar('data_entrega', '');
    digitar('data_vencimento', '');
  }

  // O grupo "ao menos um" não é uma relação entre campos: é regra do pedido.
  // O último checkbox que o operador tenta desmarcar volta a ficar marcado.
  function verificarAoMenosUm() {
    selectScript('exemplo_ao_menos_um');
    const campo = id => document.getElementById(`p-${id}`);
    const marcar = (id, marcado) => {
      campo(id).checked = marcado;
      campo(id).dispatchEvent(new Event('change', { bubbles: true }));
    };

    ok('exige_ao_menos_um: o grupo começa com os dois marcados',
      campo('fechar').checked === true && campo('gerar').checked === true);
    marcar('fechar', false);
    ok('exige_ao_menos_um: desmarcar um mantém o outro marcado',
      campo('fechar').checked === false && campo('gerar').checked === true);
    marcar('gerar', false);
    ok('exige_ao_menos_um: desmarcar o último re marca ele mesmo',
      campo('gerar').checked === true);

    // O mesmo pelo outro id, para a regra não valer só para o primeiro da lista.
    marcar('fechar', true);
    marcar('gerar', false);
    ok('exige_ao_menos_um: com o outro marcado, desmarcar é permitido',
      campo('fechar').checked === true && campo('gerar').checked === false);
    marcar('fechar', false);
    ok('exige_ao_menos_um: o último dos dois também é re marcado',
      campo('fechar').checked === true);
    ok('exige_ao_menos_um: o envelope leva o estado que está na tela',
      collectParams()?.fechar === 'true',
      'fechar=' + collectParams()?.fechar);
  }

  function verificarPodeExecutar() {
    selectScript('exemplo_parametro_nulo');
    ok('podeExecutar: manifesto invalido bloqueia', podeExecutar() === false);
    ok('atualizarBotoes: botoes desabilitados com manifesto invalido',
      document.getElementById('btn-run').disabled === true &&
      document.getElementById('btn-clear').disabled === true);

    selectScript('exemplo_sem_parametros');
    ok('podeExecutar: manifesto valido libera', podeExecutar() === true);
    ok('atualizarBotoes: botoes liberados com manifesto valido',
      document.getElementById('btn-run').disabled === false &&
      document.getElementById('btn-clear').disabled === false);
  }

  // O log da tela não é apagado no clique em Executar: cada execução escreve o
  // próprio cabeçalho e as linhas da execução anterior continuam acima. Com o
  // `clearLog()` de volta, o log ficava com um cabeçalho só e o operador perdia
  // o que tinha acontecido antes.
  function verificarLogEntreExecucoes() {
    selectScript('exemplo_sem_parametros');
    const antes = contaLog();
    const antesLinhas = linhasLog().join('\n');

    runScript();
    setRunning(false);            // o `fim` de uma execução libera a tela
    runScript();
    setRunning(false);

    const cabecalhos = linhasLog().filter(t => t.includes('exemplo_sem_parametros — '));
    ok('runScript: cada execução escreve o próprio cabeçalho',
      cabecalhos.length === 2, `cabecalhos=${cabecalhos.length}`);
    ok('runScript: o log não é apagado ao iniciar uma macro',
      linhasLog().slice(0, antes).join('\n') === antesLinhas,
      `antes=${antes} agora=${contaLog()}`);
  }

  function verificarNavegacaoCamposComEnter() {
    selectScript('exemplo_campos');
    const campos = ['numeros', 'setor', 'data']
      .map(id => document.getElementById(`p-${id}`));
    const mensagensEnviadas = [];
    const enviarOriginal = ahk.send;
    ahk.send = mensagem => mensagensEnviadas.push(mensagem);

    try {
      campos[0].focus();
      const primeiroEvento = new KeyboardEvent('keydown', { key: 'Enter', bubbles: true, cancelable: true });
      campos[0].dispatchEvent(primeiroEvento);
      ok('campos: Enter avança ao próximo campo sem enviar mensagem',
        primeiroEvento.defaultPrevented && document.activeElement === campos[1] && mensagensEnviadas.length === 0);

      campos[1].focus();
      campos[1].dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true, cancelable: true }));
      ok('campos: Enter avança do select ao próximo campo', document.activeElement === campos[2]);

      campos[2].focus();
      const ultimoEvento = new KeyboardEvent('keydown', { key: 'Enter', bubbles: true, cancelable: true });
      campos[2].dispatchEvent(ultimoEvento);
      ok('campos: Enter no último campo não executa nem volta ao primeiro',
        ultimoEvento.defaultPrevented && document.activeElement === campos[2] && mensagensEnviadas.length === 0);
      ok('campos: todos os controles permanecem acessíveis por Tab', campos.every(campo => campo.tabIndex >= 0));
    } finally {
      ahk.send = enviarOriginal;
    }
  }

  function verificarBotoesDaJanela() {
    const mensagensEnviadas = [];
    const enviarOriginal = ahk.send;
    ahk.send = mensagem => mensagensEnviadas.push(mensagem);

    const conferirEnvelope = (nome, botao, esperado) => {
      mensagensEnviadas.length = 0;
      document.getElementById(botao).click();
      const enviada = mensagensEnviadas[0];
      ok(nome,
        mensagensEnviadas.length === 1 &&
        !!enviada &&
        Object.keys(enviada).length === 1 &&
        enviada.tipo === esperado,
        JSON.stringify(mensagensEnviadas));
    };

    try {
      conferirEnvelope('janela: minimizar envia exatamente minimizar_janela',
        'btn-minimize', CONTRATO.mensagens.minimizar_janela);
      conferirEnvelope('janela: fechar envia exatamente fechar_janela',
        'btn-close', CONTRATO.mensagens.fechar_janela);

      const apertar = alvo => alvo.dispatchEvent(new PointerEvent('pointerdown', {
        bubbles: true, cancelable: true, button: 0
      }));

      mensagensEnviadas.length = 0;
      apertar(document.getElementById('hdr'));
      ok('janela: pointerdown no cabeçalho envia arrastar_janela',
        mensagensEnviadas.length === 1 &&
        !!mensagensEnviadas[0] &&
        Object.keys(mensagensEnviadas[0]).length === 1 &&
        mensagensEnviadas[0].tipo === CONTRATO.mensagens.arrastar_janela,
        JSON.stringify(mensagensEnviadas));

      // O pointerdown do botão borbulha até o cabeçalho; a guarda de
      // `.hdr-actions` é o que impede o clique de virar arraste.
      mensagensEnviadas.length = 0;
      apertar(document.getElementById('btn-close'));
      ok('janela: pointerdown no botão fechar não envia arrastar_janela',
        mensagensEnviadas.length === 0,
        JSON.stringify(mensagensEnviadas));
    } finally {
      ahk.send = enviarOriginal;
    }
  }

  function verificarLayoutLogEMesmaLinha() {
    const macroComLinha = macro('exemplo_mesma_linha', 'Mesma linha', [
      { id: 'atual', rotulo: 'Setor atual', tipo: CONTRATO.tipos_parametro.numeros, obrigatorio: true, mesma_linha: true },
      { id: 'envio', rotulo: 'Setor de envio', tipo: CONTRATO.tipos_parametro.numeros, obrigatorio: true, mesma_linha: true }
    ]);
    alimenta({ ...CATALOGO, macros: [...CATALOGO.macros, macroComLinha] });
    selectScript('exemplo_mesma_linha');

    const atual = document.getElementById('p-atual').getBoundingClientRect();
    const envio = document.getElementById('p-envio').getBoundingClientRect();
    const log = document.getElementById('log').getBoundingClientRect();
    ok('renderFields: campos mesma_linha ficam na mesma linha',
      Math.abs(atual.top - envio.top) < 1 && envio.left > atual.left,
      `atual.top=${atual.top} envio.top=${envio.top}`);
    // Piso de 35% da altura, o que o requisito pede. A folga de 1px existe
    // porque `35vh` pode cair em fracao de pixel (medido: 150,14px para uma
    // viewport de 429px) e a comparacao estrita reprovava por 0,01px.
    ok('log: ocupa no minimo 35% da viewport', log.height >= window.innerHeight * 0.35 - 1,
      `log=${log.height}px viewport=${window.innerHeight}px`);
    ok('log: pode crescer quando ha espaco livre',
      getComputedStyle(document.getElementById('log')).flexGrow === '1');

    // `mesma_linha` é dos DOIS campos do par. Com a chave só de um lado, a linha
    // pendente fica com um item e `flushLinhaDupla` renderiza os dois
    // empilhados — foi o que aconteceu com Remessa/Competência e com as duas
    // datas, que pareciam empilhados mesmo com a chave declarada.
    alimenta({ ...CATALOGO, macros: [...CATALOGO.macros, macro('exemplo_meio_par', 'Meio par', [
      { id: 'esquerda', rotulo: 'Esquerda', tipo: CONTRATO.tipos_parametro.numeros, obrigatorio: false, mesma_linha: true },
      { id: 'direita', rotulo: 'Direita', tipo: CONTRATO.tipos_parametro.numeros, obrigatorio: false }
    ])] });
    selectScript('exemplo_meio_par');
    const esquerda = document.getElementById('p-esquerda').getBoundingClientRect();
    const direita = document.getElementById('p-direita').getBoundingClientRect();
    ok('renderFields: mesma_linha so num dos lados nao forma par',
      !(Math.abs(esquerda.top - direita.top) < 1 && direita.left > esquerda.left),
      `esquerda.top=${esquerda.top} direita.top=${direita.top}`);

    // Dois pares seguidos, quatro campos marcados: cada par fecha em dois. Se a
    // pendente só esvaziasse no fim, os quatro iam para um grupo só e nenhum
    // par viraria linha — foi o que aconteceu com Remessa/Competência e com as
    // duas datas.
    alimenta({ ...CATALOGO, macros: [...CATALOGO.macros, macro('exemplo_dois_pares', 'Dois pares', [
      { id: 'a1', rotulo: 'A1', tipo: CONTRATO.tipos_parametro.data, obrigatorio: false, mesma_linha: true, dica: 'dd/mm/aaaa.' },
      { id: 'a2', rotulo: 'A2', tipo: CONTRATO.tipos_parametro.data, obrigatorio: false, mesma_linha: true },
      { id: 'b1', rotulo: 'B1', tipo: CONTRATO.tipos_parametro.data, obrigatorio: false, mesma_linha: true },
      { id: 'b2', rotulo: 'B2', tipo: CONTRATO.tipos_parametro.data, obrigatorio: false, mesma_linha: true }
    ])] });
    selectScript('exemplo_dois_pares');
    const linha = id => document.getElementById(`p-${id}`).getBoundingClientRect();
    ok('renderFields: dois pares seguidos viram duas linhas de dois',
      Math.abs(linha('a1').top - linha('a2').top) < 1 && linha('a2').left > linha('a1').left
      && Math.abs(linha('b1').top - linha('b2').top) < 1 && linha('b2').left > linha('b1').left
      && linha('b1').top > linha('a1').top,
      `a1=${linha('a1').top} a2=${linha('a2').top} b1=${linha('b1').top} b2=${linha('b2').top}`);

    // A competência é mm/aaaa. Um `input[type=date]` aceita dia e escreve o
    // formato do idioma no lugar do placeholder — que é como a tela passou a
    // prometer `dd/mm/aaaa` num campo que não tem dia. O tipo `month` resolve:
    // o navegador escreve `mm/aaaa`, aceita só mês e ano, e a dica volta a ser
    // o placeholder que o campo de texto sempre teve.
    alimenta({ ...CATALOGO, macros: [...CATALOGO.macros, macro('exemplo_competencia', 'Competência', [
      { id: 'competencia', rotulo: 'Competência', tipo: CONTRATO.tipos_parametro.mes, obrigatorio: false, dica: 'mm/aaaa.' },
      { id: 'entrega', rotulo: 'Data de entrega', tipo: CONTRATO.tipos_parametro.data, obrigatorio: false, dica: 'dd/mm/aaaa.' }
    ])] });
    selectScript('exemplo_competencia');
    const competencia = document.getElementById('p-competencia');
    const entrega = document.getElementById('p-entrega');
    ok('renderField: competencia usa input month',
      competencia.type === 'month', `type=${competencia.type}`);
    ok('renderField: entrega continua em input date',
      entrega.type === 'date', `type=${entrega.type}`);
    ok('renderField: a dica volta a ser o placeholder do campo',
      competencia.getAttribute('placeholder') === 'mm/aaaa.'
      && entrega.getAttribute('placeholder') === 'dd/mm/aaaa.',
      `competencia=${competencia.getAttribute('placeholder')} entrega=${entrega.getAttribute('placeholder')}`);
    ok('renderField: nao sobra linha de dica fora do campo',
      !document.getElementById('hint-competencia') && !document.querySelector('.form-hint'));
  }

  function verificarLimparSelecao() {
    selectScript('exemplo_sem_parametros');
    const estavaSelecionado = current !== null;

    // O `devSim` nunca mandava um segundo catálogo, então esta guarda ficou sem
    // prova. O segundo catálogo é o caminho que a tela percorre quando o
    // AutoHotkey reenvia a lista depois de uma recarrega.
    alimenta({ ...CATALOGO, macros: [] });

    ok('limparSelecao: segundo catalogo zera a selecao', estavaSelecionado && current === null);
    ok('mostrarEstadoVazio: catalogo vazio muda o texto',
      document.querySelector('#empty-state .empty-msg').textContent === 'Nenhum macro disponível ainda.',
      document.querySelector('#empty-state .empty-msg').textContent);
    ok('mostrarEstadoVazio: form escondido no estado vazio',
      document.getElementById('script-form').style.display === 'none');
    ok('limparSelecao: barra inferior volta ao texto padrao',
      document.getElementById('s-script').textContent === 'Nenhum macro selecionado',
      document.getElementById('s-script').textContent);

    alimenta(CATALOGO);
  }

  function verificarCatalogoForaDoContrato() {
    const desde = contaLog();
    alimenta({ tipo: CONTRATO.mensagens.catalogo, versao: '3.0.0', macros: 'nao_e_lista' });
    const novas = novasLinhas(desde);
    ok('onCatalogo: macros fora de lista vira erro no log',
      novas.some(t => t.includes('Catálogo sem a lista de macros')),
      novas.join(' | '));
    ok('onCatalogo: macros fora de lista limpa a lista da barra',
      macros.length === 0, `macros=${macros.length}`);
  }

  function verificarMensagemForaDoContrato() {
    const desde = contaLog();
    alimenta({ tipo: 'mensagem_que_nao_existe' });
    ok('ahk.receive: tipo fora do contrato vira erro no log',
      novasLinhas(desde).some(t => t.includes('Mensagem fora do contrato')),
      novasLinhas(desde).join(' | '));

    const desde2 = contaLog();
    alimenta({ mensagem: 'sem tipo' });
    ok('ahk.receive: mensagem sem tipo vira erro no log',
      novasLinhas(desde2).some(t => t.includes('sem a chave "tipo"')),
      novasLinhas(desde2).join(' | '));
  }

  function verificarOnRegistro() {
    const desdeNivel = contaLog();
    alimenta({ tipo: CONTRATO.mensagens.registro, nivel: 'banana', mensagem: 'registro com nivel invalido' });
    ok('onRegistro: nivel fora do contrato vira erro no log',
      novasLinhas(desdeNivel).some(t => t.includes('nível fora do contrato')),
      novasLinhas(desdeNivel).join(' | '));

    const desdeMensagem = contaLog();
    alimenta({ tipo: CONTRATO.mensagens.registro, nivel: CONTRATO.niveis_registro.aviso });
    ok('onRegistro: registro sem mensagem vira erro no log',
      novasLinhas(desdeMensagem).some(t => t.includes('chave "mensagem"')),
      novasLinhas(desdeMensagem).join(' | '));

    const desdeBoa = contaLog();
    alimenta({ tipo: CONTRATO.mensagens.registro, nivel: CONTRATO.niveis_registro.erro, mensagem: 'registro valido' });
    ok('onRegistro: registro valido escreve a mensagem',
          novasLinhas(desdeBoa).some(t => t.includes('registro valido')),
      novasLinhas(desdeBoa).join(' | '));

    const textoLongo = `Conta 13296083 recusada pela tela: ${'motivo '.repeat(30)}`;
    const linhasLongas = ['e', 'w', 'i'].map(tipo => {
      appendLog(textoLongo, tipo);
      return document.getElementById('log').lastElementChild;
    });
    const fonteBase = Number.parseFloat(getComputedStyle(document.getElementById('log')).fontSize);
    ok('log: erro, aviso e informativo longos cabem em uma linha',
      linhasLongas.every(linha => linha.textContent.includes(textoLongo)
        && linha.scrollWidth <= linha.clientWidth
        && Number.parseFloat(getComputedStyle(linha).fontSize) < fonteBase
        && getComputedStyle(linha).whiteSpace === 'nowrap'),
      linhasLongas.map(linha =>
        `scrollWidth=${linha.scrollWidth}, clientWidth=${linha.clientWidth}, fonte=${getComputedStyle(linha).fontSize}`
      ).join(' | '));

    appendLog('mensagem um\nmensagem dois', 'i');
    const linhaNormal = document.getElementById('log').lastElementChild;
    ok('log: quebra de linha em mensagem comum vira espaço',
      !linhaNormal.innerHTML.includes('<br>')
        && linhaNormal.textContent.includes('mensagem um mensagem dois'));
  }

  function verificarFim() {
    setRunning(true);
    const desde = contaLog();
    alimenta(FIM_ITEM_INVALIDO);
    const novas = novasLinhas(desde);

    ok('onFim: destrava a tela mesmo com fim defeituoso', running === false);
    ok('problemasDoFim: resumo que nao e texto',
      novas.some(t => t.includes('resumo não é texto')),
      novas.join(' | '));
    ok('problemaNoItemDoFim: item nulo é recusado',
      novas.some(t => t.includes('posição 0 não é uma definição')),
      novas.join(' | '));
    ok('problemaNoItemDoFim: item sem rotulo nem mensagem é recusado',
      novas.some(t => t.includes('posição 1 sem rótulo ou mensagem')),
      novas.join(' | '));
    ok('problemaNoItemDoFim: item sem mensagem é recusado',
      novas.some(t => t.includes('posição 2 sem rótulo ou mensagem')),
      novas.join(' | '));
    ok('problemaNoItemDoFim: item sem rotulo é recusado',
      novas.some(t => t.includes('posição 3 sem rótulo ou mensagem')),
      novas.join(' | '));

    const desdeLista = contaLog();
    alimenta(FIM_SEM_LISTA);
    ok('problemasDoFim: itens fora de lista',
      novasLinhas(desdeLista).some(t => t.includes('itens não é uma lista')),
      novasLinhas(desdeLista).join(' | '));

    const desdeCategoria = contaLog();
    alimenta({ tipo: CONTRATO.mensagens.fim, categoria: 'banana', resumo: 'fim com categoria invalida' });
    ok('onFim: categoria fora do contrato vira erro no log',
      novasLinhas(desdeCategoria).some(t => t.includes('Categoria fora do contrato')),
      novasLinhas(desdeCategoria).join(' | '));

    alimenta({
      tipo: CONTRATO.mensagens.fim,
      categoria: CONTRATO.categorias_fim.erro,
      resumo: 'Falha fatal\nDetalhe da falha',
      itens: []
    });
    const linhaFatal = document.getElementById('log').lastElementChild;
    ok('onFim: erro fatal preserva as linhas da mensagem',
      linhaFatal.classList.contains('ll-fatal') && linhaFatal.innerHTML.includes('<br>'));
  }

  function verificarOrdemDeSeveridade() {
    const desde = contaLog();
    alimenta({
      tipo: CONTRATO.mensagens.fim,
      categoria: CONTRATO.categorias_fim.ok_com_avisos,
      resumo: 'ordem de severidade',
      itens: [
        { rotulo: 'Informativo', mensagem: 'i', nivel: CONTRATO.niveis_item.informativo },
        { rotulo: 'Exige acao', mensagem: 'a', nivel: CONTRATO.niveis_item.exige_acao },
        { rotulo: 'Aviso', mensagem: 'v', nivel: CONTRATO.niveis_item.aviso }
      ]
    });
    const novas = novasLinhas(desde);
        const posExige = novas.findIndex(t => t.includes('Exige acao'));
        const posAviso = novas.findIndex(t => t.includes('Aviso'));
        const posInfo = novas.findIndex(t => t.includes('Informativo'));
    ok('ordemDeChegada: itens aparecem como enviados, sem forcar erros no topo',
      posInfo !== -1 && posExige !== -1 && posAviso !== -1 &&
      posInfo < posExige && posExige < posAviso,
      `info=${posInfo} exige=${posExige} aviso=${posAviso}`);
  }

  // O cabeçalho da lista de itens vem do catálogo; sem ele, a tela usa o mesmo
  // padrão do arquivo de log. O texto fixo da Baixa deixou de existir.
  function verificarCabecalhoDosItens() {
    const itens = [{ rotulo: 'Item', mensagem: 'm', nivel: CONTRATO.niveis_item.informativo }];
    const fim = () => alimenta({
      tipo: CONTRATO.mensagens.fim,
      categoria: CONTRATO.categorias_fim.ok,
      resumo: 'cabecalho dos itens',
      itens
    });

    // O cenário anterior deixa um catálogo fora do contrato na tela; sem um
    // catálogo válido `selectScript` não acha o macro e `current` fica vazio.
    alimenta(CATALOGO);
    selectScript('exemplo_com_cabecalho');
    const desdeProprio = contaLog();
    fim();
    const comProprio = novasLinhas(desdeProprio);
    ok('cabecalhoDosItens: usa o cabeçalho do catálogo, uma vez, antes dos itens',
      comProprio.filter(t => t.includes('COLUNA A | COLUNA B')).length === 1 &&
      comProprio.findIndex(t => t.includes('COLUNA A | COLUNA B')) <
        comProprio.findIndex(t => t.includes('Item | m')),
      comProprio.join(' | '));

    selectScript('exemplo_sem_parametros');
    const desdePadrao = contaLog();
    fim();
    const comPadrao = novasLinhas(desdePadrao);
    ok('cabecalhoDosItens: sem cabeçalho no catálogo usa id e rótulo da categoria',
      comPadrao.some(t => t.includes('exemplo_sem_parametros | Concluído')) &&
      !comPadrao.some(t => t.includes('COLUNA A')),
      comPadrao.join(' | '));

    alimenta({ ...CATALOGO, macros: [EXEMPLO_COM_CABECALHO] });
    ok('cabecalhoDosItens: catálogo reenviado zera a seleção', current === null);
    const desdeSemMacro = contaLog();
    fim();
    const semMacro = novasLinhas(desdeSemMacro);
    ok('cabecalhoDosItens: sem macro selecionado não escreve cabeçalho, mas escreve os itens',
      semMacro.some(t => t.includes('Item | m')) &&
      !semMacro.some(t => t.includes('COLUNA A') || t.includes('| Concluído')),
      semMacro.join(' | '));

    ok('cabecalhoDosItens: o texto fixo da Baixa não aparece em nenhuma linha',
      !linhasLog().some(t => t.includes('PROTOCOLO OU REMESSA')));

    alimenta(CATALOGO);
    selectScript('exemplo_com_cabecalho');
    runScript();
    alimenta(CATALOGO);
    const desdeRecarga = contaLog();
    fim();
    ok('cabecalhoDosItens: recarga do catálogo durante execução preserva cabeçalho',
      novasLinhas(desdeRecarga).some(t => t.includes('COLUNA A | COLUNA B')),
      novasLinhas(desdeRecarga).join(' | '));
  }

  function verificarSeparadoresTextuais() {
    alimenta(CATALOGO);
    selectScript('exemplo_com_cabecalho');
    const desde = contaLog();
    alimenta({
      tipo: CONTRATO.mensagens.fim,
      categoria: CONTRATO.categorias_fim.ok,
      resumo: 'separadores textuais',
      itens: [
        { rotulo: '518330 | 3348025', mensagem: 'primeiro', nivel: CONTRATO.niveis_item.informativo },
        { rotulo: '— | 3348026', mensagem: 'problema do protocolo', nivel: CONTRATO.niveis_item.aviso },
        { rotulo: '518330 | 3348027', mensagem: 'mesma remessa', nivel: CONTRATO.niveis_item.informativo },
        { rotulo: '518331 | 3348028', mensagem: 'outra remessa', nivel: CONTRATO.niveis_item.informativo },
        { rotulo: '518330 | 3348029', mensagem: 'recusa na mesma remessa', nivel: CONTRATO.niveis_item.exige_acao }
      ]
    });
    const novas = novasLinhas(desde);
    const grupos = Array.from(document.querySelectorAll('#log > div.ll-grupo-titulo'))
      .filter(grupo => novas.includes(grupo.textContent));
    const titulos = grupos.map(grupo => grupo.dataset.grupo);
    const posSeparador = novas.findIndex(t => t.includes('------ Remessa 518330 ------'));
    const posOutroSeparador = novas.findIndex(t => t.includes('------ Remessa 518331 ------'));
    const fundoLog = getComputedStyle(document.getElementById('log')).backgroundColor;
    ok('separadoresDosItens: itens de uma remessa ficam juntos e problemas de protocolo ficam no topo',
      titulos.join('|') === 'Remessa 518330|Remessa 518331' &&
      novas.filter(t => t.includes('------ Remessa 518330 ------')).length === 1 &&
      novas.some(t => t.includes('------ Remessa 518330 ------')) &&
      novas.some(t => t.includes('------ Remessa 518331 ------')) &&
      novas.findIndex(t => t.includes('problema do protocolo')) < posSeparador &&
      novas.findIndex(t => t.includes('recusa na mesma remessa')) > posSeparador &&
      novas.findIndex(t => t.includes('primeiro')) > posSeparador &&
      novas.findIndex(t => t.includes('mesma remessa')) < posOutroSeparador &&
      posOutroSeparador > posSeparador &&
      grupos.every(grupo =>
        !grupo.querySelector('.lt') &&
        getComputedStyle(grupo).color !== fundoLog &&
        getComputedStyle(grupo).marginTop === '0px' &&
        getComputedStyle(grupo).paddingTop === '0px' &&
        getComputedStyle(grupo).marginBottom === '2px' &&
        grupo.nextElementSibling?.textContent.includes(' | ')
      ),
      `grupos=${titulos.join('|')} linhas=${novas.join(' | ')}`);
  }

  // O teto de linhas da tela. Com o log acumulando entre execuções, os 2000
  // viraram o limite real e não um número decorativo: o que for descartado
  // sai com o aviso de linha fixa. Este cenário enche o log de verdade.
  // Ele roda por último de propósito — os outros medem por índice de linha.
  // `linhasLog()` devolve o `textContent` de cada div, e ele inclui o
  // `[HH:mm:ss]` que `appendLog` prefixa; a comparação é por substring.
  const algumaLinha = (texto) => linhasLog().some(t => t.includes(texto));
  // `includes` casa "enchimento 1" dentro de "enchimento 1500"; o fim da linha
  // é o que separa uma linha da outra.
  const terminaEm = (texto) => linhasLog().some(t => t.endsWith(texto));

  // Item malformado no catálogo não pode virar "undefined" na sidebar nem
  // impedir os válidos de aparecer. O filtro é local à sidebar: o restante do
  // catálogo continua sendo aceito pelo caminho normal de `onCatalogo`.
  function verificarSidebarToleraItemMalformado() {
    alimenta({
      ...CATALOGO,
      macros: [
        EXEMPLO_SEM_PARAMETROS,
        null,
        { id: 'sem_nome', categoria: 'Exemplo' },
        { id: 'sem_categoria', nome: 'Sem categoria' },
        { categoria: 'Exemplo', nome: 'Sem id' }
      ]
    });
    const lista = document.getElementById('script-list');
    const itens = [...lista.querySelectorAll('.s-item')];
    ok('renderSidebar: item malformado é ignorado',
      itens.length === 1 && itens[0].textContent === 'Sem parâmetros',
      `itens=${itens.length} texto=${lista.textContent}`);
    ok('renderSidebar: nenhum undefined no lugar do item malformado',
      !lista.textContent.includes('undefined'),
      lista.textContent);

    alimenta(CATALOGO);
    const depois = [...document.querySelectorAll('#script-list .s-item')].length;
    ok('renderSidebar: catálogo válido reenviado volta com todos os itens',
      depois === CATALOGO.macros.length,
      `itens=${depois} esperado=${CATALOGO.macros.length}`);
  }

  function verificarTetoDeLinhas() {
    const area = document.getElementById('log');
    const linhaMaisAntiga = linhasLog()[0];
    const aEncher = TETO_LINHAS + 50;
    for (let i = 1; i <= aEncher; i++) appendLog(`enchimento ${i}`, 'i');

    const marcadores = area.querySelectorAll('.l-marcador');
    ok('teto: o log para em 2000 linhas mais o marcador fixo',
      area.childElementCount === TETO_LINHAS + 1 && marcadores.length === 1,
      `linhas=${area.childElementCount} marcadores=${marcadores.length}`);
    ok('teto: o aviso de linhas removidas e a linha fixa',
      marcadores[0]?.textContent === '… linhas anteriores removidas',
      marcadores[0]?.textContent);
    ok('teto: a linha mais antiga de antes foi descartada',
      !linhasLog().includes(linhaMaisAntiga), linhaMaisAntiga);
    ok('teto: o que ficou sao as linhas mais recentes',
      terminaEm(`enchimento ${aEncher}`)
      && terminaEm(`enchimento ${aEncher - 5}`)
      && !terminaEm('enchimento 1'),
      `encheu ate=${aEncher}`);
    ok('teto: o marcador fica na posicao 0',
      area.children[0]?.className === 'l-marcador', area.children[0]?.className);

    for (let i = 1; i <= 10; i++) appendLog(`depois do teto ${i}`, 'i');
    ok('teto: novas linhas nao criam segundo marcador nem estouram o teto',
      area.querySelectorAll('.l-marcador').length === 1 &&
      area.childElementCount === TETO_LINHAS + 1 &&
      algumaLinha('depois do teto 10'),
      `linhas=${area.childElementCount} marcadores=${area.querySelectorAll('.l-marcador').length}`);
  }

  function verificarAppendLogSempreVaiAoFim() {
    const area = document.getElementById('log');
    for (let i = 1; i <= 100; i++) appendLog(`historico ${i}`, 'i');
    area.scrollTop = 0;
    const estavaNoHistorico = area.scrollHeight > area.clientHeight && area.scrollTop === 0;

    appendLog('linha mais recente', 'i');
    const distanciaDoFim = area.scrollHeight - area.clientHeight - area.scrollTop;
    ok('appendLog: rola ao fim mesmo quando operador esta no historico',
      estavaNoHistorico && distanciaDoFim <= 1,
      `distancia=${distanciaDoFim} scrollHeight=${area.scrollHeight} clientHeight=${area.clientHeight}`);
  }

  function verificarFimRolaAposInserirGrupo() {
    const area = document.getElementById('log');
    const categorias = [
      CONTRATO.categorias_fim.ok,
      CONTRATO.categorias_fim.ok_com_avisos,
      CONTRATO.categorias_fim.erro,
      CONTRATO.categorias_fim.parado
    ];

    for (const categoria of categorias) {
      clearLog();
      alimenta(CATALOGO);
      selectScript('exemplo_com_cabecalho');
      for (let i = 1; i <= 40; i++) appendLog(`historico ${i}`, 'i');

      alimenta({
        tipo: CONTRATO.mensagens.fim,
        categoria,
        resumo: `fim ${categoria}`,
        itens: [
          { rotulo: 'Grupo inicial | 100', mensagem: 'item inicial', nivel: CONTRATO.niveis_item.informativo },
          { rotulo: 'Grupo final | 200', mensagem: 'ultima linha', nivel: CONTRATO.niveis_item.informativo }
        ]
      });

      const distanciaDoFim = area.scrollHeight - area.clientHeight - area.scrollTop;
      ok(`onFim ${categoria}: rola ao fim depois de inserir cabecalho do ultimo grupo`,
        area.lastElementChild?.textContent.includes('ultima linha') && distanciaDoFim <= 1,
        `distancia=${distanciaDoFim} scrollHeight=${area.scrollHeight} clientHeight=${area.clientHeight}`);
    }
  }

  function verificarRotuloComListaLonga() {
    const info = CONTRATO.niveis_item.informativo;
    const desde = contaLog();
    alimenta({
      tipo: CONTRATO.mensagens.fim,
      categoria: CONTRATO.categorias_fim.ok,
      resumo: 'rotulo com lista longa',
      itens: [
        { rotulo: '900 | 3338055, 3338056, 3338057, 3338058, 3338059', mensagem: 'cinco', nivel: info },
        { rotulo: '901 | 3338055, 3338056, 3338057, 3338058', mensagem: 'quatro', nivel: info },
        { rotulo: '902 | 3338055, 3338056, 3338057', mensagem: 'tres', nivel: info },
        { rotulo: '903 | 3338055', mensagem: 'um', nivel: info },
        { rotulo: '904 | a, b, c, d', mensagem: 'texto livre', nivel: info },
        { rotulo: 'Somente rotulo longo', mensagem: 'sem coluna', nivel: info }
      ]
    });
    const novas = novasLinhas(desde).join('\n');
    ok('rotulo: 5 numeros mostram 3 e reticencias',
      novas.includes('900 | 3338055, 3338056, 3338057, … | cinco'), novas);
    ok('rotulo: 4 numeros mostram 3 e reticencias',
      novas.includes('901 | 3338055, 3338056, 3338057, … | quatro'), novas);
    ok('rotulo: 3 numeros ficam inteiros, sem reticencias',
      novas.includes('902 | 3338055, 3338056, 3338057 | tres'), novas);
    ok('rotulo: 1 numero fica inteiro',
      novas.includes('903 | 3338055 | um'), novas);
    ok('rotulo: lista que nao e so de numeros nao e cortada',
      novas.includes('904 | a, b, c, d | texto livre'), novas);
    ok('rotulo: sem segunda coluna nao e alterado',
      novas.includes('Somente rotulo longo | sem coluna'), novas);
    ok('rotulo: o numero cortado nao aparece na UI',
      !novas.includes('3338058, 3338059'), novas);
  }

  function publicar() {
    const pre = document.createElement('pre');
    pre.id = '__harness__';
    pre.textContent = JSON.stringify(resultado);
    document.body.appendChild(pre);
  }

  // O `setTimeout` existe porque `selectScript` só acha o macro depois que a
  // sidebar foi desenhada; sem o primeiro quadro, a lista ainda está vazia.
  document.addEventListener('DOMContentLoaded', () => {
    setTimeout(() => {
      try {
        verificarProblemasDoManifesto();
        alimenta(CATALOGO);
        // O macro por valor entra num segundo catálogo: é o mesmo caminho que
        // o host percorre ao recarregar a UI com um catálogo novo.
        alimenta({ ...CATALOGO, macros: [...CATALOGO.macros, EXEMPLO_VALOR] });
        verificarRelacoesEntreCampos();
        verificarRelacoesPorValor();
        verificarAoMenosUm();
        verificarLayoutLogEMesmaLinha();
        verificarNavegacaoCamposComEnter();
        verificarBotoesDaJanela();
        verificarPodeExecutar();
        verificarLogEntreExecucoes();
        verificarLimparSelecao();
        verificarCatalogoForaDoContrato();
        verificarMensagemForaDoContrato();
        verificarOnRegistro();
        verificarFim();
        verificarOrdemDeSeveridade();
        verificarCabecalhoDosItens();
        verificarSeparadoresTextuais();
        verificarAppendLogSempreVaiAoFim();
        verificarFimRolaAposInserirGrupo();
        verificarRotuloComListaLonga();
        verificarSidebarToleraItemMalformado();
        // Deve rodar por último: ao atingir o teto, log deixa de crescer.
        verificarTetoDeLinhas();
      } catch (erro) {
        resultado.passos.push({
          nome: 'harness: excecao',
          ok: false,
          detalhe: String(erro && erro.message ? erro.message : erro)
        });
        resultado.falhas++;
      }
      publicar();
    }, 300);
  });
})();