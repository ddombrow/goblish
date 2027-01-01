// What goes by columns in Goblish, and the text between quotes. The rules for columns are those of `lang/src/parser.blood`.
//
// It keeps a stack of what's open. A line that starts at or left of the column of a block ends its last statement or the block itself,
// unless it starts with something that can only go on, such as `|>` or `else`. What ends has a token without any text.

#include "tree_sitter/alloc.h"
#include "tree_sitter/parser.h"

enum Token {
    NEXT_DEFINITION, NEXT, OPEN, CLOSE, ARMS, ARMS_IF_BAR, ARMS_END, FREE, FREE_END, ITEM, ITEM_END, BAR, PREFIX_MINUS, MORE,
    PLAIN, LONG_PLAIN, PIECE, LONG_PIECE, CUT_OFF,
    PAREN_R, SQUARE_R, BRACE_R, COMMA, COLON, RANGE,
    PIPE, OR, AND_AND, EQ, NE, LT, LE, GT, GE, AT, CONS, PLUS, MINUS, STAR, SLASH, PERCENT,
    THEN, ELSE, ELIF, WITH, DO, IN, WHEN, AND,
    RECOVERING,
    // What isn't a token of the grammar's `externals`.
    ONE_BAR, ARROW_LEFT, OTHER_SYMBOL, OTHER, END,
};

// A block, cases after `with`, something between `( )` or in a hole, where columns don't matter, or something between `[ ]` or `{ }`.
enum Kind { A_BLOCK, SOME_ARMS, A_FREE, AN_ITEM, AN_INLINE_ITEM };

// For arms, `col` is that of the first `|` that starts a line, or -1 if there's none yet.
typedef struct { uint8_t kind; int16_t col; } Level;

#define MOST_LEVELS 300
typedef struct { uint16_t count; Level levels[MOST_LEVELS]; } Scanner;

void *tree_sitter_goblish_external_scanner_create(void) { return ts_calloc(1, sizeof(Scanner)); }
void tree_sitter_goblish_external_scanner_destroy(void *payload) { ts_free(payload); }

unsigned tree_sitter_goblish_external_scanner_serialize(void *payload, char *buffer) {
    Scanner *s = payload;
    unsigned n = 0;
    for (unsigned i = 0; i < s->count; i++) {
        buffer[n++] = (char)s->levels[i].kind;
        buffer[n++] = (char)(s->levels[i].col & 0xFF);
        buffer[n++] = (char)((s->levels[i].col >> 8) & 0xFF);
    }
    return n;
}

void tree_sitter_goblish_external_scanner_deserialize(void *payload, const char *buffer, unsigned length) {
    Scanner *s = payload;
    s->count = 0;
    for (unsigned i = 0; i + 2 < length && s->count < MOST_LEVELS; i += 3) {
        s->levels[s->count++] = (Level){(uint8_t)buffer[i], (int16_t)((uint8_t)buffer[i + 1] | ((uint8_t)buffer[i + 2] << 8))};
    }
}

static bool push(Scanner *s, enum Kind kind, int col) {
    if (s->count == MOST_LEVELS) return false;
    s->levels[s->count++] = (Level){(uint8_t)kind, (int16_t)(col > 32767 ? 32767 : col)};
    return true;
}

// What the column of a line is compared with. Definitions are in column 0, and nothing is left of what's free.
static int edge_of(const Scanner *s) {
    for (unsigned i = s->count; i > 0; i--) {
        if (s->levels[i - 1].kind == A_FREE) return -1;
        if (s->levels[i - 1].kind != SOME_ARMS) return s->levels[i - 1].col;
    }
    return 0;
}

static bool is_in_inline_item(const Scanner *s) {
    for (unsigned i = s->count; i > 0; i--) if (s->levels[i - 1].kind != SOME_ARMS) return s->levels[i - 1].kind == AN_INLINE_ITEM;
    return false;
}

// The column of the cases around level `n`, or -1. A `|` up to there at the start of a line is one of those.
static int cases_around(const Scanner *s, unsigned n) {
    for (; n > 0; n--) {
        Level l = s->levels[n - 1];
        if (l.kind == SOME_ARMS && l.col >= 0) return l.col;
        if (l.kind != SOME_ARMS && l.kind != A_BLOCK) return -1;
    }
    return -1;
}

static bool is_word(int32_t c) { return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '_'; }
static bool is_blank(int32_t c) { return c == ' ' || c == '\t' || c == '\r' || c == '\n'; }

static bool same(const char *a, const char *b) {
    while (*a && *a == *b) a++, b++;
    return *a == *b;
}

// Past blanks and comments. Gives what's there.
static int32_t skip_to(TSLexer *lexer) {
    while (!lexer->eof(lexer)) {
        if (lexer->lookahead == '/') {
            lexer->advance(lexer, false);
            if (lexer->lookahead != '/') return '/';
            while (!lexer->eof(lexer) && lexer->lookahead != '\n') lexer->advance(lexer, false);
        } else if (is_blank(lexer->lookahead)) lexer->advance(lexer, false);
        else break;
    }
    return lexer->lookahead;
}

// What the next thing is, and for `-` whether there's a blank after it.
static enum Token look(TSLexer *lexer, char word[12], bool *is_loose) {
    int32_t c = lexer->lookahead;
    word[0] = 0;
    if (lexer->eof(lexer)) return END;
    if (is_word(c)) {
        unsigned n = 0;
        for (; is_word(lexer->lookahead); lexer->advance(lexer, false)) if (n < 11) word[n++] = (char)lexer->lookahead;
        word[n] = 0;
        static const struct { const char *text; enum Token token; } KEYS[] = {{"then", THEN}, {"else", ELSE}, {"elif", ELIF}, {"with", WITH}, {"do", DO}, {"in", IN}, {"when", WHEN}, {"and", AND}, {"of", OTHER_SYMBOL}};
        for (unsigned i = 0; i < sizeof KEYS / sizeof *KEYS; i++) if (same(word, KEYS[i].text)) return KEYS[i].token;
        return OTHER;
    }
    lexer->advance(lexer, false);
    int32_t d = lexer->lookahead;
    switch (c) {
        case ')': return PAREN_R;
        case ']': return SQUARE_R;
        case '}': return BRACE_R;
        case ',': return COMMA;
        case ':': return d == ':' ? CONS : COLON;
        case '.': return d == '.' ? RANGE : OTHER_SYMBOL;
        case '|': return d == '>' ? PIPE : d == '|' ? OR : ONE_BAR;
        case '&': return d == '&' ? AND_AND : OTHER;
        case '=': return d == '>' ? OTHER_SYMBOL : EQ;
        case '<': return d == '>' ? NE : d == '=' ? LE : d == '-' ? ARROW_LEFT : LT;
        case '>': return d == '=' ? GE : GT;
        case '@': return AT;
        case '+': return PLUS;
        case '-':
            *is_loose = is_blank(d) || lexer->eof(lexer);
            return d == '>' ? OTHER_SYMBOL : MINUS;
        case '*': return STAR;
        case '/': return SLASH;
        case '%': return PERCENT;
        default: return OTHER;
    }
}

static bool is_hex(int32_t c) { return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F'); }

// Whether an escape is whole, after its backslash. Those that aren't yet count as text.
static bool is_escape(TSLexer *lexer) {
    int32_t c = lexer->lookahead;
    if (c == 'u' || c == 'U') {
        for (int left = c == 'u' ? 4 : 8; left > 0; left--) {
            lexer->advance(lexer, false);
            if (!is_hex(lexer->lookahead)) return false;
        }
        return true;
    }
    return c == 'n' || c == 't' || c == 'r' || c == '0' || c == '\\' || c == '"' || c == '\'';
}

// The text up to a closing quote, an escape or a hole.
static bool scan_text(TSLexer *lexer, enum Token kind) {
    bool is_long = kind == LONG_PLAIN || kind == LONG_PIECE;
    bool has_holes = kind == PIECE || kind == LONG_PIECE;
    bool is_some = false;
    lexer->result_symbol = kind;
    while (!lexer->eof(lexer)) {
        int32_t c = lexer->lookahead;
        if (has_holes && (c == '{' || c == '}')) break;
        if (!is_long && (c == '"' || c == '\n')) break;
        if (c == '\\' && !is_long) {
            lexer->mark_end(lexer);
            lexer->advance(lexer, false);
            if (is_escape(lexer)) return is_some;
        } else if (c == '"') {
            // One or two of them are text.
            lexer->mark_end(lexer);
            unsigned n = 0;
            while (n < 3 && lexer->lookahead == '"') { lexer->advance(lexer, false); n++; }
            if (n == 3) return is_some;
        } else lexer->advance(lexer, false);
        is_some = true;
        lexer->mark_end(lexer);
    }
    // While it's being written, a text has no closing quote yet. It doesn't go on behind its line.
    if (!is_some && (lexer->eof(lexer) || (!is_long && lexer->lookahead == '\n'))) {
        lexer->mark_end(lexer);
        lexer->result_symbol = CUT_OFF;
        return true;
    }
    return is_some;
}

static bool is_closing(enum Token token) { return token == PAREN_R || token == SQUARE_R || token == BRACE_R; }

// Whether this closes the bracket that was opened last. A `}` can also be the end of a hole.
static bool closes_last(const Scanner *s, enum Token token) {
    for (unsigned i = s->count; i > 0; i--) {
        uint8_t kind = s->levels[i - 1].kind;
        if (kind == A_FREE) return token != SQUARE_R;
        if (kind >= AN_ITEM) return token != PAREN_R;
    }
    return false;
}

// What's still missing when a definition is over.
static bool fill_in(Scanner *s, TSLexer *lexer, const bool *valid) {
    if (valid[ARMS]) {
        lexer->result_symbol = ARMS;
        return push(s, SOME_ARMS, -1);
    }
    lexer->result_symbol = CUT_OFF;
    return valid[CUT_OFF];
}

// Ends what's open last, if that can end here.
static bool end_last(Scanner *s, TSLexer *lexer, const bool *valid) {
    if (s->count == 0) return false;
    enum Token end;
    switch (s->levels[s->count - 1].kind) {
        case A_BLOCK: end = CLOSE; break;
        case SOME_ARMS: end = ARMS_END; break;
        case A_FREE: end = FREE_END; break;
        default: end = ITEM_END; break;
    }
    if (!valid[end]) return false;
    s->count--;
    lexer->result_symbol = end;
    return true;
}

static bool starts_definition(const char *word) { return same(word, "let") || same(word, "type") || same(word, "import"); }

// After a mistake, what was open doesn't matter any more once there's a definition in the first column.
static bool recover(Scanner *s, TSLexer *lexer) {
    while (lexer->lookahead == ' ' || lexer->lookahead == '\t' || lexer->lookahead == '\r') lexer->advance(lexer, true);
    if (lexer->lookahead != '\n') return false;
    lexer->advance(lexer, false);
    lexer->mark_end(lexer);
    while (!lexer->eof(lexer)) {
        if (is_blank(lexer->lookahead)) { lexer->advance(lexer, false); continue; }
        if (lexer->lookahead == '/') {
            lexer->advance(lexer, false);
            if (lexer->lookahead != '/') return false;
            while (!lexer->eof(lexer) && lexer->lookahead != '\n') lexer->advance(lexer, false);
            continue;
        }
        if (lexer->get_column(lexer) != 0) return false;
        char word[12];
        bool is_loose;
        look(lexer, word, &is_loose);
        if (!starts_definition(word)) return false;
        s->count = 0;
        lexer->result_symbol = NEXT_DEFINITION;
        return true;
    }
    return false;
}

bool tree_sitter_goblish_external_scanner_scan(void *payload, TSLexer *lexer, const bool *valid) {
    Scanner *s = payload;
    if (valid[RECOVERING]) return recover(s, lexer);
    for (int kind = PLAIN; kind <= LONG_PIECE; kind++) if (valid[kind]) return scan_text(lexer, kind);

    lexer->mark_end(lexer);
    if (valid[FREE] && !valid[ITEM]) {
        lexer->result_symbol = FREE;
        return push(s, A_FREE, -1);
    }

    // To the next thing, past blank lines and comments.
    bool is_first = lexer->get_column(lexer) == 0, is_spaced = is_first, is_after_comment = false, is_slash = false;
    while (!lexer->eof(lexer)) {
        int32_t c = lexer->lookahead;
        if (is_blank(c)) {
            if (c == '\n') is_first = true;
            is_spaced = true;
            lexer->advance(lexer, true);
        } else if (c == '/') {
            lexer->advance(lexer, false);
            if (lexer->lookahead != '/') { is_slash = true; break; }
            is_after_comment = true;
            while (!lexer->eof(lexer) && lexer->lookahead != '\n') lexer->advance(lexer, false);
        } else break;
    }
    int col = (int)lexer->get_column(lexer) - (is_slash ? 1 : 0);
    char word[12] = "";
    bool is_loose = true;
    enum Token token = is_slash ? SLASH : look(lexer, word, &is_loose);
    bool is_bar = token == ONE_BAR;
    if (token == END) {
        return end_last(s, lexer, valid) || fill_in(s, lexer, valid);
    }
    // It belongs to the name before it wherever it is.
    if (token == ARROW_LEFT) return false;
    bool is_prefix = token == MINUS && is_spaced && !is_loose;
    bool goes_on = token != OTHER && !is_prefix;
    int edge = edge_of(s);

    // These in the first column are never part of anything, so what's still open was forgotten. If it can't end here, the parser
    // finds its way back from this token, which it couldn't from a `let`.
    if (is_first && col == 0 && starts_definition(word)) {
        if (end_last(s, lexer, valid) || fill_in(s, lexer, valid)) return true;
        s->count = 0;
        lexer->result_symbol = NEXT_DEFINITION;
        return true;
    }

    if (valid[ARMS]) {
        lexer->result_symbol = ARMS;
        return push(s, SOME_ARMS, -1);
    }
    // A `|` after `fun` can also be another case of what's around.
    if (valid[ARMS_IF_BAR] && is_bar && !(is_first && col <= cases_around(s, s->count))) {
        lexer->result_symbol = ARMS_IF_BAR;
        return push(s, SOME_ARMS, -1);
    }
    // Editors close a bracket as soon as it's opened, so what's missing can also be in front of one.
    // That only goes for what it closes: anywhere else it's a mistake, and filling in for that might never end.
    if (is_closing(token) && closes_last(s, token) && valid[CUT_OFF] && !valid[token]) {
        if (end_last(s, lexer, valid)) return true;
        lexer->result_symbol = CUT_OFF;
        return true;
    }
    if (valid[OPEN] && is_first) {
        if (!(col > edge || (is_in_inline_item(s) && col > 0 && !goes_on))) return false;
        lexer->result_symbol = OPEN;
        return push(s, A_BLOCK, col);
    }
    if (valid[ITEM] && token != COMMA && !is_closing(token)) {
        if (valid[FREE]) {
            // `{ r with x = 1 }` has something free first, and `{ x = 1 }` doesn't.
            bool is_field = word[0] && skip_to(lexer) == '=';
            if (!is_field) {
                lexer->result_symbol = FREE;
                return push(s, A_FREE, -1);
            }
        }
        lexer->result_symbol = ITEM;
        return push(s, is_first ? AN_ITEM : AN_INLINE_ITEM, col);
    }
    if (is_first && (col < edge || (col == edge && !goes_on))) {
        if (s->count == 0) {
            lexer->result_symbol = NEXT_DEFINITION;
            return valid[NEXT_DEFINITION];
        }
        if (col == edge && valid[NEXT] && s->levels[s->count - 1].kind == A_BLOCK) {
            lexer->result_symbol = NEXT;
            return true;
        }
        return end_last(s, lexer, valid);
    }
    if (is_bar) {
        if (!valid[BAR]) return end_last(s, lexer, valid);
        Level *arms = &s->levels[s->count - 1];
        if (is_first) {
            int least = arms->col >= 0 ? arms->col : cases_around(s, s->count - 1) + 1;
            if (col < least) return end_last(s, lexer, valid);
            if (arms->col < 0) arms->col = (int16_t)col;
        }
        // The comment goes first, and then this is asked again.
        if (is_after_comment) return false;
        lexer->mark_end(lexer);
        lexer->result_symbol = BAR;
        return true;
    }
    if (is_prefix && valid[PREFIX_MINUS]) {
        if (is_after_comment) return false;
        lexer->mark_end(lexer);
        lexer->result_symbol = PREFIX_MINUS;
        return true;
    }
    // The rest is what belongs to something around this, if it can't come next here. `valid` is only exact for tokens that are all the
    // scanner's own, as tree-sitter merges states that differ in others. So it's used for these only where that can't matter.
    bool is_free = s->count > 0 && s->levels[s->count - 1].kind == A_FREE;
    bool is_item = s->count > 0 && s->levels[s->count - 1].kind >= AN_ITEM;
    switch (token) {
        case ELSE: case ELIF: case AND:
            if (!valid[MORE]) return end_last(s, lexer, valid);
            lexer->result_symbol = MORE;
            return true;
        case COMMA: case COLON:
            return !(is_free && valid[token]) && end_last(s, lexer, valid);
        case RANGE:
            return !(is_item && valid[token]) && end_last(s, lexer, valid);
        case PAREN_R: case SQUARE_R: case BRACE_R: case THEN: case WITH: case DO: case IN: case WHEN:
            return end_last(s, lexer, valid);
        default:
            return token < RECOVERING && !valid[token] && end_last(s, lexer, valid);
    }
}
