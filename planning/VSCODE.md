# Continue in Visual Studio Code

Open the existing **Modern Drone RTS** folder in VS Code. All project files, art, Terrain3D regions and planning notes stay in this folder. `Play.cmd` remains available. This is an editor setup change; the game remains Godot/GDScript.

## Start here

1. If VS Code asks, review and trust this project folder to enable extensions and tasks.
2. Press **Ctrl+Shift+B** to play the world (the main scene). Close its window to stop the task.
3. For the Godot editor, use **Terminal → Run Task** and choose **RTS: Open Godot editor**.
4. To debug, open **Run and Debug**, choose **World · Godot**, then press **F5**. Debugger configurations are supplied; breakpoint attachment has not been independently verified.
5. Use **Terminal → Run Task → RTS: Focused check** for a selected gameplay suite. Look for its `PASS:` line and inspect errors; Godot can return exit code 0 for some script-loading errors. Automated checks use an isolated data profile.

**Godot Tools** provides GDScript editing and debugging. It is installed locally, alongside the already installed **Codex** extension. Workspace settings point to the installed Godot 4.7.2 executable. The GDScript language server is configured as a headless child on port 6008, separate from a visible Godot editor's default port. If Godot is moved or upgraded, update **Godot Tools: Editor Path: Godot4** in workspace settings.

## Continue with Codex

Open the Codex sidebar in VS Code and sign in if prompted. Open `AGENTS.md` and `planning/M1.md` for the project rules and current handoff. Start with:

> Read AGENTS.md and the current handoff at the top of planning/M1.md. Work solo on the next queued task, run focused checks, update the handoff, and stop.

Or give the next specific change you want. The written handoff carries project state into a fresh chat; do not assume this desktop conversation automatically appears in the extension. Sign-in and a first extension chat remain user steps.

## Edit terrain and scenes

Use Godot for scene composition and asset inspection. The theatre terrain in `world/world.tscn` is baked by `tools/bake_world_terrain.gd` from `world/theatre_map.png`; rebaking replaces hand edits, so change the bake inputs rather than sculpting the regions. Use VS Code for `.gd`, `.json` and planning files.

Optional: in Godot's **Editor Settings → Text Editor → External**, enable **Use External Editor**, set **Exec Path** to `C:/Users/Andrew/AppData/Local/Programs/Microsoft VS Code/bin/code.cmd`, and use flags `{project} --goto {file}:{line}:{col}`. Enable **Auto Reload Scripts on External Change** under Text Editor → Behavior if needed. Global Godot editor preferences were not changed by this setup.

References: [Godot external editors](https://docs.godotengine.org/en/stable/tutorials/editor/external_editor.html), [official Godot Tools](https://github.com/godotengine/godot-vscode-plugin), [Codex IDE extension](https://learn.chatgpt.com/docs/codex/ide).
