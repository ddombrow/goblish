[(function_binding) (lambda) (function) (arm) (for) (block)] @local.scope

(parameters (identifier) @local.definition.parameter)
(parameters (typed_pattern pattern: (identifier) @local.definition.parameter))

(value_binding pattern: (identifier) @local.definition.var)
(for pattern: (identifier) @local.definition.var)
(arm pattern: (identifier) @local.definition.var)

; These are only ever in patterns.
(tuple_pattern (identifier) @local.definition.var)
(list_pattern (identifier) @local.definition.var)
(cons_pattern (identifier) @local.definition.var)
(constructor_pattern value: (identifier) @local.definition.var)
(parenthesized_pattern (identifier) @local.definition.var)
(field_pattern pattern: (identifier) @local.definition.var)
(field_pattern name: (field_name) @local.definition.var !pattern)

; What's after a `.` and the names of fields are other nodes.
(identifier) @local.reference
