; What's in these goes further right than the line they start on.
[
  (function_binding)
  (value_binding)
  (assignment)
  (type_definition)
  (lambda)
  (arm)
  (if)
  (while)
  (for)
  (list)
  (record)
  (field)
  (record_type)
  (parenthesized)
  (tuple)
] @indent

; A line that's being started belongs to one of these if there's nothing in it yet, or if what's in it has lines of its own. After
; something like `let x = 1` it doesn't.
(function_binding !body) @extend
(value_binding !body) @extend
(type_definition !body) @extend
(assignment !value) @extend
(field !value) @extend
(lambda !body) @extend
(arm !body) @extend
(while !body) @extend
(for !body) @extend
(if ["then" "else"] .) @extend
(match "with" @extend .)

(function_binding body: (block)) @extend
(value_binding body: (block)) @extend
(assignment value: (block)) @extend
(field value: (block)) @extend
(lambda body: (block)) @extend
(arm body: (block)) @extend
(while body: (block)) @extend
(for body: (block)) @extend
(if then: (block) !else) @extend
(if else: (block)) @extend
((type_definition body: (_) @_body) @extend (#not-same-line? @extend @_body))

; `(fun x ->` before there's more of it.
((ERROR "->") @indent @extend (#set! "scope" "all"))

[")" "]" "}"] @outdent
(if ["then" "else" "elif"] @outdent)
