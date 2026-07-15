#!/usr/bin/env bash
set -euo pipefail

# Default model
MODEL="openrouter/free"

# Parse optional --model argument
while [ $# -gt 0 ]; do
    case "$1" in
        --model)
            MODEL="$2"
            shift 2
            ;;
        *)
            shift
            ;;
    esac
done

# Validate that the selected model is from OpenRouter (or is the default)
case "$MODEL" in
    openrouter/*)
        # Valid OpenRouter model
        :
        ;;
    *)
        echo "Error: Selected model '$MODEL' is not from OpenRouter. Only OpenRouter models are allowed." >&2
        exit 1
        ;;
esac

# Ensure the OpenRouter API key is set
if [ -z "${OPENROUTER_API_KEY:-}" ]; then
    echo "Error: OPENROUTER_API_KEY is not set." >&2
    exit 1
fi

# Export required env vars for the Claude call
export ANTHROPIC_BASE_URL="https://openrouter.ai/api"
export ANTHROPIC_AUTH_TOKEN="$OPENROUTER_API_KEY"
unset ANTHROPIC_API_KEY

# Launch Claude with the selected model
exec claude --model "$MODEL" "$@"
