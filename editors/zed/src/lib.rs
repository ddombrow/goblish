//! Starts `goblish lsp`: the one in Zed's settings at `lsp.goblish.binary.path`, or else the one in `PATH`.

use zed_extension_api::{self as zed, settings::LspSettings, Command, LanguageServerId, Result, Worktree};

struct Goblish;

impl zed::Extension for Goblish {
    fn new() -> Self {
        Goblish
    }

    fn language_server_command(&mut self, id: &LanguageServerId, worktree: &Worktree) -> Result<Command> {
        let binary = LspSettings::for_worktree(id.as_ref(), worktree).ok().and_then(|s| s.binary);
        let (path, arguments, own) = binary.map(|b| (b.path, b.arguments, b.env)).unwrap_or_default();
        // What's in the settings goes last, so it counts.
        let mut env = worktree.shell_env();
        let own = own.unwrap_or_default();
        env.retain(|(name, _)| !own.contains_key(name));
        env.extend(own);
        Ok(Command {
            command: path
                .filter(|p| !p.is_empty())
                .or_else(|| worktree.which("goblish"))
                .ok_or("there's no `goblish` in PATH; put it there, or set `lsp.goblish.binary.path` in the settings")?,
            args: arguments.unwrap_or_else(|| vec!["lsp".into()]),
            env,
        })
    }
}

zed::register_extension!(Goblish);
