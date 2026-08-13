library(shiny)
library(bslib)

# Rótulo (com ícone de loading em HTML) usado como opção inicial do select
# "Etapa de Aprovação", antes dos dados do Pipefy chegarem. Assim que a busca
# no servidor termina, ele é substituído pelas opções reais (updateVirtualSelect
# em server.R) — nenhuma chamada nova, só um placeholder mais claro.
select_loading_label <- as.character(
  tagList(icon("spinner", class = "fa-spin"), " Carregando opções...")
)

js <- "
$(document).ready(function(){
  var $justifique = $('#justifique');

  // Garante que o painel esteja oculto ao carregar a página
  $justifique.hide();

  $justifique.on('show', function(){
    var $this = $(this);
    if (!$this.is(':visible')) { // Só anima se estiver oculto
      $this.hide().show(500);
    }
  }).on('hide', function(){
    var $this = $(this);
    setTimeout(function(){
      $this.show().hide(500);
    });
  });
});
"

# CSS com os tokens do BR MED Design System (cores, tipografia, espaçamento,
# raio, sombra), aplicado ao header e à coluna esquerda (filtros). A coluna
# direita (reactable com os dados do Pipefy) só ganha a moldura/cartão em
# volta — o conteúdo da tabela em si não é alterado aqui.
app_theme_css <- "
  @font-face {
    font-family: 'Work Sans';
    src: url('fonts/WorkSans-SemiBold.otf') format('opentype');
    font-weight: 600;
  }
  @font-face {
    font-family: 'Work Sans';
    src: url('fonts/WorkSans-Regular.otf') format('opentype');
    font-weight: 400;
  }
  @font-face {
    font-family: 'Roboto';
    src: url('fonts/Roboto-Regular.ttf') format('truetype');
    font-weight: 400;
  }
  @font-face {
    font-family: 'Roboto';
    src: url('fonts/Roboto-Medium.ttf') format('truetype');
    font-weight: 500;
  }

  :root {
    --brand-navy: #193B4F;
    --brand-teal: #007891;
    --teal-700: #006276;
    --teal-100: #E0EFF2;
    --text-strong: #193B4F;
    --text-muted: #767A7B;
    --border-subtle: #DFE0E2;
    --border-default: #BFC3C6;
    --surface-page: #F3F3F3;
    --surface-card: #FFFFFF;
    --focus-ring: 0 0 0 3px rgba(0, 120, 145, 0.30);
    --radius-sm: 6px;
    --radius-lg: 16px;
    --shadow-xs: 0 1px 2px rgba(25, 59, 79, 0.06);
    --shadow-sm: 0 1px 3px rgba(25, 59, 79, 0.10), 0 1px 2px rgba(25, 59, 79, 0.06);
  }

  html, body {
    max-width: 100%;
    overflow-x: hidden;
  }

  body {
    background: var(--surface-page);
    font-family: 'Roboto', 'Helvetica Neue', Arial, sans-serif;
    color: var(--text-strong);
    padding-top: 20px;
  }

  /* ---------- header (só os logos, centralizados) ---------- */

  .brmed-app-header {
    display: flex;
    align-items: center;
    justify-content: center;
    flex-wrap: wrap;
    row-gap: 8px;
    column-gap: 18px;
    background: var(--brand-navy);
    border-radius: var(--radius-lg);
    box-shadow: var(--shadow-sm);
    padding: 20px 28px;
    margin: 0 0 20px;
  }

  .brmed-app-header img.brmed-logo { height: 87px; width: auto; }

  /* Mesmo reforço de traço usado no login: o logo Concremat (ícone outline
     + fonte mais leve) lê mais fraco que o BR MED, mesmo em altura parecida. */
  .brmed-app-header img.concremat-logo {
    height: 90px;
    filter:
      drop-shadow(0 0 0.5px #fff)
      drop-shadow(0 0 0.5px #fff);
  }

  .brmed-app-header-divider {
    width: 1px;
    height: 44px;
    background: rgba(255, 255, 255, 0.25);
  }

  /* ---------- título de seção, abaixo do header ---------- */

  .brmed-section-title {
    font-family: 'Work Sans', sans-serif;
    font-weight: 600;
    font-size: 24px;
    color: var(--text-strong);
    margin: 4px 4px 20px;
  }

  @media (max-width: 640px) {
    .brmed-app-header {
      padding: 16px 20px;
      column-gap: 12px;
    }
    .brmed-app-header img.brmed-logo { height: 57px; width: auto; }
    .brmed-app-header img.concremat-logo { height: 60px; }
    .brmed-app-header-divider { height: 30px; }
    .brmed-section-title { font-size: 19px; }
  }

  /* ---------- cartões (sidebar / conteúdo) ---------- */

  .brmed-card {
    background: var(--surface-card);
    border: 1px solid var(--border-subtle);
    border-radius: var(--radius-lg);
    box-shadow: var(--shadow-sm);
    padding: 24px;
  }

  /* ---------- filtro de etapa (radio) ---------- */

  .brmed-filter-radio .shiny-options-group {
    display: flex;
    flex-wrap: wrap;
    column-gap: 20px;
    row-gap: 6px;
    margin: 0;
  }

  .brmed-filter-radio .radio-inline {
    display: flex;
    align-items: center;
    gap: 6px;
    margin: 0;
    padding: 0;
    font-family: 'Roboto', sans-serif;
    font-weight: 400;
    font-size: 14px;
    color: var(--text-strong);
  }

  .brmed-filter-radio input[type='radio'] {
    accent-color: var(--brand-teal);
    width: 15px;
    height: 15px;
    margin: 0;
    position: static;
    flex: 0 0 auto;
  }

  .brmed-field-label {
    font-family: 'Roboto', sans-serif;
    font-weight: 500;
    font-size: 13px;
    color: var(--text-strong);
    margin: 0 0 8px;
  }

  /* ---------- botões ---------- */

  .brmed-card .btn-default {
    font-family: 'Work Sans', sans-serif;
    font-weight: 600;
    border-radius: var(--radius-sm);
    border: 1px solid var(--border-default);
    background: var(--surface-card);
    color: var(--text-strong);
  }

  .brmed-card .btn-default:hover {
    background: var(--surface-page);
  }

  .brmed-card #buscar {
    background: var(--brand-teal);
    border-color: var(--brand-teal);
    color: #fff;
  }

  .brmed-card #buscar:hover {
    background: var(--teal-700);
    border-color: var(--teal-700);
  }

  .brmed-card #enviar {
    background: var(--brand-teal);
    border-color: var(--brand-teal);
    color: #fff;
    font-family: 'Work Sans', sans-serif;
    font-weight: 600;
    border-radius: var(--radius-sm);
    padding: 8px 18px;
  }

  .brmed-card #enviar:hover {
    background: var(--teal-700);
    border-color: var(--teal-700);
  }

  .brmed-card textarea.form-control {
    border: 1px solid var(--border-default);
    border-radius: var(--radius-sm);
    font-family: 'Roboto', sans-serif;
  }

  .brmed-card textarea.form-control:focus {
    border-color: var(--brand-teal);
    box-shadow: var(--focus-ring);
  }

  /* ---------- select moderno (virtual-select) ---------- */

  .vscomp-toggle-button {
    border: 1px solid var(--border-default) !important;
    border-radius: var(--radius-sm) !important;
    font-family: 'Roboto', sans-serif !important;
    min-height: 40px !important;
  }

  .vscomp-wrapper.vscomp-popup-active .vscomp-toggle-button {
    border-color: var(--brand-teal) !important;
    box-shadow: var(--focus-ring);
  }

  .vscomp-dropbox {
    border-radius: var(--radius-sm) !important;
    border: 1px solid var(--border-subtle) !important;
    box-shadow: var(--shadow-sm) !important;
    overflow: hidden;
  }

  .vscomp-search-input {
    font-family: 'Roboto', sans-serif !important;
    border-radius: var(--radius-sm) !important;
  }

  .vscomp-options-container {
    max-height: 260px !important;
  }

  .vscomp-option {
    font-family: 'Roboto', sans-serif !important;
    font-size: 14px !important;
  }

  .vscomp-option:hover,
  .vscomp-option.focused {
    background: var(--teal-100) !important;
  }

  .vscomp-option.checked {
    background: var(--teal-100) !important;
    color: var(--teal-700) !important;
  }

  .vscomp-option-group-title {
    font-family: 'Work Sans', sans-serif !important;
    font-weight: 600 !important;
    color: var(--text-muted) !important;
  }

  /* ---------- coluna direita: só a moldura, tabela intocada ---------- */

  .brmed-content-card {
    background: var(--surface-card);
    border: 1px solid var(--border-subtle);
    border-radius: var(--radius-lg);
    box-shadow: var(--shadow-sm);
    padding: 20px;
    min-height: 100%;
  }

  /* ---------- estado vazio (antes de fazer uma busca) ---------- */

  .brmed-empty-state {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    text-align: center;
    padding: 72px 32px;
    color: var(--text-muted);
  }

  .brmed-empty-state-icon {
    width: 56px;
    height: 56px;
    border-radius: 50%;
    background: var(--teal-100);
    color: var(--brand-teal);
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 22px;
    margin-bottom: 20px;
  }

  .brmed-empty-state h3 {
    font-family: 'Work Sans', sans-serif;
    font-weight: 600;
    font-size: 17px;
    color: var(--text-strong);
    margin: 0 0 8px;
  }

  .brmed-empty-state p {
    font-family: 'Roboto', sans-serif;
    font-size: 14px;
    max-width: 340px;
    margin: 0;
  }
"

ui <- fluidPage(
  tags$head(
    tags$script(HTML(js)),
    tags$style(HTML(app_theme_css))
  ),

  div(
    class = "brmed-app-header",
    img(src = "img/brmed-vertical-white.png", alt = "BR MED", class = "brmed-logo"),
    div(class = "brmed-app-header-divider"),
    img(src = "img/logo-concremat-white.png", alt = "Concremat", class = "concremat-logo")
  ),

  h2("Aprovação Documental", class = "brmed-section-title"),

  sidebarLayout(
    sidebarPanel(
      width = 5,
      class = "brmed-card",
      div(
        style = "margin: 0 0 16px;",
        p("Filtrar por etapa", class = "brmed-field-label"),
        div(
          class = "brmed-filter-radio",
          radioButtons(
            inputId = "etapa_filtro",
            label = NULL,
            choices = c("Todos", "Aprovação PGR", "Aprovação PCMSO"),
            selected = "Todos",
            inline = TRUE
          )
        )
      ),

      div(
        style = "display: flex; justify-content: space-between; align-items: end; flex-wrap: wrap;",
        div(
          style = "display: flex; column-gap: 10px; align-items: end; flex-wrap: nowrap; width: 100%;",
          div(
            style = "display: flex; flex-direction: column; align-items: start; margin: 0; flex: 1 1 auto; min-width: 0; max-width: 380px;",
            p("Etapa de Aprovação", class = "brmed-field-label"),
            shinyWidgets::virtualSelectInput(
              inputId = "card_id",
              label = NULL,
              choices = setNames(list(NULL), select_loading_label),
              multiple = FALSE,
              search = TRUE,
              optionsCount = 8,
              disableOptionGroupCheckbox = FALSE,
              dropboxWrapper = "body",
              html = TRUE,
              width = "100%"
            )
          ),
          actionButton(
            "buscar",
            "",
            icon = icon("search"),
            style = "font-size: 12px; margin-bottom: 17px; flex: 0 0 auto;"
          )
        ),

        div(
          style = "margin-top: 15px;",

          conditionalPanel(
            condition ="output.tabela_visivel == true",
            shiny::downloadButton(
              outputId = "download_arquivo",label = "Baixar Arquivo",
              style = " font-size: 12px; margin-bottom: 17px;"
            )
          )

        )
      ),


      div(
        style = "display: flex; flex-direction: column;",

        conditionalPanel(
          id = "justifique",
          condition = "input.resposta2 == 'Não'",
          style = "display: flex; flex-direction: column;",
          div(
            style = "display: flex; flex-direction: column; align-items: start;",
            p("Justificar Resposta", class = "brmed-field-label"),
            textAreaInput(
              width = "100%",
              inputId = "resposta_reprovada",
              label = NULL,
              resize = "none"
            )
          ),
          div(
            style = "max-height: 75px;",
            fileInput(
              inputId = "file_upload",
              label = "Anexar arquivo" ,
              multiple = T,
              placeholder = "Selecione um arquivo",
              capture = T,
              buttonLabel = "Buscar"
            )
          )
        ),

        div(
          style = "display: flex; justify-content: space-between; align-items: center;",
          conditionalPanel(
            condition = "output.tabela_visivel == true",
            style = "display: flex; flex-direction: column; align-items: start; width: 200px; font-size: 15px;",
            p("Documento Aprovado:", class = "brmed-field-label"),

            column(
              width = 5,
              shiny::radioButtons("resposta2", NULL, c("Sim", "Não"), selected = character(0))
            )
          ),
          conditionalPanel(
            condition = "input.resposta2 != null",
            div(
              style = "margin-right: 20px;",
              actionButton("enviar", "Enviar Resposta")
            )
          )
        )
      )
    ),

    mainPanel(
      width = 7,
      div(
        class = "brmed-content-card",
        textOutput("card_error"),
        conditionalPanel(
          condition = "output.tabela_visivel != true",
          div(
            class = "brmed-empty-state",
            div(class = "brmed-empty-state-icon", icon("search")),
            h3("Nenhum documento selecionado"),
            p("Escolha a etapa de aprovação e o card ao lado, em \"Etapa de Aprovação\", e clique no botão de busca para ver as informações aqui.")
          )
        ),
        reactable::reactableOutput("tabela")
      )
    )
  ),

)
