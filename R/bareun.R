# package bareun: Bareun R client

tag_labels <- c("EC", "EF", "EP", "ETM", "ETN", "IC",
                "JC", "JKB", "JKC", "JKG", "JKO", "JKQ", "JKS", "JKV", "JX",
                "MAG", "MAJ", "MMA", "MMD", "MMN",
                "NA", "NF", "NNB", "NNG", "NNP", "NP", "NR", "NV",
                "SE", "SF", "SH", "SL", "SN", "SO", "SP", "SS", "SW",
                "VA", "VCN", "VCP", "VV", "VX",
                "XPN", "XR", "XSA", "XSN", "XSV", "_SP_", "PAD")

barenv <- new.env()

#' save api key
#'
#' @param apikey string - bareun user's api key
#' @return Called for its side effect of storing the key in the package
#'   environment. Invisibly returns `apikey`.
#' @examples
#' set_key("koba-YOUR-KEY")
#' get_key()
#' @export
set_key <- function(apikey) {
  barenv$apikey <- apikey
}

#' get api key
#'
#' @return the API key stored by set_key() or set_api(), or NULL if none has
#'   been set.
#' @examples
#' set_key("koba-YOUR-KEY")
#' get_key()
#' @export
get_key <- function() {
  barenv$apikey
}

#' save server config
#'
#' @param host string - bareun api server (addr:port)
#' @param api string - api type (grpc or rest)
#' @return Called for its side effect of storing the server settings in the
#'   package environment. Invisibly returns `api`.
#' @examples
#' set_server("localhost:5656", "rest")
#' get_server()
#' @export
set_server <- function(host = "localhost:5656", api = "rest") {
  barenv$host <- host
  barenv$api <- api
}

#' print server config
#'
#' @return a list with elements `host` ("address:port") and `api`. Defaults
#'   ("localhost:5656" and "rest") are filled in for values never set.
#' @examples
#' get_server()
#' @export
get_server <- function() {
  svr <- list(host = barenv$host, api = barenv$api)
  # set_server() 를 한 번도 부르지 않았으면 값이 NULL 이다. NULL 과 "" 를 비교하면
  # 길이 0 의 조건이 되어 오류로 죽으므로, 두 경우를 함께 기본값으로 돌린다.
  if (is.null(svr$host) || !nzchar(svr$host)) {
    svr$host <- "localhost:5656"
  }
  if (is.null(svr$api) || !nzchar(svr$api)) {
    svr$api <- "rest"
  }
  svr
}

#' save api config
#'
#' @param apikey string - bareun user's api key
#' @param server string - bareun api server name or ip
#' @param port number - bareun api server port (default: 5656)
#' @param api string - api type (rest or grpc)
#' @return Called for its side effect of storing the API key and server
#'   settings (see set_key() and set_server()). Invisibly returns `api`.
#' @examples
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' get_server()
#' @export
set_api <- function(apikey, server = "localhost", port = 5656, api = "rest") {
  set_key(apikey)
  host <- paste(server, ":", as.character(port), sep = "")
  set_server(host, api)
}

.meta <- function(apikey) {
  c("api-key", apikey)
}

.rest_analyze_text <- function(text, host, custom_domain,
    auto_spacing, auto_jointing, apikey,
    with_sense = FALSE, custom_dict_names = character(0)) {
  doc <- list(content = text, language = "ko_KR")
  body <- list(document = doc, encoding_type = "UTF8",
    auto_spacing = auto_spacing, auto_jointing = auto_jointing,
    custom_domain = custom_domain,
    with_sense = with_sense)
  # 빈 벡터를 그대로 넣으면 JSON 에서 {} 가 되어 서버가 거부한다. 값이 있을 때만 싣는다.
  if (length(custom_dict_names) > 0) {
    body$custom_dict_names <- as.list(custom_dict_names)
  }
  .rest_post(host, "LanguageService", "AnalyzeSyntax", body, apikey)
}

#' Call Bareun server to read postag result message for the sentences
#'
#' - Calls the Bareun server and returns the analysis result of the input
#'   sentence(s).
#'
#' @param text string - subject sentences splitted by newlines(\\n)
#' @param apikey string - Bareun user's API KEY
#' @param server string - Bareun server address
#' @param port number - Bareun server port
#' @param domain string - custom domain (custom dictionary)
#' @param local bool - use local protobuf files, if TRUE
#' @param bareun bool - treat the result in the Bareun format
#' @param auto_spacing bool - automatic spacing
#' @param auto_jointing bool - automatic joining
#' @param api string - api type (rest). If empty, the value from set_server()
#'   is used
#' @param with_sense bool - also request homonym sense disambiguation (WSD)
#'   results. Morphemes get a sense only when the server has a WSD model
#'   loaded. This runs one more inference pass.
#' @param custom_dict_names character - names of the custom dictionaries to
#'   use. When several are given, earlier ones take precedence. This takes
#'   precedence over the domain argument.
#' @return returns tagged object
#' @rawRd \section{Example input}{
#' \ifelse{latex}{
#' Korean text is shown with \\uXXXX escapes in the PDF manual.
#' \preformatted{Input: \\uacb0\\uacfc\\ub97c \\ubb38\\uc790\\uc5f4\\ub85c \\ubc14\\uafbc\\ub2e4.}
#' }{
#' \preformatted{입력: 결과를 문자열로 바꾼다.}
#' }
#' }
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger("\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.")
#' }
#' @importFrom curl nslookup
#' @export
tagger <- function(text = "",
    apikey = "",
    server = "",
    port = 5656,
    domain = "",
    local = FALSE,
    bareun = TRUE,
    auto_spacing = TRUE,
    auto_jointing = TRUE,
    api = "",
    with_sense = FALSE,
    custom_dict_names = character(0)) {
  # host
  if (server == "") {
    host <- get_server()$host
  } else {
    host <- paste(nslookup(server), ":", as.character(port), sep = "")
  }
  # api type
  if (api == "") {
    api <- get_server()$api
  }
  # api-key
  if (apikey == "") {
    apikey <- barenv$apikey
  }
  custom_domain <- domain
  response <- NULL
  dict <- NULL
  lang_proto <- ""
  dict_proto <- ""
  auto_spacing <- auto_spacing
  auto_jointing <- auto_jointing
  if (text != "") {
    response <- .rest_analyze_text(text, host, custom_domain,
      auto_spacing, auto_jointing, apikey,
      with_sense, custom_dict_names)
  }
  tagged <- list(text = text,
    result = response,
    domain = custom_domain,
    custom_dict = dict,
    host = host,
    apikey = apikey,
    api = api,
    lang_proto = lang_proto,
    dict_proto = dict_proto,
    auto_spacing = auto_spacing,
    auto_jointing = auto_jointing,
    with_sense = with_sense,
    custom_dict_names = custom_dict_names,
    bareun = bareun
  )
  class(tagged) <- "tagged"
  tagged
}

#' Return JSON string for response message
#'
#' - Returns the result as a JSON string
#'
#' @param tagged Bareun tagger result
#' @param pretty bool - if TRUE, indent the output for readability
#' @return returns JSON string (class `json`), or the string "No result" plus a newline if the
#'   object has no result
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger("\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.")
#' as_json_string(tagged, pretty = TRUE)
#' }
#' @importFrom jsonlite toJSON
#' @export
as_json_string <- function(tagged, pretty = FALSE) {
  if (is.null(tagged$result)) {
    "No result\n"
  } else {
    toJSON(tagged$result, pretty = pretty)
  }
}

#' Print JSON string for response message
#'
#' - Prints the result to the screen as a readable JSON string
#'
#' @param tagged Bareun tagger result
#' @return None (invisible NULL). Called for its side effect of printing the
#'   JSON string.
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger("\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.")
#' print_as_json(tagged)
#' }
#' @export
print_as_json <- function(tagged) {
  cat(as_json_string(tagged, pretty = TRUE), sep = "\n")
}

.tagging <- function(m) {
  tags <- c()
  ms <- m$sentences
  for (s in ms) {
    tx <- as.list(s)
    sen <- c()
    tokens <- as.list(tx$tokens)
    for (t in tokens) {
      tk <- as.list(t)
      for (m in tk$morphemes) {
        mol <- as.list(m)
        ts <- as.list(mol$text)
        if (typeof(mol$tag) == "integer") {
          sen <- c(sen, c(ts$content, tag_labels[mol$tag]))
        } else {
          sen <- c(sen, c(ts$content, mol$tag))
        }
      }
    }
    t <- list()
    t$tag <- sen
    tags <- c(tags, t)
  }
  tags
}

.analyze_tag <- function(tagged = NULL, text = "") {
  # tagged가 주어지지 않으면 tagger로 생성
  if (is.null(tagged)) {
    t <- tagger(text)
    res <- t$result
  } else {
    # 문자열이 주어지지 않으면 이전 결과를 파싱
    if (text == "") {
      res <- tagged$result
    } else {
      # 새로운 문자열이면 실행, 저장
      res <- .rest_analyze_text(text, tagged$host, tagged$domain,
          tagged$auto_spacing, tagged$auto_jointing, tagged$apikey)
      t <- tagged
      t$text <- text
      t$result <- res
      eval.parent(substitute(tagged <- t))
    }
  }
  res
}

#' analyze_text
#'
#' @param tagged Bareun tagger result
#' @param text string - input text
#' @return the raw analysis response of the server, as a list parsed from
#'   JSON. Unlike tagger(), `tagged` is not updated.
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger("\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.")
#' res <- analyze_text(tagged, "\ubc14\ub978 \ubb38\uc7a5")
#' }
#' @export
analyze_text <- function(tagged, text) {
  res <- .rest_analyze_text(text, tagged$host, tagged$domain,
      tagged$auto_spacing, tagged$auto_jointing, tagged$apikey)
  res
}

#' Return array of (morpheme, postag) pairs
#'
#' - Returns the result/sentence as a list of lists of (morpheme, POS tag)
#' - If new text is given, the result is replaced; if no text is given, the
#'   previous result is reused
#'
#' @param tagged Bareun tagger result
#' @param text input text
#' @param matrix if TRUE, result output to matrix not list (default = FALSE)
#' @return returns array of lists for (morpheme, tag)
#' @rawRd \section{Example output}{
#' \ifelse{latex}{
#' Korean text is shown with \\uXXXX escapes in the PDF manual.
#' \preformatted{Input: \\uacb0\\uacfc\\ub97c \\ubb38\\uc790\\uc5f4\\ub85c \\ubc14\\uafbc\\ub2e4.
#'
#' [[1]]
#'      [,1]     [,2]
#' [1,] "\\uacb0\\uacfc"   "NNG"
#' [2,] "\\ub97c"     "JKO"
#' [3,] "\\ubb38\\uc790\\uc5f4" "NNG"
#' [4,] "\\ub85c"     "JKB"
#' [5,] "\\ubc14\\uafb8"   "VV"
#' [6,] "\\u3134\\ub2e4"   "EF"
#' [7,] "."      "SF"}
#' }{
#' \preformatted{입력: 결과를 문자열로 바꾼다.
#'
#' [[1]]
#'      [,1]     [,2]
#' [1,] "결과"   "NNG"
#' [2,] "를"     "JKO"
#' [3,] "문자열" "NNG"
#' [4,] "로"     "JKB"
#' [5,] "바꾸"   "VV"
#' [6,] "ㄴ다"   "EF"
#' [7,] "."      "SF"}
#' }
#' }
#' @examples
#' \dontrun{
#' postag(text = "\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.", matrix = TRUE)
#' }
#' @export
postag <- function(tagged = NULL, text = "", matrix = FALSE) {
  dup <- tagged
  res <- .analyze_tag(dup, text)
  if (!is.null(dup) && text != "") {
    t <- dup
    eval.parent(substitute(tagged <- t))
  }
  tags <- .tagging(res)
  pos_list <- c(list(), seq_along(tags))
  pos_mat <- pos_list
  tag_i <- 0
  for (t in tags) {
    tag_i <- tag_i + 1
    pos_mat[[tag_i]] <- matrix(t, ncol = 2, byrow = TRUE)
    tag_a <- 1 : (length(t) / 2)
    tag_list <- c(list(), tag_a)
    a_i <- 0
    for (i in tag_a) {
      a_i <- a_i + 1
      tag_list[[a_i]] <- list(morpheme = t[i * 2 - 1], tag = t[i * 2])
    }
    pos_list[[tag_i]] <- tag_list
  }
  if (matrix) {
    pos_mat
  } else {
    pos_list
  }
}

#' Return array of morpheme/postag words
#'
#' - Returns the result/sentence as a list of 'morpheme/tag' strings
#' - If new text is given, the result is replaced; if no text is given, the
#'   previous result is reused
#'
#' @param tagged Bareun tagger result
#' @param text input text
#' @return returns array of words 'morpheme/tag'
#' @rawRd \section{Example output}{
#' \ifelse{latex}{
#' Korean text is shown with \\uXXXX escapes in the PDF manual.
#' \preformatted{Input: \\uacb0\\uacfc\\ub97c \\ubb38\\uc790\\uc5f4\\ub85c \\ubc14\\uafbc\\ub2e4.
#'
#' [[1]]
#' [1] "\\uacb0\\uacfc/NNG" "\\ub97c/JKO" "\\ubb38\\uc790\\uc5f4/NNG" "\\ub85c/JKB" "\\ubc14\\uafb8/VV" "\\u3134\\ub2e4/EF" "./SF"}
#' }{
#' \preformatted{입력: 결과를 문자열로 바꾼다.
#'
#' [[1]]
#' [1] "결과/NNG" "를/JKO" "문자열/NNG" "로/JKB" "바꾸/VV" "ㄴ다/EF" "./SF"}
#' }
#' }
#' @examples
#' \dontrun{
#' pos(text = "\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.")
#' }
#' @export
pos <- function(tagged = NULL, text = "") {
  l <- postag(tagged, text, FALSE)
  pol <- c(list(), seq_along(l))
  pol_i <- 0
  for (s in l) {
    pol_i <- pol_i + 1
    out <- c()
    for (m in s) {
      out <- c(out, paste(m$morpheme, "/", m$tag, sep = ""))
    }
    pol[[pol_i]] <- out
  }
  pol
}

#' Return array of Morphemes
#'
#' - Returns only the list of morphemes of the result/sentence
#' - If new text is given, the result is replaced; if no text is given, the
#'   previous result is reused
#'
#' @param tagged Bareun tagger result
#' @param text input text
#' @return returns array of list for morphemes
#' @rawRd \section{Example output}{
#' \ifelse{latex}{
#' Korean text is shown with \\uXXXX escapes in the PDF manual.
#' \preformatted{Input: \\uacb0\\uacfc\\ub97c \\ubb38\\uc790\\uc5f4\\ub85c \\ubc14\\uafbc\\ub2e4.
#'
#' [[1]]
#' [1] "\\uacb0\\uacfc" "\\ub97c" "\\ubb38\\uc790\\uc5f4" "\\ub85c" "\\ubc14\\uafb8" "\\u3134\\ub2e4" "."}
#' }{
#' \preformatted{입력: 결과를 문자열로 바꾼다.
#'
#' [[1]]
#' [1] "결과" "를" "문자열" "로" "바꾸" "ㄴ다" "."}
#' }
#' }
#' @examples
#' \dontrun{
#' morphs(text = "\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.")
#' }
#' @export
morphs <- function(tagged = NULL, text = "") {
  dup <- tagged
  res <- .analyze_tag(dup, text)
  if (!is.null(dup) && text != "") {
    t <- dup
    eval.parent(substitute(tagged <- t))
  }
  tags <- .tagging(res)
  morp <- c(list(), seq_along(tags))
  tag_i <- 0
  for (t in tags) {
    tag_i <- tag_i + 1
    morp[[tag_i]] <- t[seq(1, length(t), by = 2)]
  }
  morp
}

.findtag <- function(t, c) {
  out <- c()
  num <- length(t) / 2
  for (i in 1:num) {
    if (!is.na(match(t[i * 2], c))) {
      out <- c(out, t[i * 2 - 1])
    }
  }
  if (length(out) == 0) {
    out <- c("")
  }
  out
}

#' Return array of Nouns
#'
#' - Returns only the list of nouns of the result/sentence
#' - If new text is given, the result is replaced; if no text is given, the
#'   previous result is reused
#'
#' @param tagged Bareun tagger result
#' @param text input text
#' @return returns array of list for nouns
#' @rawRd \section{Example output}{
#' \ifelse{latex}{
#' Korean text is shown with \\uXXXX escapes in the PDF manual.
#' \preformatted{Input: \\uacb0\\uacfc\\ub97c \\ubb38\\uc790\\uc5f4\\ub85c \\ubc14\\uafbc\\ub2e4.
#'
#' [[1]]
#' [1] "\\uacb0\\uacfc" "\\ubb38\\uc790\\uc5f4"}
#' }{
#' \preformatted{입력: 결과를 문자열로 바꾼다.
#'
#' [[1]]
#' [1] "결과" "문자열"}
#' }
#' }
#' @examples
#' \dontrun{
#' nouns(text = "\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.")
#' }
#' @export
nouns <- function(tagged = NULL, text = "") {
  dup <- tagged
  res <- .analyze_tag(dup, text)
  if (!is.null(dup) && text != "") {
    t <- dup
    eval.parent(substitute(tagged <- t))
  }
  tags <- .tagging(res)
  nns <- c(list(), seq_along(tags))
  tag_i <- 0
  for (t in tags) {
    tag_i <- tag_i + 1
    nns[[tag_i]] <- .findtag(t, c("NNP", "NNG", "NP", "NNB"))
  }
  nns
}

#' Return array of Verbs
#'
#' - Returns only the list of verbs of the result/sentence
#' - If new text is given, the result is replaced; if no text is given, the
#'   previous result is reused
#'
#' @param tagged Bareun tagger result
#' @param text input text
#' @return returns array of list for verbs
#' @rawRd \section{Example output}{
#' \ifelse{latex}{
#' Korean text is shown with \\uXXXX escapes in the PDF manual.
#' \preformatted{Input: \\uacb0\\uacfc\\ub97c \\ubb38\\uc790\\uc5f4\\ub85c \\ubc14\\uafbc\\ub2e4.
#'
#' [[1]]
#' [1] "\\ubc14\\uafb8"}
#' }{
#' \preformatted{입력: 결과를 문자열로 바꾼다.
#'
#' [[1]]
#' [1] "바꾸"}
#' }
#' }
#' @examples
#' \dontrun{
#' verbs(text = "\uacb0\uacfc\ub97c \ubb38\uc790\uc5f4\ub85c \ubc14\uafbc\ub2e4.")
#' }
#' @export
verbs <- function(tagged = NULL, text = "") {
  dup <- tagged
  res <- .analyze_tag(dup, text)
  if (!is.null(dup) && text != "") {
    t <- dup
    eval.parent(substitute(tagged <- t))
  }
  tags <- .tagging(res)
  vbs <- c(list(), seq_along(tags))
  tag_i <- 0
  for (t in tags) {
    tag_i <- tag_i + 1
    vbs[[tag_i]] <- .findtag(t, c("VV"))
  }
  vbs
}

# For Custom dicts

#' @importFrom httr GET add_headers content
.rest_get_dic <- function(host, apikey, name = "") {
  if (name == "") {
    url <- paste("http://", host, "/bareun.CustomDictionaryService/GetCustomDictionaryList", sep = "")
    body <- list()
  } else {
    url <- paste("http://", host, "/bareun.CustomDictionaryService/GetCustomDictionary", sep = "")
    body <- list(domain_name = name)
  }

  r <- POST(url, config = add_headers("api-key" = get_key(),
      "Content-Type" = "application/json"),
      body = body, encode = "json")
  content(r)
}

#' Get List of Custom Dictionaries
#'
#' - Returns the list of custom dictionaries
#'
#' @param tagged Bareun tagger result
#' @return a character vector of the custom dictionary (domain) names, or
#'   NULL if there are none
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger()
#' dict_list(tagged)
#' }
#' @export
dict_list <- function(tagged) {
  dl <- .rest_get_dic(tagged$host, tagged$apikey)
  out <- c()
  for (d in as.list(dl)$domain) {
    out <- c(out, as.list(d)$domain)
  }
  out
}

#' Get Custom Dictionary
#'
#' - Reads the given custom dictionary
#'
#' @param tagged Bareun tagger result
#' @param name name of custom dictionary
#' @return the custom dictionary returned by the server, as a list. As a side
#'   effect, `tagged` in the caller is updated to hold this dictionary and
#'   to use `name` as its domain.
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger()
#' d <- get_dict(tagged, "my-dict")
#' get_set(tagged, "np")
#' }
#' @export
get_dict <- function(tagged, name) {
  dict <- .rest_get_dic(tagged$host, tagged$apikey, name)
  t <- tagged
  t$custom_dict <- dict
  t$domain <- name
  eval.parent(substitute(tagged <- t))
  dict
}

.get_dict_set <- function(t, set_name) {
  d <- t$custom_dict
  switch(set_name,
    np = as.list(as.list(d)$dict)$np_set,
    cp = as.list(as.list(d)$dict)$cp_set,
    caret = as.list(as.list(d)$dict)$cp_caret_set,
    vv = as.list(as.list(d)$dict)$vv_set,
    va = as.list(as.list(d)$dict)$va_set,
    NULL)
}

#' Get Contents of Set
#'
#' - Returns the contents of one set of the custom dictionary
#'
#' @param tagged Bareun tagger result
#' @param set_name name of set (np, cp, caret, vv, va)
#' @return a character vector of the words in the set, or NULL if the set is
#'   empty or unknown
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger()
#' get_dict(tagged, "my-dict")
#' get_set(tagged, "np")
#' }
#' @export
get_set <- function(tagged, set_name) {
  ds <- .get_dict_set(tagged, set_name)
  out <- c()
  for (i in ds$items) {
    out <- c(out, i$key)
  }
  out
}

#' Print All Contents of Custom Dictionary
#'
#' - Prints all contents of the custom dictionary
#'
#' @param tagged Bareun tagger result
#' @return Called for its side effect of printing every set (np, cp, caret,
#'   vv, va) of the dictionary loaded by get_dict(). Invisibly returns the
#'   words of the last set (va).
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger()
#' get_dict(tagged, "my-dict")
#' print_dict_all(tagged)
#' }
#' @export
print_dict_all <- function(tagged) {
  print(.m("dict_np"))
  print(get_set(tagged, "np"))
  print(.m("dict_cp"))
  print(get_set(tagged, "cp"))
  print(.m("dict_caret"))
  print(get_set(tagged, "caret"))
  print(.m("dict_vv"))
  print(get_set(tagged, "vv"))
  print(.m("dict_va"))
  print(get_set(tagged, "va"))
}

#' Build A Dictionary
#'
#' - Builds one set of a custom dictionary
#'
#' @param tagged Bareun tagger result
#' @param domain domain name of custom dictionary
#' @param name name of dictionary set
#' @param dict_set set of dictionary contents(values)
#' @return a DictSet list with `name` ("domain-name"), `type` (1, word
#'   list) and `items` (a named list with value 1 for each word)
#' @examples
#' # "Bareun" and "Baikal" written in Hangul
#' ds <- build_dict_set(NULL, "my-dict", "np-set",
#'   c("\ubc14\ub978", "\ubc14\uc774\uce7c"))
#' str(ds)
#' @export
build_dict_set <- function(tagged, domain, name, dict_set) {
  ds <- list()
  ds$name <- paste(domain, "-", name, sep = "")
  ds$type <- 1 # common.DictType.WORD_LIST
  for (v in dict_set) {
    l <- list()
    l[[v]] <- 1
    ds$items <- c(ds$items, l)
  }
  ds
}

#' Build Custom Dictionary
#'
#' - Builds the custom dictionary data structure
#'
#' @param tagged Bareun tagger result
#' @param domain domain name of custom dictionary
#' @param nps set of np-set dictinary
#' @param cps set of cp-set dictinary
#' @param carets set of cp-caret-set dictinary
#' @param vvs set of vv-set dictinary
#' @param vas set of va-set dictinary
#' @return a list with `domain_name` and the five sets `np_set`, `cp_set`,
#'   `cp_caret_set`, `vv_set` and `va_set`, each built by build_dict_set()
#' @examples
#' d <- build_custom_dict(NULL, "my-dict",
#'   nps = c("\ubc14\ub978"), cps = character(0), carets = character(0),
#'   vvs = character(0), vas = character(0))
#' names(d)
#' @export
build_custom_dict <- function(tagged, domain, nps, cps, carets, vvs, vas) {
  dict <- list()
  dict$domain_name <- domain
  dict$np_set <- build_dict_set(tagged, domain, "np-set", nps)
  dict$cp_set <- build_dict_set(tagged, domain, "cp-set", cps)
  dict$cp_caret_set <- build_dict_set(tagged, domain, "cp-caret-set", carets)
  dict$vv_set <- build_dict_set(tagged, domain, "vv-set", vvs)
  dict$va_set <- build_dict_set(tagged, domain, "va-set", vas)
  dict
}

#' Update Custom Dictionary
#'
#' - Builds a custom dictionary and uploads (saves) it
#'
#' @param tagged Bareun tagger result
#' @param domain domain name of custom dictionary
#' @param nps set of np-set dictinary
#' @param cps set of cp-set dictinary
#' @param carets set of cp-caret-set dictinary
#' @param vvs set of vv-set dictinary
#' @param vas set of va-set dictinary
#' @return Called for its side effect of uploading the dictionary. Prints a
#'   success message (or the error response) and invisibly returns what was
#'   printed; NULL if the server reported a different domain.
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger()
#' make_custom_dict(tagged, "my-dict",
#'   nps = c("\ubc14\ub978"), cps = character(0), carets = character(0),
#'   vvs = character(0), vas = character(0))
#' }
#' @importFrom httr POST add_headers content
#' @importFrom jsonlite toJSON fromJSON
#' @export
make_custom_dict <- function(tagged, domain, nps, cps, carets, vvs, vas) {
  dict <- build_custom_dict(tagged, domain, nps, cps, carets, vvs, vas)
  url <- paste("http://", tagged$host,
      "/bareun.CustomDictionaryService/UpdateCustomDictionary", sep = "")
  body <- list(domain_name = domain, dict = dict)
  r <- POST(url, config = add_headers("api-key" = get_key(),
      "Content-Type" = "application/json"),
      body = body, encode = "json")
  res <- content(r, preserve_proto_field_names = TRUE, encoding = "UTF-8")
  if (r$status_code == 200) {
    if (res$updated == domain) {
      print(.m("dict_updated", domain))
    }
  } else {
    print(res)
  }
}

#' Remove Custom Dictionary
#'
#' - Removes custom dictionary(ies)
#'
#' @param tagged Bareun tagger result
#' @param names names of custom dictionaries to remove
#' @return None (invisible NULL). Called for its side effect of removing the
#'   dictionaries; prints the name of each removed dictionary.
#' @examples
#' \dontrun{
#' set_api("koba-YOUR-KEY", "localhost", 5656)
#' tagged <- tagger()
#' remove_custom_dict(tagged, c("my-dict"))
#' }
#' @importFrom httr POST add_headers content
#' @export
remove_custom_dict <- function(tagged, names) {
  url <- paste("http://", tagged$host,
      "/bareun.CustomDictionaryService/RemoveCustomDictionaries", sep = "")
  body <- list(domain_names = names)
  r <- POST(url, config = add_headers("api-key" = get_key(),
      "Content-Type" = "application/json"),
      body = body, encode = "json")
  res <- content(r)
  for (d in as.list(res)$deleted) {
    print(d)
  }
}
