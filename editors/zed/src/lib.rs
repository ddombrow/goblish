//! Starts `goblish lsp`: the one in Zed's settings at `lsp.goblish.binary.path`, or else the one in `PATH`.

use zed_extension_api::{self as zed, settings::LspSettings, Command, LanguageServerId, Result, Worktree};

struct Goblish;

impl zed::Extension for Goblish {
    fn new() -> Self {
        Goblish
    }

    fn language_server_command(&mut self, id: &LanguageServerId, worktree: &Worktree) -> Result<Command> {
        let binary = LspSettings::for_worktree(id.as_ref(), worktree).ok().and_then(|s| s.binary);
        let (path, arguments) = binary.map(|b| (b.path, b.arguments)).unwrap_or_default();
        Ok(Command {
            command: path
                .or_else(|| worktree.which("goblish"))
                .ok_or("there's no `goblish` in PATH; put it there, or set `lsp.goblish.binary.path` in the settings")?,
            args: arguments.unwrap_or_else(|| vec!["lsp".into()]),
            env: worktree.shell_env(),
        })
    }
}

zed::register_extension!(Goblish);
