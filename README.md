# RBareun

* R package for bareun
* About bareun: https://bareun.ai/

## Installation

CRAN 에 올라가면 다음처럼 설치합니다.

```r
install.packages("bareun")
```

개발 버전은 GitHub 에서 설치합니다.

```r
install.packages('devtools')
install.packages(c('curl', 'httr', 'jsonlite'))
devtools::install_github("bareun-nlp/RBareun")
```

## Functions

- tagger: Bareun 서버를 호출하여 문장(들)을 분석
- postag: 분석한 결과/문장의 음절, 태그 리스트 출력
- pos: 분석한 결과/문장을 음절/태그 문자열 리스트로 출력
- morphs: 분석한 결과/문장의 음절 리스트 출력
- nouns: 분석한 결과/문장의 명사 리스트 출력
- verbs: 분석한 결과/문장의 동사 리스트 출력
- as_json_string: 분석 결과를 JSON 문자열로 출력
- print_as_json: 분석 결과를 읽을 수 있는 JSON 화면 출력
- dict_list: 등록된 사용자 사전 목록
- get_dict: 사용자 사전 가져오기
- print_dict_all: 사용자 사전 내용 보기
- build_dict_set: 새로운 세트 만들기
- make_custom_dict: 사용자 사전 새로 만들고 등록
- remove_custom_dict: 사용자 사전(들) 삭제
- set_key: API-KEY 설정
- get_key: API-KEY 보기
- set_server: 서버 설정
- set_api: API-KEY, 서버 설정

교정·의미 구분·사전 검색 (맞춤법 교정 빌드의 서버에서만 동작합니다)

- correct_grammar: 맞춤법·띄어쓰기 교정
- revised_text: 교정된 문장 꺼내기
- revisions: 무엇이 어떻게 바뀌었는지 표로 보기
- truncation: 긴 글이 잘렸을 때 처리한 글자 수·버린 글자 수 보기
- is_truncated: 응답이 잘렸는지 확인
- open_session·close_session: 긴 문서를 나눠 교정할 세션 열고 닫기
- session_revision·session_events: 세션이 새로 확정한 단어 확인
- senses: 동형이의어 의미 구분(WSD) 결과 표로 보기
- search_dict: 우리말샘 사전을 자소 패턴으로 검색
- dict_words: 검색 결과에서 표제어만 꺼내기

## Usage

- 패키지 사용 방법

1. [bareun.ai](https://bareun.ai)에 가입하여 API키를 발급받습니다.
2. 서버를 실행합니다. => [실행방법](https://docs.bareun.ai/install/overview/)
  - REST API를 사용해야 하는데, bareun 3.0 rc4 이후부터는 모든 설치본이 REST를 지원합니다.

```
library(bareun)
# apikey는 반드시 입력해야 합니다.
apikey <- "(발급받은 API키)"
server <- "(실행한 서버 이름이나 주소)"
# server에는 URL을 입력하는 것이 아닙니다. 서버의 이름이나 주소만 입력해야 합니다.
# 예) localhost에서 실행한 경우: server <- "localhost" 또는 server <- "127.0.0.1"
set_api(apikey, server)
```

## Example / 형태소 분석

- 형태소 분석
```
t <- tagger()  
text <- "문장을 입력합니다.\n여러 문장을 넣습니다."  
pos(t, text)

[[1]]
[1] "문장/NNG"  "을/JKO"    "입력하/VV" "ㅂ니다/EF" "./SF"
  
[[2]]
[1] "여러/MMN"  "문장/NNG"  "을/JKO"    "넣/VV"     "습니다/EF" "./SF"
```

- 1번째 문장의 4번째 형태소 출력
```
postag(t, text)[[1]][[4]]

$morpheme
[1] "ㅂ니다"

$tag
[1] "EF"
```

- 어절, 명사, 동사 출력
```
morphs(t)

[[1]]
[1] "문장"   "을"     "입력하" "ㅂ니다" "."

[[2]]
[1] "여러"   "문장"   "을"     "넣"     "습니다" "."

nouns(t)

[[1]]
[1] "문장"

[[2]]
[1] "문장"

verbs(t)

[[1]]
[1] "입력하"

[[2]]
[1] "넣"
```

## Example / 사용자 사전

- 만들기 & 등록하기
```
np <- c("청하", "트와이스", "티키타카", "TIKITAKA", "오마이걸")  
cp <- c("자유여행", "방역당국", "코로나19", "주술부", "완전주의")  
caret <- c("주어^역할", "주어^술어^구조", "하급^공무원")  
vv <- c("카톡하다", "인스타하다")  
va <- c("혜자스럽다", "창렬하다")  
make_custom_dict(t, "sample", np, cp, caret, vv, va)

[1] "sample : 업데이트 성공"
```
- 사전 기능 테스트

| 문장 | 사전이 없을때 결과 | 사전이 적용된 결과 | 설명 |
| ------ | ------ | ------ | ------ |
| 효정이는 **오마이걸**의 리덥니다 | [1,] "효정이" "NNP" <br>[2,] "는"     "JX"<br>[3,] "오마이" "NNG"<br>[4,] "걸"     "NNG"<br>[5,] "의"     "JKG"<br>[6,] "리더"   "NNG"<br>[7,] "이"     "VCP"<br>[8,] "ㅂ니다" "EF" | [1,] "효정이"   "NNP"<br>[2,] "는"       "JX"<br>[3,] <b>"오마이걸" "NNP"</b><br>[4,] "의"       "JKG"<br>[5,] "리더"     "NNG"<br>[6,] "이"       "VCP"<br>[7,] "ㅂ니다"   "EF" | '오마이걸'이 고유명사(NNP)로 처리 |
| **자유여행**으로 갈겁니다 | [1,] "자유"   "NNG"<br>[2,] "여행"   "NNG"<br>[3,] "으로"   "JKB"<br>[4,] "가"     "VV"<br>[5,] "ㄹ"     "ETM"<br>[6,] "거"     "NNB"<br>[7,] "이"     "VCP"<br>[8,] "ㅂ니다" "EF" | [1,] <b>"자유여행" "NNG"</b><br>[2,] "으로"     "JKB"<br>[3,] "가"       "VV"<br>[4,] "ㄹ"       "ETM"<br>[5,] "거"       "NNB"<br>[6,] "이"       "VCP"<br>[7,] "ㅂ니다"   "EF"| '자유여행'이 복합명사로 한 단어처럼 처리 |
| 이따가 **카톡해**라 | [1,] "이따가" "MAG"<br>[2,] "카톡"   "NNP"<br>[3,] "하"     "VV"<br>[4,] "아라"   "EF"<br> | [1,] "이따가" "MAG"<br>[2,] <b>"카톡하" "VV"</b><br>[3,] "아라"   "EF"<br> | '카톡하다'가 '카톡(명사)+하'가 아니라 동사로 처리 |


## Example / 맞춤법 교정

```
r <- correct_grammar("이거 안되요. 학교에 갔읍니다.")
revised_text(r)

[1] "이거 안되요. 학교에 갔습니다."

revisions(r)

     origin   revised category            help
1 갔읍니다. 갔습니다. STANDARD STANDARD-읍니다
```

사용자 사전을 함께 쓰려면 이름을 넘깁니다. 여럿을 주면 앞에 온 것이 우선합니다.

```
correct_grammar("문장", custom_dict_names = c("sample"))
```

## Example / 동형이의어 의미 구분

같은 글자가 여러 뜻을 가질 때 어느 뜻인지 골라 줍니다. `with_sense = TRUE` 로 분석한
결과에만 값이 들어 있고, 서버에 WSD 모델이 실려 있어야 합니다.

```
t <- tagger("나는 밤에 밤을 먹었다.", with_sense = TRUE)
senses(t)

  sentence morph tag sense_no meaning                       probability
1        1    밤 NNG        2 밤나무의 열매. ...              0.5513565
2        1    밤 NNG        2 밤나무의 열매. ...              0.7676746
3        1    먹  VV        2 음식 따위를 입을 통하여 ...     0.9777783
```

## Example / 우리말샘 사전 검색

완성형 한글로는 "초성이 ㅅ 이고 종성이 ㄴ 인 음절" 같은 조건을 쓸 수 없습니다.
자소 슬롯 패턴으로 찾습니다.

```
dict_words(search_dict("{ㅅ//ㄴ}다", pos = "동사"))

[1] "신다"

dict_words(search_dict("아지", anchor = "suffix", limit = 5))

[1] "아지"   "가아지" "강아지" "개아지" "갱아지"
```

패턴 문법은 이렇습니다.

| 표기 | 뜻 |
| --- | --- |
| `다` | 그 음절 그대로 |
| `{초/중/종}` | 한 음절의 자소 조건. 비우거나 `.` 이면 아무거나 |
| `-` (종성 자리) | 받침 없음 |
| `+` (종성 자리) | 받침 있음 |
| `*` | 음절 0개 이상 |
| `?` | 음절 정확히 1개 |

`anchor` 는 `word`(기본)·`prefix`·`suffix`·`contains` 중에 고릅니다.

## 긴 글

바른 엔진 자체에는 글자 수 제약이 없지만, 클라우드 서비스(api.bareun.ai)는 용량 때문에 요청 한 번에 처리하는 양을 5,000자로 둡니다. 5,000자를 넘는 글은 앞부분만 처리하고 응답의 `truncation` 필드에 알리므로, 5,000자 이하로 나눠 보내 주세요. 이 기준은 운영 상황에 따라 바뀔 수 있으니 숫자를 코드에 박지 말고 `truncation` 의 `processed_chars`·`dropped_chars` 로 판단하세요.
설치형(자체 서버)은 기본 제한이 없고, 서버 설정(`requestCharLimit`)으로 바꿀 수 있습니다.

맞춤법 교정은 긴 글을 세션으로 나눠 보내는 방법이 있습니다. 아래 "긴 문서는 세션으로 나눠
보내기" 를 보세요.

잘리면 R 이 `bareun_truncated_warning` 경고를 올리고, `truncation()` 으로 자세한 값을
읽을 수 있습니다. 기존 함수의 반환값은 그대로입니다. 결과 안의 위치는 모두 보낸 글의
처음 기준이고, 뒷부분은 결과에 들어 있지 않습니다.

```
r <- correct_grammar(long_text)   # 5,001자 이상
# Warning: 요청 글이 너무 길어 앞 4991자만 처리했습니다. 뒤 N자는 처리하지 않았습니다 ...

is_truncated(r)
[1] TRUE

tr <- truncation(r)
tr$original_chars         # 보낸 글자 수
tr$processed_chars        # 처리한 글자 수
tr$dropped_chars          # 버린 글자 수
tr$dropped_begin_offset   # 버린 구간의 시작 위치(UTF8 바이트)
tr$message                # 서버의 안내 문구
tr$cut_mid_word           # 글자 중간에서 끊었는지
```

뒷부분까지 처리하려면 처리한 글자 수만큼 떼어 내고 나머지를 다시 보냅니다.

```
rest <- substring(long_text, truncation(r)$processed_chars + 1)
```

`tagger()`·`analyze_text()`·`correct_grammar()` 모두 같습니다. 경고를 끄려면
`suppressWarnings()` 나 `withCallingHandlers()` 로 `bareun_truncated_warning` 만
받아 처리하세요.

## 긴 문서는 세션으로 나눠 보내기

바른 엔진 자체에는 글자 수 제약이 없지만, 클라우드 서비스(api.bareun.ai)는 용량 때문에 요청 한 번에 처리하는 양을 5,000자로 둡니다. 5,000자를 넘는 글은 앞부분만 처리하고 응답의 `truncation` 필드에 알리므로, 긴 글은 세션(`OpenSession`, `CloseSession`)을 열고 문단 단위로 5,000자 이하씩 보내 주세요(세션 안의 요청은 한 문서로 이어져 처리되고, 5,000자 기준은 각 요청에 똑같이 걸립니다). 이 기준은 운영 상황에 따라 바뀔 수 있으니 숫자를 코드에 박지 말고 `truncation` 의 `processed_chars`·`dropped_chars` 로 판단하세요. 짧은 문단 요청은 서버가 한 번에 쓰는 메모리와 시간이 작아 긴 한 요청보다 안정되게 처리되며, 이는 서버 처리 부담에 관한 설명이고 요금이 달라진다는 뜻은 아닙니다.

R 에서는 `open_session()` 에서 사용자 사전과 교정 옵션을 한 번 정하고, 세션 호출에서는
`correct_grammar()` 에 준 `custom_dict_names` 와 옵션이 무시됩니다(세션을 열 때 정한 값이 쓰입니다).
숫자는 바뀔 수 있으니 위 "긴 글" 절처럼 `truncation()` 으로 판단하세요. 세션은 맞춤법 교정에만 있고 형태소 분석(`tagger()`)에는 없습니다.

```
s <- open_session(custom_dict_names = c("sample"))

paragraphs <- strsplit(long_text, "\n")[[1]]
out <- character(0)
for (p in paragraphs[nzchar(paragraphs)]) {
  r <- correct_grammar(p, session = s)
  out <- c(out, revised_text(r))
}

close_session(s)       # 호출하지 않아도 서버가 유휴 10분, 최대 1시간 뒤에 닫습니다
```

세션은 열 때 쓴 API 키로만 쓸 수 있고, 동시에 열 수 있는 수에 상한이 있습니다.
다 쓰면 닫아서 상한을 돌려받으세요.

- `session_revision(r)`: 그 결과를 만든 시점의 세션 개정 번호(세션 없이 교정했으면 `NA`).
  번호가 오르면 세션이 새 단어를 확정한 것이라 앞 결과가 달라졌을 수 있습니다.
- `session_events(s, since_revision = 이전번호)`: 무엇이 확정됐는지 `revision`, `kind`, `word` 표로 받습니다.

세션 오류는 `bareun_session_error` 조건으로 올라오고, `e$reason` 으로 가릅니다.

| reason | 뜻 | 할 일 |
| --- | --- | --- |
| `SESSION_NOT_FOUND` | 서버가 모르는 세션(닫음, 서버 재시작) | `open_session()` 을 다시 하고 필요한 앞부분부터 다시 보냄 |
| `SESSION_EXPIRED` | 수명(유휴 10분, 최대 1시간)이 다함 | 위와 같음 |
| `SESSION_STORE_UNAVAILABLE` | 서버가 세션 저장소에 닿지 못함 | 세션을 다시 열지 말고 잠시 뒤 다시 하거나, 세션 없이 보냄 |

```
tryCatch(
  correct_grammar(p, session = s),
  bareun_session_error = function(e) {
    if (e$reason %in% c("SESSION_NOT_FOUND", "SESSION_EXPIRED")) {
      s <<- open_session()
    }
    stop(e)
  }
)
```

## 오류 처리

서버 호출이 실패하면 종류를 구분할 수 있는 조건(condition)이 올라옵니다.

| 클래스 | 언제 |
| --- | --- |
| `bareun_connection_error` | 서버에 닿지 못함 (주소 오타·미기동·방화벽) |
| `bareun_auth_error` | API 키가 없거나 유효하지 않음, 라이선스 만료 |
| `bareun_unimplemented_error` | 그 서버가 제공하지 않는 서비스 (교정 빌드가 아님) |
| `bareun_server_error` | 서버 내부 오류 (5xx) |
| `bareun_request_error` | 그 밖의 4xx |
| `bareun_session_error` | 교정 세션 오류. `e$reason` 으로 가름(위 "세션" 절) |
| `bareun_argument_error` | 인자가 잘못됨. 서버를 부르기 전에 걸린다 |

```
tryCatch(
  correct_grammar("문장"),
  bareun_auth_error = function(e) message("API 키를 확인하세요"),
  bareun_connection_error = function(e) message("서버 주소를 확인하세요")
)
```

by [bareun.ai](https://bareun.ai) = [baikal.ai](https://baikal.ai) X [Korea Press Foundation](https://www.bigkinds.or.kr)
