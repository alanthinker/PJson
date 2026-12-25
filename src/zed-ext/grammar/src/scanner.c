#include "tree_sitter/parser.h"
#include <stdlib.h>
#include <string.h>

// PJson GA 高级字符串 external scanner
// 语义与 VSCode tmGrammar / PJsonReader 一致:
//   - 开 tag: `tag` 或 `` (空 tag)
//   - 闭合 tag 必须与开 tag 完全一致: `tag`...`tag`
//   - 正文中 stray 反引号 (不构成闭合) 归入 body (与 VSCode 相同上红色)
// 状态机: 0 = 串外, 1 = 串内
// token: GA_OPEN = `tag` / ``; GA_BODY = 正文片段; GA_CLOSE = `tag` / ``

enum TokenType { GA_OPEN, GA_BODY, GA_CLOSE };

#define TAG_MAX 128

typedef struct {
  int state;              // 0 = 串外, 1 = 串内
  char tag[TAG_MAX];
  uint32_t tag_len;
} Scanner;

void *tree_sitter_pjson_external_scanner_create(void) {
  Scanner *s = calloc(1, sizeof(Scanner));
  return s;
}

void tree_sitter_pjson_external_scanner_destroy(void *p) { free(p); }

unsigned tree_sitter_pjson_external_scanner_serialize(void *p, char *buf) {
  Scanner *s = (Scanner *)p;
  uint32_t n = 0;
  buf[n++] = (char)s->state;
  memcpy(buf + n, s->tag, s->tag_len);
  n += s->tag_len;
  return n;
}

void tree_sitter_pjson_external_scanner_deserialize(void *p, const char *buf,
                                                    unsigned len) {
  Scanner *s = (Scanner *)p;
  s->state = len > 0 ? (unsigned char)buf[0] : 0;
  s->tag_len = len > 1 ? len - 1 : 0;
  if (s->tag_len) memcpy(s->tag, buf + 1, s->tag_len);
}

bool tree_sitter_pjson_external_scanner_scan(void *vp, TSLexer *lexer,
                                             const bool *whitelist) {
  Scanner *s = (Scanner *)vp;

  if (s->state == 0) {
    if (lexer->lookahead != '`') return false;
    if (!whitelist[GA_OPEN]) return false;
    // 消耗开反引号
    lexer->advance(lexer, false);
    lexer->mark_end(lexer);
    // 读 tag
    uint32_t tl = 0;
    while (true) {
      int32_t c = lexer->lookahead;
      if (c == '`') {
        // 开 tag 结束
        lexer->advance(lexer, false);
        lexer->mark_end(lexer);
        lexer->result_symbol = GA_OPEN;
        s->state = 1;
        s->tag_len = tl;
        return true;
      }
      if (c == 0) return false;          // 未闭合
      if (tl < TAG_MAX) s->tag[tl++] = (char)c;
      lexer->advance(lexer, false);
      lexer->mark_end(lexer);
    }
  }

  // state == 1: 串内
  if (lexer->lookahead == '`') {
    // 尝试闭合: 先消耗反引号与 tag, 若不匹配则归 body
    lexer->advance(lexer, false);
    lexer->mark_end(lexer);
    uint32_t i = 0;
    bool mismatch = false;
    while (i < s->tag_len) {
      if (lexer->lookahead != (int32_t)(unsigned char)s->tag[i]) {
        mismatch = true;
        break;
      }
      lexer->advance(lexer, false);
      i++;
    }
    if (!mismatch && lexer->lookahead == '`') {
      // 闭合成功
      lexer->advance(lexer, false);
      lexer->mark_end(lexer);
      lexer->result_symbol = GA_CLOSE;
      s->state = 0;
      return true;
    }
    // 不匹配: 已消耗字符归 body
    lexer->mark_end(lexer);
    lexer->result_symbol = GA_BODY;
    s->state = 1;
    return true;
  }

  // 贪心 body: 消耗到下一个反引号或 EOF
  if (lexer->lookahead == 0) return false;
  while (lexer->lookahead && lexer->lookahead != '`') {
    lexer->advance(lexer, false);
    lexer->mark_end(lexer);
  }
  lexer->result_symbol = GA_BODY;
  // state 保持 1
  return true;
}