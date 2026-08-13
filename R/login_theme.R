# Tela de login com a identidade visual da BR MED, aplicada por cima do
# módulo de autenticação do {shinymanager}. Baseado nos tokens de
# "BR MED Design System/" (cores, tipografia, espaçamento) e no layout de
# referência `ui_kits/portal/LoginScreen.jsx` (painel navy + formulário).
#
# O shinymanager não permite trocar a estrutura HTML do login, só injetar
# tags extras (head_auth / tags_top) e CSS — então replicamos o layout de
# duas colunas com um painel "hero" fixo à esquerda (via CSS) por cima do
# card de login que o pacote já renderiza.

login_head_auth <- tags$head(
  tags$link(rel = "icon", href = "img/brmed-horizontal-white.png"),
  tags$style(HTML("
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
      --care-blue-light: #9BD5E1;
      --text-strong: #193B4F;
      --text-muted: #767A7B;
      --border-default: #BFC3C6;
      --surface-page: #F3F3F3;
      --focus-ring: 0 0 0 3px rgba(0, 120, 145, 0.30);
      --radius-sm: 6px;
      --radius-lg: 16px;
      --shadow-lg: 0 12px 28px rgba(25, 59, 79, 0.14);
    }

    body { background: var(--surface-page); }

    /* Esconde os espaçadores padrão do shinymanager, controlamos o layout via flex */
    .panel-auth > br, .panel-auth > div[style*='height'] { display: none; }

    .panel-auth {
      background: var(--surface-page);
    }

    /* A mensagem nativa do shinymanager não atualiza dinamicamente dentro
       da mesma sessão (fica presa no texto de quando a sessão abriu) —
       escondida em favor da nossa própria área de mensagem (tags_bottom). */
    #auth-result_auth {
      display: none;
    }

    .panel-auth .row {
      display: flex;
      align-items: center;
      justify-content: center;
      min-height: 100vh;
      margin: 0 0 0 44%;
      width: 56%;
      box-sizing: border-box;
    }

    .panel-auth .col-sm-4.offset-md-4.col-sm-offset-4 {
      float: none;
      width: 100%;
      max-width: 380px;
      margin: 0;
      box-sizing: border-box;
    }

    .panel-auth .panel.panel-primary {
      border: none;
      border-radius: var(--radius-lg);
      box-shadow: var(--shadow-lg);
      overflow: hidden;
    }

    .panel-auth .panel-body { padding: 40px 36px; }

    #auth-shinymanager-auth-head {
      font-family: 'Work Sans', sans-serif;
      font-weight: 600;
      font-size: 26px;
      color: var(--text-strong);
      text-align: left !important;
      margin: 0 0 6px;
    }

    .panel-auth label.control-label {
      font-family: 'Roboto', sans-serif;
      font-weight: 500;
      font-size: 13px;
      color: var(--text-strong);
    }

    .panel-auth input.form-control {
      font-family: 'Roboto', sans-serif;
      font-size: 15px;
      border: 1px solid var(--border-default);
      border-radius: var(--radius-sm);
      padding: 12px 14px;
      height: auto;
      box-shadow: none;
    }

    #auth-go_auth {
      font-size: 15px;
    }

    .panel-auth input.form-control:focus {
      border-color: var(--brand-teal);
      box-shadow: var(--focus-ring);
    }

    #auth-go_auth {
      font-family: 'Work Sans', sans-serif;
      font-weight: 600;
      background: var(--brand-teal);
      border-color: var(--brand-teal);
      border-radius: var(--radius-sm);
      padding: 11px;
      transition: background-color 120ms ease;
    }

    #auth-go_auth:hover, #auth-go_auth:focus {
      background: var(--teal-700);
      border-color: var(--teal-700);
    }

    /* Painel hero navy, à esquerda, replicando o LoginScreen.jsx do design system */
    .brmed-login-hero {
      position: fixed;
      top: 0; left: 0; bottom: 0;
      width: 44%;
      background: var(--brand-navy);
      color: #fff;
      z-index: 99998;
      display: flex;
      flex-direction: column;
      justify-content: space-between;
      align-items: flex-start;
      padding: 56px;
      overflow: hidden;
      box-sizing: border-box;
      text-align: left;
    }

    .brmed-login-hero::after {
      content: '';
      position: absolute;
      right: -120px; bottom: -120px;
      width: 380px; height: 380px;
      border-radius: 24px;
      border: 40px solid rgba(255,255,255,0.05);
    }

    .brmed-login-brands {
      display: flex;
      align-items: center;
      gap: 22px;
    }

    .brmed-login-brands img.brmed-logo {
      height: 102px;
      width: auto;
      object-fit: contain;
    }

    .brmed-login-divider {
      width: 1px;
      height: 64px;
      background: rgba(255, 255, 255, 0.25);
    }

    /* O logo da Concremat é feito de traços finos (outline), então mesmo
       maior que o BR MED ele lê mais leve/fraco. Compensamos com uma
       sombra branca bem sutil empilhada, que reforça o traço sem
       distorcer o desenho da marca — e com tamanho maior que o BR MED. */
    .brmed-login-brands img.concremat-logo {
      height: 111px;
      width: auto;
      object-fit: contain;
      filter:
        drop-shadow(0 0 0.5px #fff)
        drop-shadow(0 0 0.5px #fff);
    }

    .brmed-login-eyebrow {
      font-family: 'Roboto', sans-serif;
      font-weight: 500;
      font-size: 12px;
      letter-spacing: 0.12em;
      color: var(--care-blue-light);
      margin-bottom: 16px;
    }

    .brmed-login-hero h2 {
      font-family: 'Work Sans', sans-serif;
      font-weight: 600;
      font-size: 34px;
      line-height: 1.15;
      color: #fff;
      margin: 0;
      max-width: 420px;
    }

    .brmed-login-hero p {
      font-family: 'Roboto', sans-serif;
      font-size: 16px;
      color: rgba(255,255,255,0.72);
      margin-top: 16px;
      max-width: 380px;
    }

    .brmed-login-footer {
      font-family: 'Roboto', sans-serif;
      font-size: 13px;
      color: rgba(255,255,255,0.5);
      position: relative;
      z-index: 1;
    }

    /* Mobile: painel navy sai de cena, formulário ocupa a tela toda com
       respiro nas laterais — nada de layout de duas colunas espremido.
       Fica por último no CSS (e com !important nas propriedades chave)
       de propósito, pra garantir que vence qualquer regra anterior,
       inclusive em telas 'de tablet' que ainda contam como celular. */
    @media (max-width: 1000px) {
      .brmed-login-hero {
        display: none !important;
      }

      .panel-auth .row {
        margin-left: 0 !important;
        width: 100% !important;
        min-height: 100vh;
        padding: 24px 20px;
      }

      .panel-auth .col-sm-4.offset-md-4.col-sm-offset-4 {
        max-width: 420px !important;
      }

      .panel-auth .panel-body {
        padding: 28px 24px !important;
      }
    }
  "))
)

login_tags_top <- tags$div(
  class = "brmed-login-hero",
  tags$div(
    class = "brmed-login-brands",
    tags$img(src = "img/brmed-vertical-white.png", alt = "BR MED", class = "brmed-logo"),
    tags$div(class = "brmed-login-divider"),
    tags$img(src = "img/logo-concremat-white.png", alt = "Concremat", class = "concremat-logo")
  ),
  tags$div(
    style = "position: relative; z-index: 1;",
    tags$div(class = "brmed-login-eyebrow", "PORTAL DO CLIENTE · CONCREMAT"),
    tags$h2("Aprovação documental em um só lugar."),
    tags$p("Acesso restrito à Concremat. Entre com suas credenciais para acompanhar e aprovar os documentos da sua empresa.")
  ),
  tags$div(class = "brmed-login-footer", "© 2026 BR MED · Saúde Corporativa")
)
