(source_file (let (function_binding name: (identifier) @name) @definition.function))
(source_file (let (value_binding pattern: (identifier) @name) @definition.constant))
(type_definition name: (type_name) @name) @definition.type
(call function: (identifier) @name) @reference.call
(call function: (qualified name: (identifier) @name)) @reference.call
