(source_file (let "let" @context (function_binding name: (identifier) @name) @item))
(source_file (let "let" @context (value_binding pattern: (identifier) @name) @item))
(type_definition "type" @context name: (type_name) @name) @item
(case name: (constructor) @name) @item
(field_declaration name: (field_name) @name) @item
