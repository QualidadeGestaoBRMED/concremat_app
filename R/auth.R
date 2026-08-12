library(shinymanager)

# O texto abaixo do botão "Entrar" é nosso: o shinymanager tira uma "foto"
# das mensagens padrão só uma vez, quando a sessão começa (não é dinâmico
# depois disso), então em vez de tentar reescrever o label dele, criamos
# nosso próprio espaço de mensagem (via tags_bottom + uiOutput), que sim
# atualiza a cada tentativa dentro da mesma sessão.

# Usuário e senha (já em hash) vêm de variáveis de ambiente (config/.Renviron
# localmente, ou variáveis de ambiente do Render em produção). Nunca ficam
# escritos em texto puro no código-fonte.
#
# Para gerar uma nova senha, rode uma vez:
#   scrypt::hashPassword("sua_senha_aqui")
# e cole o resultado em APP_PASSWORD_HASH no .Renviron.
#
# Importante: as credenciais são montadas em tempo de execução (não no
# carregamento do arquivo). O Shiny carrega os arquivos de R/ automaticamente
# antes de rodar app.R, o que pode acontecer antes do config/.Renviron ser
# lido — então lemos as variáveis de ambiente sob demanda, dentro da função,
# em vez de uma vez só no topo do script.

get_credentials <- function() {
  readRenviron("config/.Renviron")

  data.frame(
    user = Sys.getenv("APP_USER"),
    password = Sys.getenv("APP_PASSWORD_HASH"),
    is_hashed_password = TRUE,
    stringsAsFactors = FALSE
  )
}

# --- Rate limiting de login (força bruta) ---------------------------------
#
# Nativo em R, sem banco de dados nem serviço externo: as tentativas ficam
# guardadas num environment que vive na memória do processo enquanto o app
# estiver no ar (reseta se o app reiniciar — o que é aceitável aqui, já que
# o objetivo é frear automação, não auditoria).
#
# Regra: X tentativas erradas dentro de uma janela de tempo → bloqueia esse
# IP por um período. Isso não impede um humano de tentar de novo depois,
# só torna inviável um script tentando milhares de senhas.
#
# Observação: como o contador vive na memória do processo, ele é por
# instância do app. Hoje o deploy roda numa única instância no Render, então
# isso cobre o caso real. Se um dia o app escalar para múltiplas instâncias
# atrás de um load balancer, esse contador deixa de ser compartilhado entre
# elas — nesse cenário seria necessário um Redis ou banco para centralizar.

LOGIN_MAX_ATTEMPTS <- 5        # tentativas erradas permitidas
LOGIN_WINDOW_SECS <- 5 * 60    # dentro desse intervalo (5 min)
LOGIN_LOCKOUT_SECS <- 15 * 60  # bloqueio ao estourar o limite (15 min)

.login_attempts <- new.env(parent = emptyenv())

get_client_ip <- function(session) {
  req <- session$request
  xff <- req[["HTTP_X_FORWARDED_FOR"]]
  if (!is.null(xff) && nzchar(xff)) {
    return(trimws(strsplit(xff, ",")[[1]][1]))
  }
  ip <- req[["REMOTE_ADDR"]]
  if (is.null(ip) || !nzchar(ip)) "desconhecido" else ip
}

# Lê (e limpa, se já expirou) o estado de tentativas de um IP.
# Retorna NULL se não há registro ou se ele já expirou/foi resetado.
get_attempt_info <- function(ip) {
  info <- .login_attempts[[ip]]
  if (is.null(info)) return(NULL)

  now <- Sys.time()

  # Bloqueio já passou do prazo: libera de novo.
  if (!is.null(info$locked_until) && now >= info$locked_until) {
    rm(list = ip, envir = .login_attempts)
    return(NULL)
  }

  # Ainda não bloqueado, mas a janela de contagem expirou: reseta.
  if (is.null(info$locked_until) && as.numeric(now - info$window_start, units = "secs") > LOGIN_WINDOW_SECS) {
    rm(list = ip, envir = .login_attempts)
    return(NULL)
  }

  info
}

is_rate_limited <- function(ip) {
  info <- get_attempt_info(ip)
  !is.null(info) && !is.null(info$locked_until)
}

lockout_minutes_remaining <- function(ip) {
  info <- get_attempt_info(ip)
  if (is.null(info) || is.null(info$locked_until)) return(0)
  secs <- as.numeric(info$locked_until - Sys.time(), units = "secs")
  max(1, ceiling(secs / 60))
}

register_failed_attempt <- function(ip) {
  now <- Sys.time()
  info <- get_attempt_info(ip)

  if (is.null(info)) {
    info <- list(count = 0, window_start = now, locked_until = NULL)
  }

  info$count <- info$count + 1

  if (info$count >= LOGIN_MAX_ATTEMPTS) {
    info$locked_until <- now + LOGIN_LOCKOUT_SECS
    warning("Rate limit: IP ", ip, " bloqueado por ", LOGIN_LOCKOUT_SECS / 60, " min após ", info$count, " tentativas.")
  }

  .login_attempts[[ip]] <- info
  info
}

clear_attempts <- function(ip) {
  if (exists(ip, envir = .login_attempts, inherits = FALSE)) {
    rm(list = ip, envir = .login_attempts)
  }
}

# Monta a mensagem exibida na área própria embaixo do botão — sempre em
# vermelho e centralizada, tanto para tentativa errada quanto para bloqueio.
login_message_ui <- function(text) {
  tags$div(
    style = "margin-top: 12px; font-family: 'Roboto', sans-serif; font-size: 13px; color: #C0392B; text-align: center;",
    text
  )
}

# Monta a função de verificação de credenciais usada pelo shinymanager, já
# com o rate limiting aplicado por IP. `set_message` é o callback (definido
# no server) que atualiza nossa área de mensagem própria a cada tentativa:
# senha errada (com a contagem regressiva) enquanto ainda há tentativas, ou
# aviso de bloqueio quando estoura o limite.
make_rate_limited_check <- function(session, set_message) {
  real_check <- check_credentials(get_credentials())

  function(user, password) {
    ip <- get_client_ip(session)

    if (is_rate_limited(ip)) {
      mins <- lockout_minutes_remaining(ip)
      set_message(login_message_ui(
        paste0(
          "Limite de tentativas atingido. Tente novamente em ",
          mins, " minuto", if (mins != 1) "s" else "", "."
        )
      ))
      return(list(result = FALSE, expired = FALSE, authorized = FALSE, user_info = NULL))
    }

    res <- real_check(user, password)

    if (isTRUE(res$result)) {
      clear_attempts(ip)
      set_message(NULL)
    } else {
      info <- register_failed_attempt(ip)

      if (!is.null(info$locked_until)) {
        mins <- LOGIN_LOCKOUT_SECS / 60
        set_message(login_message_ui(
          paste0("Limite de tentativas atingido. Tente novamente em ", mins, " minutos.")
        ))
      } else {
        restantes <- LOGIN_MAX_ATTEMPTS - info$count
        set_message(login_message_ui(
          paste0(
            "Usuário ou senha incorretos. Resta", if (restantes != 1) "m" else "",
            " ", restantes, " tentativa", if (restantes != 1) "s" else "",
            " antes do bloqueio temporário."
          )
        ))
      }
    }

    res
  }
}
