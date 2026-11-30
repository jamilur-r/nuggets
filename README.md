# Nuggets

**Nuggets is an open-source macOS attention layer for Claude work.** It turns a long list of local and remote Claude sessions into a calm, compact workspace: active work on the left, decisions that need you on the right, and settled projects in a horizontal rail.

Nuggets is designed for people running several Claude Code sessions at once. It reads local Claude transcripts, recognises native `AskUserQuestion` pauses, and can optionally connect to a Claude CLI host over SSH for live agent status, logs, and new background sessions.

> The remote Claude CLI interface varies by installation. Treat the SSH bridge as experimental and keep it on machines you control.

## What it does

- Separates working, needs-attention, completed, and quiet sessions.
- Gives native Claude decisions priority rather than mistaking every completed turn for a request.
- Keeps settled work accessible without crowding active work.
- Reads local `~/.claude/projects` transcripts; nothing is uploaded.
- Optionally reads remote agent state and logs through your existing SSH configuration.
- Starts opt-in background sessions through the configured remote CLI.

## Requirements

- macOS 13 or later
- Flutter 3 / Dart 3 for development
- Optional: SSH access to a host with a compatible Claude CLI runtime

## Run locally

```bash
flutter pub get
flutter run -d macos
```

Nuggets works as a local transcript dashboard without remote settings. To enable the optional remote bridge, pass both build-time values:

```bash
flutter run -d macos \
  --dart-define=NUGGETS_SSH_HOST=your-ssh-host \
  --dart-define=NUGGETS_CLAUDE_CLI='$HOME/path/to/claude-cli'
```

`NUGGETS_SSH_HOST` should be a host already defined in your `~/.ssh/config`; Nuggets calls `ssh` with batch mode and never stores credentials. `NUGGETS_CLAUDE_CLI` is the remote executable path. Do not commit either value, private keys, transcript files, or build artifacts.

## Privacy and security

Nuggets is local-first. It reads Claude transcript metadata on your Mac and, only when configured, makes SSH calls to a host you choose. It has no analytics, account system, cloud service, or background data upload.

The app deliberately does not inject messages into a running Claude Desktop session. Its remote controls are limited to inspecting agent state/logs and starting new explicitly requested background sessions. Review [SECURITY.md](SECURITY.md) before connecting it to a machine that contains sensitive work.

## Development

```bash
flutter test
flutter build macos --release
```

## License

MIT. See [LICENSE](LICENSE).

## Third-party notices

The interface uses [Hanken Grotesk](https://fonts.google.com/specimen/Hanken+Grotesk), licensed under the SIL Open Font License 1.1, and [Lucide](https://lucide.dev/), licensed under MIT. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
