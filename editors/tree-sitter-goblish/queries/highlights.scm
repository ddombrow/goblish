; The names are those of Helix. No two patterns are about the same thing, so their order doesn't matter.

(comment) @comment.line

["let" "rec" "and" "type" "of"] @keyword
["mut" "mutable"] @keyword.storage.modifier
["fun" "fn"] @keyword.function
"import" @keyword.control.import
["if" "then" "else" "elif" "match" "with" "when" "function"] @keyword.control.conditional
["while" "for" "in" "do"] @keyword.control.repeat

(number) @constant.numeric
(character) @constant.character
(boolean) @constant.builtin.boolean
(unit) @constant.builtin
(string) @string
(text ["$\"" "$\"\"\"" "\"" "\"\"\""] @string)
(text (string_content) @string)
(escape_sequence) @constant.character.escape
(hole ["{" "}"] @punctuation.special)

(type_name) @type
(type_variable) @type.parameter
(module) @namespace
(constructor) @constructor

(function_binding name: (identifier) @function)
(call function: (identifier) @function)
(call function: (qualified name: (identifier) @function))
(binary operator: "|>" right: (identifier) @function)
(binary operator: "|>" right: (qualified name: (identifier) @function))
(parameters (identifier) @variable.parameter)
(parameters (typed_pattern pattern: (identifier) @variable.parameter))

(field_name) @variable.other.member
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
