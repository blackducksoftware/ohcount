/************************* Required for every parser *************************/
#ifndef OHCOUNT_BLYX_PARSER_H
#define OHCOUNT_BLYX_PARSER_H

#include "../parser_macros.h"

// the name of the language
const char *BLYX_LANG = LANG_BLYX;

// the languages entities
const char *blyx_entities[] = {
  "space", "comment", "string", "number",
  "keyword", "identifier", "operator", "any"
};

// constants associated with the entities
enum {
  BLYX_SPACE = 0, BLYX_COMMENT, BLYX_STRING, BLYX_NUMBER,
  BLYX_KEYWORD, BLYX_IDENTIFIER, BLYX_OPERATOR, BLYX_ANY
};

/*****************************************************************************/

%%{
  machine blyx;
  write data;
  include common "common.rl";

  # Line counting machine

  action blyx_ccallback {
    switch(entity) {
    case BLYX_SPACE:
      ls
      break;
    case BLYX_ANY:
      code
      break;
    case INTERNAL_NL:
      std_internal_newline(BLYX_LANG)
      break;
    case NEWLINE:
      std_newline(BLYX_LANG)
    }
  }

  blyx_line_comment =
    '//' @comment (
      escaped_newline %{ entity = INTERNAL_NL; } %blyx_ccallback
      |
      ws
      |
      (nonnewline - ws) @comment
    )*;
  blyx_block_comment =
    '/*' @comment (
      newline %{ entity = INTERNAL_NL; } %blyx_ccallback
      |
      ws
      |
      (nonnewline - ws) @comment
    )* :>> '*/';
  blyx_comment = blyx_line_comment | blyx_block_comment;

  blyx_dq_str =
    '"' @code (
      escaped_newline %{ entity = INTERNAL_NL; } %blyx_ccallback
      |
      newline %{ entity = INTERNAL_NL; } %blyx_ccallback
      |
      ws
      |
      [^\r\n\f\t "\\] @code
      |
      '\\' nonnewline @code
    )* '"' @code;
  blyx_sq_str =
    '\'' @code (
      [^\r\n\f'\\] @code
      |
      '\\' nonnewline @code
    )* '\'';
  blyx_string = blyx_dq_str | blyx_sq_str;

  blyx_line := |*
    spaces    ${ entity = BLYX_SPACE; } => blyx_ccallback;
    blyx_comment;
    blyx_string;
    newline   ${ entity = NEWLINE; } => blyx_ccallback;
    ^space    ${ entity = BLYX_ANY;   } => blyx_ccallback;
  *|;

  # Entity machine

  action blyx_ecallback {
    callback(BLYX_LANG, blyx_entities[entity], cint(ts), cint(te), userdata);
  }

  blyx_line_comment_entity = '//' (escaped_newline | nonnewline)*;
  blyx_block_comment_entity = '/*' any* :>> '*/';
  blyx_comment_entity = blyx_line_comment_entity | blyx_block_comment_entity;

  blyx_string_entity = dq_str_with_escapes | sq_str_with_escapes;

  blyx_int_suffix = [iu] ('8' | '16' | '32' | '64' | '128' | 'size');
  blyx_float_suffix_ty = 'f' ('32' | '64');
  blyx_dec_lit = [0-9_]+;
  blyx_exponent = [Ee] [\-+]? blyx_dec_lit;
  blyx_float_suffix = (blyx_exponent | '.' blyx_dec_lit blyx_exponent?)?
                      blyx_float_suffix_ty?;
  blyx_num_suffix = blyx_int_suffix | blyx_float_suffix;

  blyx_number_entity = [1-9]     [0-9_]*       blyx_num_suffix?
                     | '0' (     [0-9_]*       blyx_num_suffix?
                           | 'b' [01_]+        blyx_int_suffix?
                           | 'o' [0-7_]+       blyx_int_suffix?
                           | 'x' [0-9A-Fa-f_]+ blyx_int_suffix?);

  blyx_identifier_entity = (alpha | '_') (alnum | '_')*;

  blyx_keyword_entity =
    'actor' | 'as' | 'async' | 'await' | 'break' | 'const' | 'continue' |
    'dyn' | 'else' | 'enum' | 'extern' | 'false' | 'fn' | 'for' |
    'generate' | 'gpu' | 'if' | 'impl' | 'in' | 'let' | 'loop' | 'match' |
    'mod' | 'move' | 'mut' | 'null' | 'orchestrate' | 'parallel' | 'pub' |
    'reason' | 'ref' | 'return' | 'self' | 'spawn' | 'struct' | 'super' |
    'task' | 'tensor' | 'trait' | 'true' | 'type' | 'unsafe' | 'use' |
    'where' | 'while';

  blyx_operator_entity = [+\-/*%<>!=^&|?~:;.,()\[\]{}@];

  blyx_entity := |*
    space+                 ${ entity = BLYX_SPACE;      } => blyx_ecallback;
    blyx_comment_entity    ${ entity = BLYX_COMMENT;    } => blyx_ecallback;
    blyx_string_entity     ${ entity = BLYX_STRING;     } => blyx_ecallback;
    blyx_number_entity     ${ entity = BLYX_NUMBER;     } => blyx_ecallback;
    blyx_keyword_entity    ${ entity = BLYX_KEYWORD;    } => blyx_ecallback;
    blyx_identifier_entity ${ entity = BLYX_IDENTIFIER; } => blyx_ecallback;
    blyx_operator_entity   ${ entity = BLYX_OPERATOR;   } => blyx_ecallback;
    ^(space | digit)       ${ entity = BLYX_ANY;        } => blyx_ecallback;
  *|;
}%%

/************************* Required for every parser *************************/

/* Parses a string buffer with Blyx code.
 *
 * @param *buffer The string to parse.
 * @param length The length of the string to parse.
 * @param count Integer flag specifying whether or not to count lines. If yes,
 *   uses the Ragel machine optimized for counting. Otherwise uses the Ragel
 *   machine optimized for returning entity positions.
 * @param *callback Callback function. If count is set, callback is called for
 *   every line of code, comment, or blank with 'lcode', 'lcomment', and
 *   'lblank' respectively. Otherwise callback is called for each entity found.
 */
void parse_blyx(char *buffer, int length, int count,
                void (*callback) (const char *lang, const char *entity, int s,
                                  int e, void *udata),
                void *userdata
  ) {
  init

  %% write init;
  cs = (count) ? blyx_en_blyx_line : blyx_en_blyx_entity;
  %% write exec;

  // if no newline at EOF; callback contents of last line
  if (count) { process_last_line(BLYX_LANG) }
}

#endif
