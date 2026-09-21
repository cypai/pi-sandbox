---
name: godot-rust-workflow
description: Workflow rules for Godot + Rust projects in this workspace. Never run cargo build/cargo check myself (the user builds for me); consult /godot-docs and /godot-rust-docs for documentation references when needed.
---

# Godot Rust Workflow

## Build

- **Never run `cargo build`, `cargo check`, `cargo test`, `cargo run`, or any other cargo command that compiles code.** The user will build the project themselves.
- After making Rust code changes, stop and tell the user that the build is ready for them to run.
- If you suspect a code change may not compile, say so explicitly and ask the user to build, rather than building to verify.
- Non-compiling cargo commands (e.g. `cargo fmt`, `cargo fmt --check`) are allowed unless they would trigger compilation.

## Documentation

When you need API references, method signatures, or behavioral details for Godot or the Godot-Rust bindings, consult the local documentation first:

- **Godot docs:** `/godot-docs`
- **Godot-Rust docs:** `/godot-rust-docs`

Search these directories (e.g. with `rg`) for class names, method names, and concepts before guessing from memory. Prefer what the local docs say over prior knowledge.
