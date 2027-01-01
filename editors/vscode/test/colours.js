// Whether the TextMate grammar sees texts, comments, keywords and numbers where the tree-sitter one does, over all scripts.
//     ELECTRON_RUN_AS_NODE=1 /usr/share/code/code test/colours.js /usr/share/code/resources/app
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const app = process.argv[2], root = path.join(__dirname, '../../..');
const load = name => require(path.join(app, 'node_modules.asar', name));
const { Registry, INITIAL, parseRawGrammar } = load('vscode-textmate'), onig = load('vscode-oniguruma');
const wasm = [path.join(app, 'node_modules.asar.unpacked/vscode-oniguruma/release/onig.wasm'), path.join(app, 'node_modules.asar/vscode-oniguruma/release/onig.wasm')].find(f => fs.existsSync(f));
const KINDS = { comment: /^comment/, string: /^string|^constant\.character\.escape/, keyword: /^keyword\.(control|other)|^storage/, number: /^constant\.numeric/, character: /^constant\.character\.goblish/ };
const NODES = { __proto__: null, comment: 'comment', string_content: 'string', escape_sequence: 'string', number: 'number', character: 'character' };
const WORDS = new Set('let rec mut mutable and fun fn function if then else elif match with when type import of while do for in'.split(' '));

(async () => {
  await onig.loadWASM({ data: fs.readFileSync(wasm) });
  const file = path.join(__dirname, '../syntaxes/goblish.tmLanguage.json');
  const registry = new Registry({
    onigLib: Promise.resolve({ createOnigScanner: p => new onig.OnigScanner(p), createOnigString: s => new onig.OnigString(s) }),
    loadGrammar: async () => parseRawGrammar(fs.readFileSync(file, 'utf8'), file),
  });
  const grammar = await registry.loadGrammar('source.goblish');
  const scripts = execFileSync('git', ['ls-files', '*.goblish'], { cwd: root, encoding: 'utf8' }).trim().split('\n');
  let wrong = 0, seen = 0;
  for (const name of scripts) {
    const lines = fs.readFileSync(path.join(root, name), 'utf8').split('\n');
    // What each character is, by tree-sitter. Its columns are in bytes.
    const want = lines.map(l => Array(l.length).fill(''));
    const tree = execFileSync('tree-sitter', ['parse', '--cst', path.join(root, name)], { cwd: path.join(root, 'editors/tree-sitter-goblish'), encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).replace(/\x1b\[[0-9;]*m/g, '');
    const put = (kind, r, c, r2, c2) => {
      for (let i = r; i <= r2; i++) {
        const bytes = Buffer.from(lines[i] ?? ''), a = bytes.subarray(0, i === r ? c : 0).toString().length, b = i === r2 ? bytes.subarray(0, c2).toString().length : lines[i].length;
        for (let k = a; k < b; k++) want[i][k] = kind;
      }
    };
    for (const l of tree.split('\n')) {
      const m = /^(\d+):(\d+)\s+-\s+(\d+):(\d+)\s+(?:\w+: )?"?(\w+)"?/.exec(l);
      if (m && (NODES[m[5]] || (WORDS.has(m[5]) && /"\w+"/.test(l)))) put(NODES[m[5]] ?? 'keyword', +m[1], +m[2], +m[3], +m[4]);
    }
    let stack = INITIAL;
    lines.forEach((line, i) => {
      const result = grammar.tokenizeLine(line, stack);
      stack = result.ruleStack;
      for (const t of result.tokens) {
        const inner = t.scopes.slice(1 + t.scopes.findLastIndex(s => s.startsWith('meta.embedded')));
        const got = Object.keys(KINDS).find(k => inner.some(s => KINDS[k].test(s))) ?? '';
        // The quotes have no node of their own.
        if (inner.some(s => s.startsWith('punctuation'))) continue;
        for (let k = t.startIndex; k < Math.min(t.endIndex, line.length); k++) {
          if (line[k] === ' ' || line[k] === '\r') continue;
          seen++;
          if (got !== want[i][k] && wrong++ < 12) console.log(`${name}:${i + 1}:${k + 1}: ${got || 'nothing'}, and not ${want[i][k] || 'nothing'}: ${line.trim()}`);
        }
      }
    });
  }
  console.log(`${scripts.length} scripts, ${seen} characters, ${wrong} different`);
  process.exit(wrong || !seen ? 1 : 0);
})().catch(e => { console.error(e); process.exit(1); });
