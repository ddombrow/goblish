(function_binding body: (_) @function.inner) @function.outer
(lambda body: (_) @function.inner) @function.outer
(function body: (_) @function.inner) @function.outer
(function (arm)+ @function.inner) @function.outer
(type_definition body: (_) @class.inner) @class.outer

(parameters (_) @parameter.inner @parameter.outer)
(call argument: (_) @parameter.inner @parameter.outer)

(comment) @comment.inner
(comment)+ @comment.outer

