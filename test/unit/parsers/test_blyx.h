void test_blyx_comments() {
  test_parser_verify_parse(
    test_parser_sourcefile("blyx", " //comment"),
    "blyx", "", "//comment", 0
  );
  test_parser_verify_parse(
    test_parser_sourcefile("blyx", " /* block comment */"),
    "blyx", "", "/* block comment */", 0
  );
}

void test_blyx_comment_entities() {
  test_parser_verify_entity(
    test_parser_sourcefile("blyx", " //comment"),
    "comment", "//comment"
  );
  test_parser_verify_entity(
    test_parser_sourcefile("blyx", "/*\ncomment\n*/"),
    "comment", "/*\ncomment\n*/"
  );
}

void test_blyx_string_with_comment_marker() {
  test_parser_verify_parse(
    test_parser_sourcefile("blyx", "let s = \"// not a comment\";"),
    "blyx", "let s = \"// not a comment\";", "", 0
  );
}

void test_blyx_multiline_string() {
  test_parser_verify_parse(
    test_parser_sourcefile("blyx", "let s = \"first\nsecond\";"),
    "blyx", "let s = \"first\nsecond\";", "", 0
  );
  test_parser_verify_parse(
    test_parser_sourcefile("blyx", "let s = \"first\n\";"),
    "blyx", "let s = \"first\n\";", "", 0
  );
}

void all_blyx_tests() {
  test_blyx_comments();
  test_blyx_comment_entities();
  test_blyx_string_with_comment_marker();
  test_blyx_multiline_string();
}
