# Sandbox environment

You are running inside a Docker container, not directly on the user's machine.

- Writable: the project directory, `/tmp`, `/cache` and `$CARGO_HOME` (package caches) and `$HOME` (temporary). Everything else is read-only. "Read-only file system" or "Permission denied" outside those directories is intentional: do not look for a workaround, tell the user what you need.
- `.git/config` and `.git/hooks` are read-only.
- `.env` and `.envrc` files appear empty because the user's secrets are hidden. Do not ask for them or fill them in.
- There is internet access for packages and documentation. The home network may be blocked. There is no `sudo`, display, GPU or sound.
- Files you leave in `/tmp` and `$HOME` disappear when the session ends.
- Installed: Rust (cargo, clippy, rustfmt), JDK 17, Gradle, Kotlin, Python 3 with `uv`, Godot (use `--headless`), Node, ImageMagick 7, git, rg, fd, jq, 7z, zip.
- Install Python packages in a venv, never system-wide.
- Before you build, run or test anything, read the project's own skill.
