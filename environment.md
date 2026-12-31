# Sandbox environment

You are running inside a Docker container, not directly on the user's machine.

- Writable: the project directory, `/tmp`, `/cache` and `$CARGO_HOME` (package caches) and `$HOME` (temporary). Everything else is read-only. "Read-only file system" or "Permission denied" outside those directories is intentional: do not look for a workaround, tell the user what you need.
- `.git/config` and `.git/hooks` are read-only.
- `.env` and `.envrc` files appear empty because the user's secrets are hidden. Do not ask for them or fill them in.
- There is internet access for packages and documentation. The home network may be blocked. There is no `sudo`, display, GPU or sound.
- Files you leave in `/tmp` and `$HOME` disappear when the session ends.
- Installed: Rust (cargo, clippy, rustfmt), JDK 17, Gradle, Kotlin, Python 3 with `uv`, Godot (use `--headless`), Node, ImageMagick 7, .NET 10 SDK (`dotnet`, NuGet packages in `/cache/nuget`), git, rg, fd, jq, 7z, zip.
- RimWorld mods build to `Assemblies/*.dll` with `dotnet build -c Release` and pull RimWorld and Harmony from NuGet (`Krafs.Rimworld.Ref`, `Lib.Harmony`). RimWorld 1.7 mods target `net10.0`; mods for 1.6 and older target `net472`/`net48` and also need `Microsoft.NETFramework.ReferenceAssemblies`. There is no Mono or `xbuild`, so old-style (non-SDK) projects must be converted to SDK-style first. Read the project's skill before building.
- To read a game's or library's C# code, decompile one type at a time: `ilspycmd -t RimWorld.CompArt path/to/Assembly-CSharp.dll`. Never commit decompiled code.
- Install Python packages in a venv, never system-wide.
- Before you build, run or test anything, read the project's own skill.
