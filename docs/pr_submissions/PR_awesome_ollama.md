# Pull Request: Add PocketLLM Lite to Mobile Apps section

## Description
This PR adds [PocketLLM Lite](https://github.com/PocketLLM/pocketllm-lite) ([website](https://pocketllm-lite.vercel.app)) to the **Mobile Apps** section of `awesome-ollama`.

PocketLLM Lite is an MIT-licensed, local-first Android client for user-configured Ollama and OpenAI-compatible endpoints that can also run GGUF models directly on-device via `llama.cpp`.

## Proposed Entry
```markdown
* [PocketLLM Lite](https://github.com/PocketLLM/pocketllm-lite) - MIT-licensed local-first Android client for Ollama and OpenAI-compatible endpoints plus on-device GGUF via llama.cpp, document RAG, `SKILL.md` extensions, and Strict Offline network controls. ([Website](https://pocketllm-lite.vercel.app))
```

## Features Highlight
- **Ollama Streaming & On-Device GGUF**: Connects to loopback (`127.0.0.1:11434`) or LAN Ollama hosts, or runs GGUF models natively via `llama.cpp` (`arm64-v8a` / `x86_64`).
- **Reasoning Traces**: Live headline steps and collapsible `<think>` reasoning sheets.
- **SKILL.md & Tools**: Standard Markdown skills with `/` autocomplete and `Auto-run` / `Ask first` / `Disabled` tool policies.
- **Privacy Controls & Zero Analytics**: No ad or telemetry SDKs (CI regression-tested), live network audit log, and Strict Offline Mode.
