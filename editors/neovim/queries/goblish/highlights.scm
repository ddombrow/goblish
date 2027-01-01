; Neovim's names for what `editors/tree-sitter-goblish/queries/highlights.scm` has. Where two fit, the later one counts.

(identifier) @variable

(comment) @comment @spell

["let" "rec" "and" "type" "of"] @keyword
["mut" "mutable"] @keyword.modifier
["fun" "fn"] @keyword.function
"import" @keyword.import
["if" "then" "else" "elif" "match" "with" "when" "function"] @keyword.conditional
["while" "for" "in" "do"] @keyword.repeat

(number) @number
(character) @character
(boolean) @boolean
(unit) @constant.builtin
(string) @string
(text ["$\"" "$\"\"\"" "\"" "\"\"\""] @string)
(text (string_content) @string)
(escape_sequence) @string.escape
(hole ["{" "}"] @punctuation.special)

(type_name) @type
(type_variable) @type
(module) @module
(constructor) @constructor

(function_binding name: (identifier) @function)
(call function: (identifier) @function.call)
(call function: (qualified name: (member) @function.call))
(binary operator: "|>" right: (identifier) @function.call)
(binary operator: "|>" right: (qualified name: (member) @function.call))
(parameters (identifier) @variable.parameter)
(parameters (typed_pattern pattern: (identifier) @variable.parameter))

(field_name) @variable.member
(wildcard) @variable.builtin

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
