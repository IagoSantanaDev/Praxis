---
name: Praxis
description: Console operacional discreto para automação de faturamento hospitalar.
colors:
  charcoal: "#171B20"
  charcoal-raised: "#1F242B"
  charcoal-rule: "#2C333C"
  work-surface: "#EBE9E0"
  surface-dot: "#DDDACE"
  divider: "#DEDCD3"
  text: "#1B1F23"
  text-muted: "#6D716F"
  text-inverse: "#E7E6E1"
  text-inverse-muted: "#8B9099"
  accent-green: "#1F6F5C"
  accent-green-dark: "#154F41"
  accent-green-wash: "#E4EFEC"
  field-surface: "#F7F6F1"
  field-rule: "#666A66"
  amber: "#B8792B"
  error-red: "#A63A2E"
  error-wash: "#F5E2DF"
  log-time: "#5B626C"
  log-ok: "#5FB89B"
  log-info: "#7AA7D9"
  log-warn: "#D9A857"
  log-error: "#D97A6C"
typography:
  title:
    fontFamily: "Segoe UI, Noto Sans, system-ui, sans-serif"
    fontSize: "15px"
    fontWeight: 600
    lineHeight: 1.2
  body:
    fontFamily: "Segoe UI, Noto Sans, system-ui, sans-serif"
    fontSize: "13px"
    fontWeight: 400
    lineHeight: 1.4
  label:
    fontFamily: "Segoe UI, Noto Sans, system-ui, sans-serif"
    fontSize: "12px"
    fontWeight: 600
    lineHeight: 1.4
  metadata:
    fontFamily: "Segoe UI, Noto Sans, system-ui, sans-serif"
    fontSize: "11px"
    fontWeight: 400
    lineHeight: 1.4
  mono:
    fontFamily: "Cascadia Mono, Consolas, Courier New, monospace"
    fontSize: "11px"
    fontWeight: 400
    lineHeight: 1.4
rounded:
  sm: "4px"
spacing:
  sm: "8px"
  md: "12px"
  lg: "14px"
components:
  button-primary:
    backgroundColor: "{colors.accent-green}"
    textColor: "#FFFFFF"
    rounded: "{rounded.sm}"
    padding: "0 12px"
    height: "30px"
  field-default:
    backgroundColor: "{colors.field-surface}"
    textColor: "{colors.text}"
    rounded: "0px"
    padding: "0 8px"
    height: "32px"
---

# Design System: Praxis

## 1. Overview

**Creative North Star: “Console de operação”**

Praxis acompanha faturamento hospitalar enquanto o operador trabalha no MV2000i. Interface serve à tarefa: parâmetros, estado da execução e resultado precisam ser fáceis de localizar sem deslocar atenção do MV.

A linguagem é direta, confiável e discreta. Densidade é funcional; agrupamento, contraste e uma única cor de ação dão estrutura. Não é uma tela promocional nem uma vitrine de marca.

**Key Characteristics:**
- Painel único com macros, parâmetros, log e resultado.
- Estado e avisos ficam visíveis sem navegação adicional.
- Controles simples, estáveis e legíveis.

## 2. Colors

Sinal verde em console neutro: verde marca ação e seleção; carvão sustenta navegação/log; superfície clara mantém foco nos parâmetros.

### Primary
- **Verde operacional** (`#1F6F5C`): ação primária, seleção e estado concluído.
- **Verde profundo** (`#154F41`): hover da ação primária.

### Neutral
- **Carvão** (`#171B20`): cabeçalho, barra lateral e log.
- **Carvão elevado** (`#1F242B`): hover e seleção da navegação.
- **Regra escura** (`#2C333C`): divisores sobre carvão.
- **Superfície de trabalho** (`#EBE9E0`): área de parâmetros.
- **Pontos da superfície** (`#DDDACE`): textura discreta do painel.
- **Divisor claro** (`#DEDCD3`): separadores sobre a área de trabalho.
- **Texto principal** (`#1B1F23`) e **texto secundário** (`#6D716F`): conteúdo e descrições.
- **Superfície de campo** (`#F7F6F1`) e **linha do campo** (`#666A66`): campos preenchidos e sublinhado visível.

### Semantic
- **Âmbar** (`#B8792B`): execução em andamento.
- **Vermelho** (`#A63A2E`) e **fundo de erro** (`#F5E2DF`): erro e parada.
- **Log**: hora `#5B626C`, sucesso `#5FB89B`, informação `#7AA7D9`, aviso `#D9A857`, erro `#D97A6C`.

## 3. Typography

**Display Font:** none; interface não usa tipografia de display.
**Body Font:** Segoe UI, Noto Sans, system-ui, sans-serif.
**Label/Mono Font:** Cascadia Mono, Consolas, Courier New, monospace for log and numeric fields.

**Character:** Familiar e funcional. Hierarquia usa tamanho e peso, sem títulos de escala editorial.

### Hierarchy
- **Title** (600, 15px, line-height 1.2): nome do macro.
- **Body** (400, 13px, line-height 1.4): texto e botões.
- **Label** (600, 12px, line-height 1.4): rótulos dos campos.
- **Metadata** (400, 11px): descrições, dicas e rodapé.
- **Mono** (400, 11px): log e dados numéricos.

## 4. Elevation

Sistema plano. Sem sombras; hierarquia vem de superfícies carvão/claras, divisores e estados de seleção. Campos recebem superfície própria, não cartão ou painel elevado.

**The Flat Console Rule.** Não adicionar sombra decorativa para separar elementos; usar superfície, borda e espaçamento existentes.

## 5. Components

### Buttons
- **Shape:** raio de 4px.
- **Primary:** verde operacional, texto branco, altura 30px e padding horizontal 12px.
- **Hover / Focus:** verde profundo no hover; foco visível com contorno verde.
- **Danger:** texto vermelho; hover com fundo de erro.
- **Ghost:** texto secundário, fundo claro no hover.

### Inputs / Fields
- **Style:** superfície `#F7F6F1`, texto `#1B1F23`, altura 32px, padding horizontal 8px, sublinhado `2px solid #666A66`.
- **Focus:** sublinhado verde e fundo verde claro.
- **Placeholder:** texto secundário `#6D716F`.
- **Disabled:** opacidade reduzida e cursor padrão durante execução.

### Navigation
- **Style:** barra lateral carvão de 172px; categorias em caixa alta pequena; item selecionado em carvão elevado, texto claro e indicador verde.
- **Interaction:** seleção por clique; não há navegação por teclado entre macros.

### Macro Header
- Nome usa 15px/600; descrição usa 12px secundário. Área superior após a barra de ações tem 16px de padding, mais 4px da folha.

### App Header
- Ícone de 32px sem moldura; nome e subtítulo alinhados ao centro verticalmente.

### Log
- Console carvão, tipografia monoespaçada de 11px, cores semânticas por nível e altura flexível.

## 6. Do's and Don'ts

### Do:
- **Do** manter contraste claro entre fundo de trabalho, campos e linha inferior.
- **Do** preservar foco visível, suporte a movimento reduzido e estados sem navegação extra.
- **Do** manter verde para ação/seleção, não como decoração generalizada.
- **Do** manter controles e espaçamento compactos para uso ao lado do MV.

### Don't:
- **Don't** transformar interface operacional em apresentação promocional.
- **Don't** usar campos ou texto de baixo contraste.
- **Don't** adicionar ornamento, sombras ou cartões sem necessidade funcional.
- **Don't** recolocar moldura ao redor do ícone do cabeçalho.
