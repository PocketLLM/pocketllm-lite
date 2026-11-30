# Pull Request: Add PocketLLM Lite to AI / Productivity

## Description
This PR adds [PocketLLM Lite](https://github.com/PocketLLM/pocketllm-lite) ([website](https://pocketllm-lite.vercel.app)) to `awesome-android-foss` (note: check each list's policy regarding proprietary ML Kit OCR / Syncfusion community dependencies and build reproducibility before opening a PR).

## Proposed Entry
```markdown
* [PocketLLM Lite](https://github.com/PocketLLM/pocketllm-lite) - MIT-licensed local-first AI chat workspace for Android with on-device llama.cpp GGUF inference, Ollama client support, local PDF/Markdown RAG, and Strict Offline network controls. ([Download & Checksums](https://pocketllm-lite.vercel.app/download))
```

## Maintainer Pre-Submission Check
- Verify the target awesome list accepts apps that bundle Google ML Kit Latin OCR (`google_mlkit_text_recognition`) or Syncfusion PDF (`syncfusion_flutter_pdf`). Do not submit to strict F-Droid-only lists until those dependencies and build-time `llamadart` native downloads are replaced.
