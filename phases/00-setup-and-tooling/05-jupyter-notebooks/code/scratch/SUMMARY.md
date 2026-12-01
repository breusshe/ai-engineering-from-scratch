# Scratch Files Summary

Two helper files for setting up a clean Python and Jupyter workspace in VS Code on Linux.

| File | Type | Purpose |
|------|------|---------|
| `fixPythonProfiles.sh` | Bash script | Makes the system prefer IPv4 over IPv6 when it resolves hostnames |
| `python-clean.code-profile` | VS Code profile export (JSON) | A reusable "Python Clean Template" profile with settings, snippets, and extensions |

---

## `fixPythonProfiles.sh`

```bash
#!/bin/bash

sudo sed -i 's/#precedence ::ffff:0:0\/96  100/precedence ::ffff:0:0\/96  100/' /etc/gai.conf
```

### What it does

- Edits `/etc/gai.conf`, the glibc config file that controls address sorting for `getaddrinfo()` (RFC 6724).
- Uncomments the line `precedence ::ffff:0:0/96  100`. This gives IPv4-mapped addresses the highest precedence, so programs try IPv4 before IPv6.
- Needs `sudo` because `/etc/gai.conf` is owned by root.

### Why it helps

On networks where IPv6 is advertised but does not work, connections stall until the IPv6 attempt times out. The symptoms include slow or hanging VS Code Marketplace downloads (for example when you import a profile and its extensions install), slow `pip install`, and slow kernel or package downloads. With IPv4 first, these connections succeed at once.

### Notes

- The change is system-wide and takes effect for new processes. No reboot is needed. Restart VS Code to pick it up.
- The `sed` pattern must match the commented line exactly, including the **two spaces** before `100`. If your distro formats the line differently, the script does nothing and prints no error. Check with:

  ```bash
  grep precedence /etc/gai.conf
  ```

- To undo it, put the `#` back in front of the line.
- Run it with `./fixPythonProfiles.sh` (the file is already executable).

---

## `python-clean.code-profile`

A VS Code **Profile** export named **Python Clean Template** (icon: `snake`). To import it, open the Command Palette and run **Profiles: Import Profile...**, then select this file. Disable GitHub Copilot Chat first, or the import fails. See [Activating Copilot after import](#activating-copilot-after-import).

### Settings

```json
{
    "python.analysis.autoImportCompletions": true,
    "python.analysis.fixAll": ["source.unusedImports"],
    "editor.defaultFormatter": "charliermarsh.ruff",
    "workbench.startupEditor": "none",
    "chat.disableAIFeatures": true
}
```

| Setting | Effect |
|---------|--------|
| `python.analysis.autoImportCompletions` | Pylance suggests symbols that are not imported yet and adds the import for you |
| `python.analysis.fixAll` | **Fix All** removes unused imports |
| `editor.defaultFormatter` | Ruff formats code |
| `workbench.startupEditor` | VS Code opens with no Welcome page |
| `chat.disableAIFeatures` | Turns off VS Code's built-in AI chat features (see [Activating Copilot after import](#activating-copilot-after-import)) |

### Snippets (`python.json`)

25 Python snippets. Each one inserts a code block with tab stops for its blanks.

| Group | Prefixes |
|-------|----------|
| Conditionals | `if`, `if/else`, `elif`, `else` |
| Loops | `while`, `while/else`, `for`, `for/else` |
| Exceptions | `try/except`, `try/finally`, `try/except/else`, `try/except/finally`, `try/except/else/finally` |
| Functions and classes | `def`, `def(class method)`, `def(static class method)`, `def(abstract class method)`, `class`, `lambda` |
| Async | `async/def`, `async/for`, `async/for/else`, `async/with` |
| Other | `with`, `__main__` |

### Extensions

| Category | Extensions |
|----------|------------|
| Python core | `ms-python.python`, `ms-python.vscode-pylance`, `ms-python.debugpy`, `ms-python.vscode-python-envs` |
| Python helpers | `charliermarsh.ruff`, `kevinrose.vsc-python-indent`, `njpwerner.autodocstring`, `mukundan.python-docs` |
| Jupyter | `ms-toolsai.jupyter`, `ms-toolsai.jupyter-keymap`, `ms-toolsai.jupyter-renderers`, `ms-toolsai.vscode-jupyter-cell-tags`, `ms-toolsai.vscode-jupyter-slideshow` |
| AI assistants | `anthropic.claude-code`, `andrepimenta.claude-code-chat`, `huggingface.huggingface-vscode-chat`, `github.copilot-chat` (**disabled**) |
| Remote and containers | `ms-vscode-remote.remote-containers`, `ms-vscode-remote.remote-ssh`, `ms-vscode-remote.remote-ssh-edit`, `ms-vscode-remote.remote-wsl`, `ms-vscode-remote.vscode-remote-extensionpack`, `ms-vscode.remote-explorer`, `ms-vscode.remote-server`, `ms-azuretools.vscode-docker`, `ms-kubernetes-tools.vscode-kubernetes-tools` |
| Other languages and formats | `golang.go`, `esbenp.prettier-vscode`, `tamasfe.even-better-toml`, `wholroyd.jinja` |
| Productivity | `alefragnani.bookmarks` |

### Activating Copilot after import

> **Important:** You must disable GitHub Copilot Chat **before** you import this profile. Otherwise the import fails.

#### Why the import fails

Current versions of VS Code load GitHub Copilot Chat automatically every time VS Code opens. The profile was exported with its own record of `github.copilot-chat`, and importing the profile tries to install that recorded version. That version is older than the one VS Code already has loaded, so the install of the older Copilot Chat fails, and the profile import fails with it.

The template avoids the conflict by marking `github.copilot-chat` as **disabled** and by setting `"chat.disableAIFeatures": true`. VS Code then skips Copilot Chat during the import. This only works if Copilot Chat is also disabled in the VS Code instance that does the import.

#### Steps

1. **Before import, disable Copilot Chat.** In the Extensions view (`Ctrl+Shift+X`), find **GitHub Copilot Chat** (`github.copilot-chat`) and select **Disable**. Reload the window (**Developer: Reload Window**).
2. **Import the profile.** Open the Command Palette (`Ctrl+Shift+P`), run **Profiles: Import Profile...**, and select `python-clean.code-profile`.
3. **After import, enable the extension by hand.** In the Extensions view, find **GitHub Copilot Chat** and select **Enable**. VS Code uses the version that ships with it, not the older one recorded in the profile. Enabling it also sets `chat.disableAIFeatures` back to `false` automatically, so you do not need to change that setting yourself.
4. **Reload the window** if Copilot Chat does not appear right away.

### Global state

The export also stores UI layout state: which panels and views are visible, and the order of the Activity Bar items. This keeps the workbench layout the same on every machine that imports the profile.

---

## How the two files fit together

1. Run `fixPythonProfiles.sh` once so that network calls do not stall on broken IPv6.
2. Disable GitHub Copilot Chat, then import `python-clean.code-profile` in VS Code (see [Activating Copilot after import](#activating-copilot-after-import)). Its ~30 extensions then download from the Marketplace without timeouts.
3. Open the lesson notebooks with a consistent Python and Jupyter setup.
