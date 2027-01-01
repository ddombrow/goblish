[(function_binding) (lambda) (function) (arm) (for) (block)] @local.scope

(parameters (identifier) @local.definition.variable.parameter)
(parameters (typed_pattern pattern: (identifier) @local.definition.variable.parameter))

(value_binding pattern: (identifier) @local.definition.variable)
(for pattern: (identifier) @local.definition.variable)
(arm pattern: (identifier) @local.definition.variable)

; These are only ever in patterns.
(tuple_pattern (identifier) @local.definition.variable)
(list_pattern (identifier) @local.definition.variable)
(cons_pattern (identifier) @local.definition.variable)
(constructor_pattern value: (identifier) @local.definition.variable)
(parenthesized_pattern (identifier) @local.definition.variable)
(field_pattern pattern: (identifier) @local.definition.variable)
(field_pattern name: (field_name) @local.definition.variable !pattern)

; What's after a `.` and the names of fields are other nodes.
(identifier) @local.reference
