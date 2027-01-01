(function_binding body: (_) @function.inside) @function.around
(lambda body: (_) @function.inside) @function.around
(function body: (_) @function.inside) @function.around
(function (arm)+ @function.inside) @function.around
(type_definition body: (_) @class.inside) @class.around
(comment)+ @comment.around
