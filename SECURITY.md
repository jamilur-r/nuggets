# Security policy

## Scope

Nuggets is a local macOS app. It reads local Claude transcript metadata and can optionally run a small, explicit command set through your existing SSH configuration. It does not host a network service, collect analytics, or manage credentials.

## Safe setup

- Use an SSH host alias from `~/.ssh/config`; do not put credentials in source, arguments, or issue reports.
- Use a dedicated SSH key with only the access the bridge needs.
- Treat remote CLI paths as local configuration. They may reveal internal tooling details.
- Review a prompt before starting a background session: it is executed by the configured remote Claude CLI in the directory you enter.
- Do not publish transcript `.jsonl` files, SSH config, keys, provisioning profiles, or signed builds.

## Reporting a vulnerability

Please do not open a public issue for a suspected vulnerability. Contact the repository owner privately through GitHub and include a minimal reproduction without secrets or personal data. We will acknowledge reports and work on a fix before public disclosure.
