(function_binding body: (_) @function.inside) @function.around
(lambda body: (_) @function.inside) @function.around
(function body: (_) @function.inside) @function.around
(function (arm)+ @function.inside) @function.around
(type_definition body: (_) @class.inside) @class.around

(parameters (_) @parameter.inside @parameter.around)
(call argument: (_) @parameter.inside @parameter.around)

(comment) @comment.inside
(comment)+ @comment.around

(arm body: (_) @entry.inside) @entry.around
(field value: (_) @entry.inside) @entry.around
(list (_) @entry.around)
