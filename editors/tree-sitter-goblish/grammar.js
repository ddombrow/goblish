/// The grammar of Goblish, as `lang/src/parser.blood` has it. What goes by columns is in `src/scanner.c`.

const PREC = { body: -1, or: 1, and: 2, compare: 3, append: 4, cons: 5, add: 6, multiply: 7, negate: 8, call: 9, field: 10 };

/// What's in a bracket that ends blocks and cases by itself.
const free = ($, ...rule) => seq($._free, ...rule, $._free_end);
/// While something is being written, the end of its definition can come before this.
const must = ($, token) => choice(token, $._cut_off);
/// Things between brackets, each followed by a comma or by another one on a line of its own.
const items = ($, rule) => repeat(seq($._item, rule, $._item_end, optional(',')));

module.exports = grammar({
  name: 'goblish',

  word: $ => $.identifier,

  // Otherwise the `let` after an unfinished definition would be read as a name.
  reserved: {
    global: _ => [
      'let', 'rec', 'mut', 'mutable', 'and', 'fun', 'fn', 'function', 'if', 'then', 'else', 'elif', 'match', 'with', 'when',
      'type', 'import', 'of', 'true', 'false', 'while', 'do', 'for', 'in',
    ],
  },

  extras: $ => [/\s/, $.comment],

  externals: $ => [
    // The order is that of `enum Token` in the scanner. First what has no text of its own.
    $._next_definition,
    $._next,
    $._open,
    $._close,
    $._arms,
    $._arms_if_bar,
    $._arms_end,
    $._free,
    $._free_end,
    $._item,
    $._item_end,
    $._bar,
    $._prefix_minus,
    // Before an `else` or `and` that goes on with what's here.
    $._more,
    // The text between quotes, for each kind of text.
    $._plain,
    $._long_plain,
    $._piece,
    $._long_piece,
    // In place of anything that's missing at the end of a definition, or of a closing quote at the end of its line.
    $._cut_off,
    // These are read by the lexer. They're here so that the scanner knows if one can come next: if not, it ends what's around.
    ')', ']', '}', ',', ':', '..',
    '|>', '||', '&&', '=', '<>', '<', '<=', '>', '>=', '@', '::', '+', '-', '*', '/', '%',
    'then', 'else', 'elif', 'with', 'do', 'in', 'when', 'and',
    // Never used, so it's only possible while the parser recovers from a mistake.
    $._recovering,
  ],

  supertypes: $ => [$.expression, $.pattern, $.type],

  rules: {
    source_file: $ => repeat(seq($._next_definition, $._definition)),

    comment: _ => token(seq('//', /[^\n]*/)),

    _definition: $ => choice($.import, $.type_definition, $.let),

    import: $ => seq('import', field('name', $.module)),

    // Types

    type_definition: $ => seq(
      'type',
      field('name', $.type_name),
      optional($.type_parameters),
      must($, '='),
      field('body', must($, choice($.record_type, $.union_type))),
    ),
    type_parameters: $ => seq('<', $.type_variable, repeat(seq(',', $.type_variable)), must($, '>')),
    record_type: $ => seq('{', repeat(seq($.field_declaration, optional(','))), must($, '}')),
    field_declaration: $ => seq(field('name', alias($.identifier, $.field_name)), must($, ':'), field('type', $.type)),
    union_type: $ => seq(optional('|'), $.case, repeat(seq('|', $.case))),
    case: $ => seq(field('name', $.constructor), optional(seq('of', field('type', $.type)))),

    type: $ => choice($._missing, $.function_type, $.tuple_type, $._type_atom),
    function_type: $ => prec.right(seq(choice($.tuple_type, $._type_atom), choice('->', '=>'), $.type)),
    tuple_type: $ => seq($._type_atom, repeat1(seq('*', $._type_atom))),
    _type_atom: $ => choice($.type_variable, $.named_type, $.parenthesized_type),
    named_type: $ => seq(
      optional(seq(field('module', $.module), token.immediate('.'))),
      field('name', $.type_name),
      optional($.type_arguments),
    ),
    type_arguments: $ => seq('<', $.type, repeat(seq(',', $.type)), must($, '>')),
    parenthesized_type: $ => seq('(', $.type, must($, ')')),

    _missing: $ => $._cut_off,

    // Statements

    let: $ => prec.right(seq(
      'let',
      choice(
        $._binding,
        seq(choice('mut', 'mutable'), $.value_binding),
        seq('rec', $.function_binding, repeat(seq($._more, 'and', $.function_binding))),
      ),
    )),
    _binding: $ => choice($.value_binding, $.function_binding),
    value_binding: $ => seq(field('pattern', $.pattern), $._is),
    function_binding: $ => seq(field('name', $.identifier), field('parameters', $.parameters), $._is),
    parameters: $ => repeat1($._pattern_atom),
    _is: $ => seq(optional(seq(':', field('type', $.type))), must($, '='), field('body', $._body)),

    /// Statements on lines of their own, or one that goes on behind what it belongs to.
    _body: $ => choice(seq($._open, $.block, $._close), $._simple),
    block: $ => seq($._statement, repeat(seq($._next, $._statement))),
    _statement: $ => choice($.let, $._simple),
    _simple: $ => prec(PREC.body, choice($.expression, $.while, $.for, $.assignment)),
    while: $ => seq('while', field('condition', $.expression), must($, 'do'), field('body', $._body)),
    for: $ => seq('for', field('pattern', $.pattern), must($, 'in'), field('list', $.expression), must($, 'do'), field('body', $._body)),
    assignment: $ => seq(field('name', $.identifier), '<-', field('value', $._body)),

    // Expressions

    expression: $ => choice($._missing, $._operand, $.call, $.negation, $.binary, $.lambda, $.function, $.if, $.match),

    /// What can be given to a function without brackets.
    _operand: $ => choice($._atom, $.field_access),
    _atom: $ => choice(
      $.identifier, $.constructor, $.qualified, $._literal, $.text,
      $.unit, $.parenthesized, $.tuple, $.typed, $.operator_function, $.list, $.range, $.record,
    ),
    _literal: $ => choice($.number, $.character, $.string, $.boolean),

    field_access: $ => prec(PREC.field, seq(field('value', $._operand), token.immediate('.'), field('field', alias($.identifier, $.field_name)))),
    qualified: $ => seq(field('module', $.module), token.immediate('.'), field('name', choice(alias($.identifier, $.member), $.constructor))),

    call: $ => prec(PREC.call, seq(field('function', $._operand), repeat1(field('argument', choice($._operand, alias($.negative, $.negation)))))),
    /// `f -x`, and not `f - x`.
    negative: $ => prec(PREC.call, seq(alias($._prefix_minus, '-'), $._operand)),
    negation: $ => prec(PREC.negate, seq($._minus, $.expression)),
    _minus: $ => choice('-', alias($._prefix_minus, '-')),

    binary: $ => {
      const left = (level, ...operators) => prec.left(level, seq(field('left', $.expression), field('operator', operators.length > 1 ? choice(...operators) : operators[0]), field('right', $.expression)));
      const right = (level, operator) => prec.right(level, seq(field('left', $.expression), field('operator', operator), field('right', $.expression)));
      return choice(
        left(PREC.or, '||'),
        left(PREC.and, '&&'),
        left(PREC.compare, '|>', '=', '<>', '<', '<=', '>', '>='),
        right(PREC.append, '@'),
        right(PREC.cons, '::'),
        left(PREC.add, '+', '-'),
        left(PREC.multiply, '*', '/', '%'),
      );
    },

    lambda: $ => prec.right(PREC.body, seq(choice('fun', 'fn'), field('parameters', $.parameters), must($, '->'), field('body', $._body))),
    /// `function | A -> x | B -> y`, also with `fun`.
    function: $ => prec.right(PREC.body, choice(
      seq('function', $._arms, optional(alias($._bar, '|')), $._arm_list, $._arms_end),
      seq('function', $._arms, field('parameters', alias($._several, $.parameters)), must($, '->'), field('body', $._body), $._arms_end),
      seq(choice('fun', 'fn'), $._arms_if_bar, alias($._bar, '|'), $._arm_list, $._arms_end),
    )),
    _several: $ => seq($._pattern_atom, repeat1($._pattern_atom)),

    if: $ => prec.right(PREC.body, seq('if', $._if_rest)),
    _if_rest: $ => prec.right(PREC.body, seq(
      field('condition', $.expression),
      must($, 'then'),
      field('then', $._body),
      optional(seq($._more, choice(seq('else', field('else', $._body)), seq('elif', $._if_rest)))),
    )),

    match: $ => prec.right(PREC.body, seq(
      'match', field('value', $.expression), must($, 'with'),
      $._arms, optional(alias($._bar, '|')), $._arm_list, $._arms_end,
    )),
    _arm_list: $ => seq($.arm, repeat(seq(alias($._bar, '|'), $.arm))),
    arm: $ => seq(field('pattern', $.pattern), optional(seq('when', field('guard', $.expression))), must($, '->'), field('body', $._body)),

    unit: $ => seq('(', free($), must($, ')')),
    parenthesized: $ => seq('(', free($, $.expression), must($, ')')),
    tuple: $ => seq('(', free($, $.expression, repeat1(seq(',', $.expression))), must($, ')')),
    typed: $ => seq('(', free($, field('value', $.expression), ':', field('type', $.type)), must($, ')')),
    operator_function: $ => seq('(', free($, choice('|>', '||', '&&', '=', '<>', '<', '<=', '>', '>=', '@', '::', '+', $._minus, '*', '/', '%')), must($, ')')),
    list: $ => seq('[', items($, $.expression), must($, ']')),
    range: $ => seq('[', $._item, field('from', $.expression), '..', field('to', $.expression), $._item_end, must($, ']')),
    record: $ => seq('{', optional(seq(free($, field('base', $._operand)), 'with')), items($, $.field), must($, '}')),
    field: $ => seq(field('name', alias($.identifier, $.field_name)), must($, '='), field('value', $._body)),

    // Patterns

    pattern: $ => choice($._missing, $.or_pattern, $.cons_pattern, $.constructor_pattern, $._pattern_atom),
    or_pattern: $ => prec.left(1, seq($.pattern, '|', $.pattern)),
    cons_pattern: $ => prec.right(2, seq($.pattern, '::', $.pattern)),
    constructor_pattern: $ => prec(3, seq(field('name', $._constructor_name), field('value', $._pattern_atom))),
    _constructor_name: $ => choice($.constructor, alias($.qualified_constructor, $.qualified)),
    qualified_constructor: $ => seq(field('module', $.module), token.immediate('.'), field('name', $.constructor)),
    _pattern_atom: $ => choice(
      $.identifier, $.wildcard, $._constructor_name, $._literal, alias($.negative_number, $.negation),
      alias($.unit_pattern, $.unit), $.parenthesized_pattern, $.tuple_pattern, $.typed_pattern, $.list_pattern, $.record_pattern,
    ),
    negative_number: $ => seq($._minus, $.number),
    wildcard: _ => '_',
    unit_pattern: _ => seq('(', ')'),
    parenthesized_pattern: $ => seq('(', $.pattern, must($, ')')),
    tuple_pattern: $ => seq('(', $.pattern, repeat1(seq(',', $.pattern)), must($, ')')),
    typed_pattern: $ => seq('(', field('pattern', $.pattern), ':', field('type', $.type), must($, ')')),
    list_pattern: $ => seq('[', items($, $.pattern), must($, ']')),
    record_pattern: $ => seq('{', items($, $.field_pattern), must($, '}')),
    field_pattern: $ => seq(field('name', alias($.identifier, $.field_name)), optional(seq('=', field('pattern', $.pattern)))),

    // Text

    string: $ => choice(
      seq('"', repeat(choice(alias($._plain, $.string_content), $.escape_sequence)), must($, token.immediate('"'))),
      seq('"""', optional(alias($._long_plain, $.string_content)), must($, token.immediate('"""'))),
    ),
    /// Text with holes.
    text: $ => choice(
      seq('$"', repeat(choice(alias($._piece, $.string_content), $.escape_sequence, $._brace, $.hole)), must($, token.immediate('"'))),
      seq('$"""', repeat(choice(alias($._long_piece, $.string_content), $._brace, $.hole)), must($, token.immediate('"""'))),
    ),
    _brace: $ => alias(token.immediate(choice('{{', '}}')), $.escape_sequence),
    hole: $ => seq(token.immediate('{'), free($, $.expression), must($, '}')),
    escape_sequence: _ => token.immediate(/\\(u[0-9a-fA-F]{4}|U[0-9a-fA-F]{8}|[ntr0\\"'])/),

    // Words

    number: _ => token(choice(
      /0x[0-9a-fA-F_]+/,
      /0o[0-7_]+/,
      /0b[01_]+/,
      /[0-9][0-9_]*(\.[0-9][0-9_]*)?([eE][+-]?[0-9][0-9_]*)?/,
    )),
    character: _ => token(/'([ -&(-\[\]-~]|\\([ntr0\\"']|u[0-9a-fA-F]{4}|U[0-9a-fA-F]{8}))'/),
    boolean: _ => choice('true', 'false'),
    identifier: _ => /[a-z_][a-zA-Z0-9_]*/,
    _upper: _ => /[A-Z][a-zA-Z0-9_]*/,
    constructor: $ => $._upper,
    /// What's before a `.` is always one.
    module: $ => prec(1, $._upper),
    type_name: $ => $._upper,
    type_variable: _ => /'[a-z_][a-zA-Z0-9_]*/,
  },
});
