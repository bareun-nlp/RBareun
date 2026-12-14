# 우리말샘 사전 자소(음소) 검색 (DictSearchService)
#
# 완성형 한글로는 "초성이 ㅅ 이고 종성이 ㄴ 인 음절" 같은 조건을 쓸 수 없다.
# 서버가 슬롯 패턴을 NFD 정규식으로 바꿔 사전을 훑는다.
# 교정(rev) 빌드에서만 제공된다.

#' Search the Urimalsaem dictionary with jamo slot patterns
#'
#' - Finds Urimalsaem headwords with a jamo (phoneme) pattern
#'
#' Summary of the pattern syntax:
#' \itemize{
#'   \item A Hangul syllable matches that syllable as is.
#'   \item `{initial/medial/final}` is a jamo condition on one syllable.
#'     An empty slot or `.` matches anything.
#'   \item In the final slot, `-` means no final consonant and `+` means
#'     some final consonant.
#'   \item `*` matches zero or more syllables, `?` matches exactly one
#'     syllable.
#' }
#' For example, a pattern with the initial consonant S and the final
#' consonant N in the first slot, followed by the syllable DA, finds the verb
#' meaning "to wear (shoes)"; a pattern `*{//H}DA` (final consonant H before
#' DA) finds verbs such as "to give birth", "to put in" and "to put down".
#' Write Hangul in patterns as is, or with `\uXXXX` escapes in R code as in
#' the example below.
#'
#' @param pattern string - jamo slot pattern
#' @param anchor string - where the pattern must match: "word" (default),
#'   "prefix", "suffix" or "contains"
#' @param pos character - part-of-speech filter. Either the Urimalsaem labels
#'   (Korean for "verb", "noun", ...) or the aliases for predicates and
#'   substantives
#' @param std_only bool - if TRUE, exclude non-standard words, dialect words
#'   and North Korean words
#' @param limit number - maximum number of headwords. 0 means the server
#'   default of 100; the upper bound is 1000
#' @param offset number - number of headwords to skip
#' @param with_definition bool - also return definitions and usage examples.
#'   The response becomes much larger
#' @param count_only bool - only count matches, without returning entries
#' @param apikey string - Bareun user's API KEY
#' @param server string - Bareun server address
#' @param port number - Bareun server port
#' @return returns list with entries, total_matched, total_senses, regex, elapsed_ms
#' @rawRd \section{Example input}{
#' \ifelse{latex}{
#' Korean text is shown with \\uXXXX escapes in the PDF manual.
#' \preformatted{Input: "{\\u3145//\\u3134}\\ub2e4", pos = "\\ub3d9\\uc0ac"}
#' }{
#' \preformatted{입력: "{ㅅ//ㄴ}다", pos = "동사"}
#' }
#' }
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' # pattern: initial S and final N, then the syllable DA; pos: "verb"
#' r <- search_dict("{\u3145//\u3134}\ub2e4", pos = "\ub3d9\uc0ac")
#' dict_words(r)
#' }
#' @export
search_dict <- function(pattern,
    anchor = "word",
    pos = character(0),
    std_only = FALSE,
    limit = 0,
    offset = 0,
    with_definition = FALSE,
    count_only = FALSE,
    apikey = "",
    server = "",
    port = 5656) {
  if (!is.character(pattern) || length(pattern) != 1 || !nzchar(pattern)) {
    .bareun_stop(c("bareun_argument_error", "bareun_error"),
      .m("need_pattern"))
  }

  body <- list(
    pattern = pattern,
    anchor = .dict_anchor(anchor),
    std_only = std_only,
    limit = limit,
    offset = offset,
    with_definition = with_definition,
    count_only = count_only
  )
  if (length(pos) > 0) {
    body$pos <- as.list(pos)
  }

  conn <- .resolve_conn(NULL, apikey, server, port)
  .rest_post(conn$host, "DictSearchService", "SearchDict", body, conn$apikey)
}

#' Get matched words as a character vector
#'
#' - Extracts only the headwords from a search result
#'
#' @param result result of search_dict()
#' @return returns character vector of words (empty if nothing matched)
#' @examples
#' # a search_dict() result has the shape below
#' res <- list(entries = list(list(word = "\uc2e0\ub2e4"), list(word = "\ub123\ub2e4")))
#' dict_words(res)
#' @export
dict_words <- function(result) {
  entries <- .field(result, "entries")
  if (is.null(entries) || length(entries) == 0) {
    return(character(0))
  }
  vapply(entries, function(e) .or_empty(.field(e, "word")), character(1))
}

#' anchor 인자를 proto enum 이름으로 바꾼다.
#'
#' R 쪽에서는 짧은 말("suffix")로 쓰게 하고, 서버가 받는 긴 enum 이름은 여기서 만든다.
#' 사용자가 enum 이름을 그대로 줘도 통과시킨다.
#'
#' @param anchor string
#' @return string - DICT_SEARCH_ANCHOR_* 중 하나
#' @noRd
.dict_anchor <- function(anchor) {
  known <- c(word = "DICT_SEARCH_ANCHOR_WORD",
             prefix = "DICT_SEARCH_ANCHOR_PREFIX",
             suffix = "DICT_SEARCH_ANCHOR_SUFFIX",
             contains = "DICT_SEARCH_ANCHOR_CONTAINS")
  key <- tolower(as.character(anchor)[1])
  if (key %in% names(known)) {
    return(unname(known[key]))
  }
  if (as.character(anchor)[1] %in% unname(known)) {
    return(as.character(anchor)[1])
  }
  .bareun_stop(c("bareun_argument_error", "bareun_error"),
    .m("bad_anchor", anchor))
}
