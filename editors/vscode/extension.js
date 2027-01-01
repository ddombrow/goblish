// Starts `goblish lsp` and restarts it when its path changes. All else is in the server and in the files next to this.
const vscode = require('vscode');
const { LanguageClient } = require('vscode-languageclient/node');

let client;
// Starting and stopping take a while, and have to go one after the other.
let last = Promise.resolve();

async function stop() {
  const old = client;
  client = undefined;
  // One that never ran or is gone already can't be stopped, and that's fine.
  if (old) await old.dispose().catch(() => {});
}

async function start() {
  const command = vscode.workspace.getConfiguration('goblish').get('path') || 'goblish';
  client = new LanguageClient('goblish', 'Goblish', { command, args: ['lsp'] }, {
    documentSelector: [{ language: 'goblish', scheme: 'file' }, { language: 'goblish', scheme: 'untitled' }],
  });
  try {
    await client.start();
  } catch (error) {
    await stop();
    const choice = vscode.window.showErrorMessage(`Goblish: \`${command} lsp\` didn't start, so there are only colours. ${error.message ?? error}`, 'Set its path');
    choice.then(chosen => chosen && vscode.commands.executeCommand('workbench.action.openSettings', 'goblish.path'));
  }
}

function restart() {
  last = last.then(stop).then(start);
  return last;
}

exports.activate = context => {
  context.subscriptions.push(
    vscode.commands.registerCommand('goblish.restart', restart),
    vscode.workspace.onDidChangeConfiguration(e => e.affectsConfiguration('goblish.path') && restart()),
  );
  return restart();
};

exports.deactivate = () => last.then(stop);
