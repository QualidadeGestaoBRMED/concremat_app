library(shiny)

source("global.R")
source("R/ui.R")
source("R/server.R")

ui_secured <- secure_app(
  ui,
  tags_top = login_tags_top,
  tags_bottom = uiOutput("login_message"),
  head_auth = login_head_auth,
  language = "pt-BR"
)

server_secured <- function(input, output, session) {
  login_msg <- reactiveVal(NULL)
  output$login_message <- renderUI({ login_msg() })

  res_auth <- secure_server(
    check_credentials = make_rate_limited_check(session, login_msg), # com rate limit por IP
    timeout = 2 * 60, # sessão expira após 2h de inatividade
    keep_token = TRUE # mantém login ao dar F5 (token de sessão vai na URL)
  )
  server(input, output, session)
}

shinyApp(ui = ui_secured, server = server_secured)
