((source_file (let "let" @context (function_binding name: (identifier) @name)) @item)
  (#not-match? @item "^let\\s+rec\\b"))
(source_file (let . "let" @context . (value_binding pattern: (identifier) @name)) @item)
; With `and` there are several in one `let`, so each is an item without it.
(source_file (let "rec" (function_binding name: (identifier) @name) @item))
(type_definition "type" @context name: (type_name) @name) @item
(case name: (constructor) @name) @item
(field_declaration name: (field_name) @name) @item
