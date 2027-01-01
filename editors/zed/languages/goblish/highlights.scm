; Zed's names for what `editors/tree-sitter-goblish/queries/highlights.scm` has.

(comment) @comment

["let" "rec" "and" "type" "of"] @keyword
["mut" "mutable"] @keyword
["fun" "fn"] @keyword
"import" @keyword
["if" "then" "else" "elif" "match" "with" "when" "function"] @keyword
["while" "for" "in" "do"] @keyword

(number) @number
(character) @string.special
(boolean) @boolean
(unit) @constant.builtin
(string) @string
(text ["$\"" "$\"\"\"" "\"" "\"\"\""] @string)
(text (string_content) @string)
(escape_sequence) @string.escape
(hole ["{" "}"] @punctuation.special)

(type_name) @type
(type_variable) @type
(module) @namespace
(constructor) @constructor

(function_binding name: (identifier) @function)
(call function: (identifier) @function)
(call function: (qualified name: (identifier) @function))
(binary operator: "|>" right: (identifier) @function)
(binary operator: "|>" right: (qualified name: (identifier) @function))
(parameters (identifier) @variable.parameter)
(parameters (typed_pattern pattern: (identifier) @variable.parameter))

(field_name) @property
(wildcard) @variable.special

(binary operator: _ @operator)
(operator_function ["|>" "||" "&&" "=" "<>" "<" "<=" ">" ">=" "@" "::" "+" "-" "*" "/" "%"] @operator)
(negation "-" @operator)
(cons_pattern "::" @operator)
(tuple_type "*" @operator)
(value_binding "=" @operator)
(function_binding "=" @operator)
(type_definition "=" @operator)
(field "=" @operator)
(field_pattern "=" @operator)
["->" "=>" "<-" ".." "|"] @operator

["(" ")" "[" "]"] @punctuation.bracket
(record ["{" "}"] @punctuation.bracket)
(record_type ["{" "}"] @punctuation.bracket)
(record_pattern ["{" "}"] @punctuation.bracket)
(type_arguments ["<" ">"] @punctuation.bracket)
(type_parameters ["<" ">"] @punctuation.bracket)
["," ":" "."] @punctuation.delimiter
