/**
 * @file PJson tree-sitter grammar
 * @description 对应 https://github.com/alanthinker/PJson 的自定义格式:
 *   - 无引号属性名 (任意可打印字符直到冒号)
 *   - 行注释 // 与块注释 /* *\/
 *   - 双引号/单引号字符串 (带转义)
 *   - GA 高级字符串: `tag`...`tag` 或 ``...`` (可含换行/引号/反斜杠)
 *   - 尾逗号
 * 解析策略为"结构 + 容错": object/array/pair 尽量结构化(以便键名上色),
 * 无法结构化的字符落入 identifier/whitespace/plain, 保证全文无 ERROR 空洞。
 */
module.exports = grammar({
  // 注释与空白可出现在任何位置 (对象成员之间等)
  extras: $ => [ $.whitespace, $.comment ],

  // GA 高级字符串由 external scanner 状态机产出:
  //   ga_open  = `tag` 或 `` (空 tag)
  //   ga_body  = 正文片段 (stray 反引号也归入 body)
  //   ga_close = `tag` 或 `` (必须与开 tag 完全一致)
  externals: $ => [$.ga_open, $.ga_body, $.ga_close],

  name: "pjson",

  rules: {
    source_file: $ => repeat($._any),

    _any: $ => choice(
      $.object,
      $.array,
      $.pair,
      $.comment,
      $.string,
      $.string_single,
      $.ga_string,
      $.number,
      $.keyword,
      $.whitespace,
      $.identifier,
      $.plain,
    ),

    object: $ => seq(
      "{",
      repeat(seq($._member, optional(","))),
      "}",
    ),

    array: $ => seq(
      "[",
      repeat(seq($._value, optional(","))),
      "]",
    ),

    _member: $ => choice($.pair, $._value),

    pair: $ => seq(
      field("key", choice($.string, $.string_single, $.ga_string, $.identifier)),
      ":",
      $._value,
    ),

    _value: $ => choice(
      $.string,
      $.string_single,
      $.ga_string,
      $.number,
      $.keyword,
      $.object,
      $.array,
    ),

    string: $ => token(seq('"', repeat(choice(/[^"\\]+/, /\\./)), '"')),

    string_single: $ => token(seq("'", repeat(choice(/[^'\\]+/, /\\./)), "'")),

    // GA 高级字符串: 空 tag ``...`` 与带 tag `tag`...`tag`
    // 由 external scanner 状态机切分, 语义与 VSCode tmGrammar 一致
    ga_string: $ => seq(
      $.ga_open,
      repeat($.ga_body),
      $.ga_close,
    ),

    comment: $ => token(choice(
      /\/\/[^\n]*/,
      /\/\*[\s\S]*?\*\//,
    )),

    number: $ => token(/-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?/),

    keyword: $ => token(prec(1, /true|false|null/)),

    whitespace: $ => /[ \t\r\n]+/,

    // 未加引号的键名、以及任何裸露单词
    identifier: $ => /[^{}\[\],:"'`\\\s]+/,

    plain: $ => /./,
  },
});