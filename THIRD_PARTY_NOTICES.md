# Third-Party Notices

This repository is a deployment template and does **not** bundle the third-party
applications and plugins listed below. They are downloaded or copied at the
user's own machine during installation, subject to their respective licenses.

| Component | Source | License / Terms | Bundled in this repo? |
|---|---|---|---|
| DeepSeek Harness Desktop | Official DeepSeek Harness distribution | DeepSeek's own terms | No (copied from user's local installation by `install.ps1`) |
| `dsh-plugin-claude` 0.1.2 | https://github.com/Tavlo-dsh/tavlo-plugins-claude ; release asset `v0.1.2/dsh-plugin-claude-0.1.2.tgz` | MIT (per package manifest) | No (downloaded and SHA-256 verified at install time) |
| `dsh-theme-claude` 1.4.0 | https://github.com/HelloGUOSHIJUN/dsh-claude-theme ; npm package `dsh-theme-claude` | MIT (per package manifest) | No (downloaded and SHA-256 verified at install time) |
| `dshmarket` (dsh-market) 1.89.1 | https://github.com/dsh-market/dsh-market ; npm package `dshmarket` | MIT (per package manifest) | No (downloaded and SHA-256 verified at install time) |
| `dsh-villager-widget` 0.5.1 | https://github.com/Fictional-Historians/dsh-villager-widget ; npm package `dsh-villager-widget` | MIT (per package manifest) | No (downloaded and SHA-256 verified at install time) |
| Claude Code CLI | Anthropic | Anthropic's terms | No (installed separately by the user) |
| Node.js | https://nodejs.org/ | Node.js license | No |
| 7-Zip / 7za | https://www.7-zip.org/ | GNU LGPL / 7-Zip license | No (system copy used; user installs 7-Zip) |
| MCP servers: fetch, searxng, context7 | User's own Claude Code configuration | Their respective licenses | No |
| Claude Agent Skills listed in README | Claude Code distributions / anthropic-agent-skills | Their respective licenses | No |
| `claude.ico` | Supplied from the author's local setup; source not verified | Not covered by this repository's MIT license; Claude name/logo is Anthropic trademark | Yes (see `assets/ICON_LICENSE.md`; replace if needed) |

## This repository

Scripts, launcher templates, profile templates and `claude-brand-overlay` source in
this repository are released under the MIT License (see `LICENSE`), except for
third-party assets/trademarks noted above.
