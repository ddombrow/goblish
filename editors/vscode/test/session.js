// Run by VS Code with the extension in it: `test/run.sh`. What comes back from the server has to get to the editor.
const vscode = require('vscode'), assert = require('assert'), path = require('path');

async function until(what, f) {
  for (let i = 0; i < 200; i++) {
    const x = await f();
    if (x) return x;
    await new Promise(r => setTimeout(r, 50));
  }
  assert.fail(`no ${what} after 10 seconds`);
}

// Without a `goblish`, there's one message and not also the client's own, and colours still work.
async function without() {
  const said = [];
  const real = vscode.window.showErrorMessage;
  vscode.window.showErrorMessage = (...all) => { said.push(all[0]); return Promise.resolve(undefined); };
  assert.notStrictEqual(vscode.window.showErrorMessage, real, 'this can no longer be watched');
  // This restarts it.
  await vscode.workspace.getConfiguration('goblish').update('path', '/no/goblish', vscode.ConfigurationTarget.Global);
  await until('message', () => said.length);
  await new Promise(r => setTimeout(r, 500));
  assert.deepStrictEqual(said.map(s => /didn't start/.test(s)), [true], said.join('\n'));
}

exports.run = async () => {
  const uri = vscode.Uri.file(path.join(process.env.GOBLISH_TEST, 'main.goblish'));
  const doc = await vscode.workspace.openTextDocument(uri);
  const editor = await vscode.window.showTextDocument(doc);
  assert.strictEqual(doc.languageId, 'goblish');
  const [problem] = await until('problem', () => { const all = vscode.languages.getDiagnostics(uri); return all.length && all; });
  assert.strictEqual(doc.getText(problem.range), 'nix');
  await editor.edit(e => e.replace(problem.range, '1'));
  await until('end of the problem', () => vscode.languages.getDiagnostics(uri).length === 0);
  const at = new vscode.Position(1, doc.lineAt(1).text.indexOf('twice') + 1);
  const ask = (name, ...more) => vscode.commands.executeCommand(`vscode.execute${name}`, uri, at, ...more);
  const [hover] = await ask('HoverProvider');
  assert.match(hover.contents.map(c => c.value).join(), /Tools\.twice : Int -> Int[^]*Twice as much/);
  const [place] = await ask('DefinitionProvider');
  assert.match((place.uri ?? place.targetUri).path, /tools\.goblish$/);
  const list = await ask('CompletionItemProvider', '.');
  assert.ok(list.items.some(i => i.label === 'twice'));
  assert.strictEqual((await ask('DocumentRenameProvider', 'double')).size, 2);
  assert.ok((await vscode.commands.executeCommand('vscode.executeDocumentSymbolProvider', uri)).some(s => s.name === 'a'));
  await editor.edit(e => e.insert(new vscode.Position(1, 5), '  '));
  await vscode.commands.executeCommand('editor.action.formatDocument');
  assert.match(doc.lineAt(1).text, /^let a = /);
  await vscode.commands.executeCommand('goblish.restart');
  assert.ok((await until('answer after a restart', async () => { const all = await ask('HoverProvider'); return all.length && all; })).length);
  await editor.edit(e => e.replace(new vscode.Range(0, 0, doc.lineCount, 0), 'let f x ='));
  await vscode.commands.executeCommand('cursorBottom');
  await vscode.commands.executeCommand('type', { text: '\n' });
  assert.strictEqual(doc.lineAt(1).text, '    ');
  await without();
  console.log('goblish: all fine');
};
