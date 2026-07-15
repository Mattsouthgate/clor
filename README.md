# clor – Interactive OpenRouter Model Selector for Claude Code

## Description

`clor` lets you interactively select from thousands of OpenRouter models (including low-cost options like DeepSeek) and launch them in dedicated tmux sessions with automatic syntax highlighting for different model classes.

## Installation

1. Copy files to `/home/user/claude/clor/` (or any directory you prefer).  
2. Make them executable:  
   ```bash
   chmod +x clor-runner.sh clor-model-select.sh
   ```
3. Source the launcher in your shell start-up (`~/.bashrc` or `~/.zshrc`):  
   ```bash
   source /home/user/claude/clor/claude-launchers.sh
   ```
4. Set your OpenRouter API key:  
   ```bash
   export OPENROUTER_API_KEY="your-key-here"
   ```

## Usage

| Command | Description |
|---------|-------------|
| `clor --pick` | Interactive picker (fzf) – choose any OpenRouter model |
| `clor --model deepseek/deepseek-chat` | Launch a specific model directly |
| `clor` (no args) | Opens picker, equivalent to `clor --pick` |

All sessions are automatically named `clor-<model-id>` and show a blue tmux status bar.

## Features

- **Tmux session persistence** with model-specific naming.  
- **Cost/1M tokens** shown in the tmux session title.  
- Works with any Claude build that supports `--model`.  
- Caches the OpenRouter catalog locally (refreshes every 10 minutes).  

## Dependencies

- `curl`, `jq`, `fzf` – install via:  
  ```bash
  sudo apt install jq fzf curl
  ```
- Requires an **OpenRouter API key**.

## License

MIT