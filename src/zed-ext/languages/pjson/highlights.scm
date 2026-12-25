(comment) @comment

[
  (string)
  (string_single)
  (ga_body)
] @string

[
  (ga_open)
  (ga_close)
] @keyword.control

(pair
  key: (string) @property)

(pair
  key: (identifier) @invalid)

(number) @number

(keyword) @boolean

[
  ","
  ":"
] @punctuation.delimiter

[
  "{"
  "}"
  "["
  "]"
] @punctuation.bracket
