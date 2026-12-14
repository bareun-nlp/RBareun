# 교정 세션 (RevisionService.OpenSession / CloseSession / GetSessionEvents)
#
# 클라우드 서비스는 용량 때문에 요청 한 번에 처리하는 양을 제한하므로(지금은 5,000자, 바뀔
# 수 있어 truncation() 으로 판단), 긴 글은 세션을 열고 문단 단위로 나눠 보내는 것이 권장 방식이다.
# 세션 안의 요청들은 한 문서로 이어진 것으로 처리되어 사용자 사전과 옵션이 문단마다 같게
# 적용된다. 사용자 사전과 교정 옵션은 세션을 열 때 한 번 정하고 닫을 때까지 바뀌지 않는다.
# 세션은 맞춤법 교정에만 있고 형태소 분석에는 없다.
# 세션은 마지막 호출 뒤 10분(유휴), 열린 지 1시간(최대)이 지나면 서버가 닫는다.

#' Open a correction session
#'
#' - Opens a session for correcting a long text in several parts
#'
#' A session can be used only with the API key it was opened with, and the
#' number of concurrent sessions per key and per server is limited. When you
#' are done, close it with close_session() to free the slot immediately.
#'
#' @param apikey string - Bareun user's API KEY. If empty, the value from
#'   set_key() is used.
#' @param server string - Bareun server address. If empty, the value from
#'   set_server() is used.
#' @param port number - Bareun server port
#' @param custom_dict_names character - names of the custom dictionaries to
#'   use. Earlier ones take precedence.
#' @param treat_as_title bool - treat the input like a news headline
#' @param disable_split_sentence bool - do not split the input into sentences
#' @param disable_typo_correction bool - turn off typo correction
#' @param disable_confusion bool - turn off confusable-word judgement
#' @param enable_sentence_check bool - turn on sentence-level checks
#' @return a `bareun_session` object with `$session_id`, `$revision` (0 right
#'   after opening), `$idle_timeout_seconds` (the session is closed when this
#'   much time passes after the last call) and `$max_lifetime_seconds` (the
#'   session is closed when this much time passes after opening). Pass it to
#'   correct_grammar(session = ).
#' @rawRd \section{Example input}{
#' \ifelse{latex}{
#' Korean text is shown with \\uXXXX escapes in the PDF manual.
#' \preformatted{Input: \\uccab \\ubd80\\ubd84\\uc785\\ub2c8\\ub2e4. / \\uc774\\uc5b4\\uc9c0\\ub294 \\ubd80\\ubd84\\uc785\\ub2c8\\ub2e4.}
#' }{
#' \preformatted{입력: 첫 부분입니다. / 이어지는 부분입니다.}
#' }
#' }
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' s <- open_session()
#' r1 <- correct_grammar("\uccab \ubd80\ubd84\uc785\ub2c8\ub2e4.", session = s)
#' r2 <- correct_grammar("\uc774\uc5b4\uc9c0\ub294 \ubd80\ubd84\uc785\ub2c8\ub2e4.", session = s)
#' close_session(s)
#' }
#' @export
open_session <- function(apikey = "",
    server = "",
    port = 5656,
    custom_dict_names = character(0),
    treat_as_title = FALSE,
    disable_split_sentence = FALSE,
    disable_typo_correction = FALSE,
    disable_confusion = FALSE,
    enable_sentence_check = FALSE) {
  conn <- .resolve_conn(NULL, apikey, server, port)
  body <- list(config = .revision_config(treat_as_title, disable_split_sentence,
    disable_typo_correction, disable_confusion, enable_sentence_check))
  if (length(custom_dict_names) > 0) {
    body$custom_dict_names <- as.list(custom_dict_names)
  }
  res <- .rest_post(conn$host, "RevisionService", "OpenSession", body, conn$apikey)

  id <- .field(res, "session_id")
  if (is.null(id) || !nzchar(id)) {
    .bareun_stop(c("bareun_server_error", "bareun_error"), .m("session_no_id"))
  }
  session <- list(
    session_id = id,
    revision = .int64(.field(res, "session_revision")),
    idle_timeout_seconds = .int64(.field(res, "idle_timeout_seconds")),
    max_lifetime_seconds = .int64(.field(res, "max_lifetime_seconds")),
    host = conn$host,
    apikey = conn$apikey
  )
  class(session) <- "bareun_session"
  session
}

#' Close a correction session
#'
#' - Closes the session and releases the state the server holds for it
#'
#' Even without this call the server closes a session after 10 minutes of
#' inactivity or 1 hour at most, but closing it frees the concurrent-session
#' slot immediately.
#'
#' @param session a session returned by open_session()
#' @return the session revision number at the time of closing (returned
#'   invisibly)
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' s <- open_session()
#' close_session(s)
#' }
#' @export
close_session <- function(session) {
  .check_session(session)
  res <- .rest_post(session$host, "RevisionService", "CloseSession",
    list(session_id = session$session_id), session$apikey)
  invisible(.int64(.field(res, "session_revision")))
}

#' Get change events of a session
#'
#' - Fetches the change events of a session as a table
#'
#' If the session confirms a new word after an earlier call was answered,
#' earlier answers containing that word may have changed. When
#' session_revision() of a correct_grammar() result has increased, use this
#' function to fetch what changed.
#'
#' @param session a session returned by open_session()
#' @param since_revision number - only events with a revision number greater
#'   than this are returned. 0 means from the beginning.
#' @return data.frame with columns revision, kind, word. 0 rows if there are
#'   no events.
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' s <- open_session()
#' r <- correct_grammar("\uc544\ubc84\uc9c0\uac00\ubc29\uc5d0\ub4e4\uc5b4\uac00\uc2e0\ub2e4",
#'   session = s)
#' if (session_revision(r) > 0) session_events(s)
#' close_session(s)
#' }
#' @export
session_events <- function(session, since_revision = 0) {
  .check_session(session)
  res <- .rest_post(session$host, "RevisionService", "GetSessionEvents",
    list(session_id = session$session_id,
      since_revision = as.character(as.numeric(since_revision))),
    session$apikey)
  events <- .field(res, "events")
  if (is.null(events) || length(events) == 0) {
    return(data.frame(revision = numeric(0), kind = character(0),
      word = character(0), stringsAsFactors = FALSE))
  }
  rows <- lapply(events, function(e) {
    data.frame(
      revision = .int64(.field(e, "revision")),
      kind = .or_empty(.field(e, "kind")),
      word = .or_empty(.field(e, "word")),
      stringsAsFactors = FALSE
    )
  })
  do.call(rbind, rows)
}

#' Get the session revision of a correction result
#'
#' - The session revision number at the time the correction result was made
#'
#' Present only in responses to calls within a session. If this number has
#' increased, the session has confirmed a new word; fetch the events with
#' session_events().
#'
#' @param revised result of correct_grammar()
#' @return number. NA if the text was corrected without a session.
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' s <- open_session()
#' r <- correct_grammar("\uc544\ubc84\uc9c0\uac00\ubc29\uc5d0\ub4e4\uc5b4\uac00\uc2e0\ub2e4",
#'   session = s)
#' session_revision(r)
#' close_session(s)
#' }
#' @export
session_revision <- function(revised) {
  v <- .field(revised$result, "session_revision")
  if (is.null(v)) NA_real_ else .int64(v)
}

#' 세션 객체인지 확인한다.
#'
#' @param session 확인할 값
#' @noRd
.check_session <- function(session) {
  if (!inherits(session, "bareun_session") || is.null(session$session_id) ||
      !nzchar(session$session_id)) {
    .bareun_stop(c("bareun_argument_error", "bareun_error"), .m("need_session"))
  }
  invisible(session)
}

#' int64 값을 숫자로 읽는다.
#'
#' protojson 은 int64 를 문자열("12")로 보내고, 0 이면 필드를 뺀다.
#'
#' @param x 문자열·숫자·NULL
#' @return numeric. NULL 이면 0.
#' @noRd
.int64 <- function(x) {
  if (is.null(x) || length(x) == 0) 0 else as.numeric(x)[1]
}

#' 세션 오류의 이유(reason)를 읽는다.
#'
#' 서버는 ErrorInfo(domain "bareun.ai/session")의 reason 에 SESSION_NOT_FOUND,
#' SESSION_EXPIRED, SESSION_STORE_UNAVAILABLE 를 싣고 메시지 머리에도 같은 이유를
#' 적는다. 상세가 없으면 메시지 머리에서 읽는다.
#'
#' @param body 오류 응답 본문(list)
#' @return reason 문자열. 세션 오류가 아니면 "".
#' @noRd
.session_reason <- function(body) {
  if (!is.list(body)) return("")
  for (d in body$details) {
    reason <- d$debug$reason
    if (is.character(reason) && length(reason) == 1 && startsWith(reason, "SESSION_")) {
      return(reason)
    }
  }
  msg <- body$message
  if (is.character(msg) && length(msg) == 1) {
    m <- regmatches(msg, regexpr("SESSION_[A-Z_]+", msg))
    if (length(m) == 1) return(m)
  }
  ""
}
