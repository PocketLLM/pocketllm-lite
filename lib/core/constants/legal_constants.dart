class LegalConstants {
  static const String privacyPolicy = '''
### Privacy Policy for Blorple

**Effective Date: December 2, 2026**

The full policy, including a table of every destination, is published at https://www.blorple.app/privacy.

Blorple performs AI inference locally by default and does not include behavioral analytics, advertising trackers, or remote crash reporting of its own. Google ML Kit sends Google diagnostic data, as described in section 3. Chats remain on the device when using local inference. Configured providers and optional online actions connect to external services as described below and in the application’s Privacy & Network settings.

#### 1. Local Data Storage & Inference
- **Chat History & Personas:** All messages, prompt templates, personas, custom skills, and attached files are stored locally in sandbox Hive databases on your device.
- **Local Model Processing:** A compatible installed GGUF runs through the on-device backend. Loopback Ollama calls (`127.0.0.1` or `localhost`) remain on the Android device; a LAN or Internet endpoint sends request content to that configured host.

#### 2. Optional External Connections & User Consent
The application includes optional network capabilities, which are disabled or subject to explicit consent:
- **Automatic Update Checks:** On by default. The app asks `api.github.com` for the latest release, sending only the app version and standard HTTP headers. Turn it off in Settings; Strict Offline Mode also blocks it. A download starts only after you confirm.
- **Hugging Face Model Discovery:** Model browsing and GGUF file downloads via `huggingface.co`. Triggered only when searching or downloading models.
- **Web Search:** When you turn on web search and approve a search, the query is sent to the search provider shown in the confirmation (DuckDuckGo, Wikipedia or arXiv with no key; or Tavily, Brave, Exa, Firecrawl, Jina, TinyFish, Serper, SerpApi, Perplexity, You.com, Parallel, Bright Data, your own SearXNG server or an MCP server you add). Your API key for that provider is sent with it. Reading a page sends its address to your page reader (Crawl4AI, Jina Reader, TinyFish or Browserbase).
- **GitHub Skill Installation:** Downloading skill Markdown manifests from `raw.githubusercontent.com` upon user request.
- **Remote Ollama Endpoints:** Connecting to external or LAN-hosted Ollama servers. A prominent warning dialog requires explicit user confirmation before connecting to remote hosts.
- **OpenAI-Compatible Providers:** Sends model identifiers, prompts, relevant history, and requested attachments or embedding text to endpoints you explicitly configure.
- **External Links:** A user action can open documentation, source, release, or chat links in another application after the network policy records and allows the destination.

#### 3. Voice and Image Processing
- **Google ML Kit:** Translation, text recognition, language identification and background removal use Google's ML Kit SDKs. ML Kit sends Google diagnostic and usage data over HTTPS: device manufacturer, model and OS version, app package and version, a per-installation identifier, performance figures, input and output sizes, event types and error codes. Your text and images are processed on the device. The app asks before it first uses ML Kit, and you can turn it off under Privacy & Network. Strict Offline mode does not control this SDK traffic.
- **Image Processing:** OCR input stays in the Android ML Kit path. Chat images are sent only to a selected model/provider whose capability is explicitly configured; remote providers receive the image content.
- **Voice Features:** Speech-to-text and text-to-speech can use platform system services whose offline/network behavior depends on the installed platform engine. Audio-file transcription uses a local Cactus Whisper model; its guided installation contacts the displayed catalog destination only after the user chooses Download now.

#### 4. Locally Stored Diagnostic Logs
- Crash reports, Flutter UI errors, and activity logs are stored locally in `error_logs` and `activity_logs` Hive boxes. No telemetry or log data is uploaded automatically.

#### 5. Data Deletion and User Retention
You retain complete control over all stored data. Clearing app history, deleting specific chats, or uninstalling the app permanently removes all local databases.

#### 6. External Domains List
Blorple may communicate with these destinations (everything except update checks starts only when you use that feature):
- `api.github.com` (Update checks, on by default, can be turned off)
- `huggingface.co` and the download servers it redirects to (Model discovery & binary downloads)
- The web search provider named in each confirmation: `html.duckduckgo.com`, `wikipedia.org`, `export.arxiv.org` with no key, or the provider you set up (for example `api.tavily.com`, `api.search.brave.com`, `api.exa.ai`) (Web search)
- `r.jina.ai` or the page reader you set up (Reading a web page you approve)
- User-configured SearXNG, Crawl4AI or MCP servers (Web search)
- `raw.githubusercontent.com` (Skill manifests)
- User-configured remote Ollama IPs/domains (Remote inference)
- User-configured OpenAI-compatible domains (Remote inference and embeddings)
- User-selected HTTP(S) destinations opened in another application

#### 7. User Controls & Strict Offline Mode
In **Settings > Privacy & Network Centre**, you can toggle **Strict Offline Mode** to block all non-loopback application-owned requests and policy-aware HTTP(S) link handoffs. Loopback is allowed. The setting is not a device firewall and cannot control another app after a confirmed handoff such as an email draft or package installation.

#### 8. AI-Generated Content and Reporting
Replies in this app are written by AI language models, not by people, and they can be wrong, biased or offensive. Check anything important. Long-press a reply and choose **Report response** to flag harmful or inaccurate output. A report stays on your device unless you choose to share it through the system share sheet; Blorple never sends it anywhere by itself.

#### 9. Notifications and Background Work
While a model downloads or a long reply is generated, Android shows a notification so the work is not stopped when you switch apps. It is removed when the work ends. Voice features use the microphone only while you are in a voice conversation or dictating.
''';

  static const String aboutApp = '''
### About Blorple

_Formerly PocketLLM Lite · renamed 2026-12-02. Same app, same MIT code, same developer._

**Website:** https://www.blorple.app  
**Source:** https://github.com/blorpleapp/blorple  

**Developed By: Prashant Choudhary (Mr-Dark-debug on GitHub)**  
**Developer Profile: https://github.com/Mr-Dark-debug**  

Blorple is an open-source, auditable local AI workspace featuring transparent networking, local-by-default inference, private memory, document intelligence, and permission-controlled agent tools.

#### Core Principles
- **Local-First:** Compatible GGUF models can run on-device; loopback Ollama remains on the device, while configured LAN/remote providers receive the request content they need.
- **Transparent Privacy:** Detailed audit logging of every external request, Strict Offline Mode, and granular feature toggles.
- **No Trackers:** Zero advertising SDKs or remote crash reporting services. Google ML Kit sends Google diagnostic data (see the privacy policy).
''';

  static const String termsOfService = '''
### Terms of Service for Blorple

**Last updated: November 30, 2026**

The full terms are published at https://www.blorple.app/terms. This is a summary of what applies when you use the app.

#### 1. Free, open-source software
Blorple is free and open source under the MIT License. It is provided **"as is", without warranty of any kind**. There is no paid tier, account or service contract.

#### 2. You are responsible for your use
You choose the models, skills, remote servers, search providers and API keys the app uses, and you are responsible for following their licences and terms and the laws that apply to you. Do not use the app for unlawful purposes.

#### 3. AI output can be wrong
Replies are generated by AI models and can be inaccurate, biased or offensive. They are not legal, medical, financial or other professional advice. Check anything important with an independent source.

#### 4. Third-party content and services
Model files, skills, remote providers, web search results, MCP servers and links are third-party content. The developer does not own, host, audit or endorse them and is not responsible for them.

#### 5. Your data and keys
Chats and files stay on your device unless you use an online feature. API keys are kept in your device's secure storage. Back up anything important; uninstalling the app deletes its data.

#### 6. Limitation of liability
To the maximum extent the law allows, the developer is not liable for any loss of data, profits or other damages arising from use of the app, the models it runs or the services you connect.

#### 7. Changes
These terms may change with new versions. Continuing to use the app after an update means you accept the updated terms.
''';

  static const String license = '''
### License for Blorple

**MIT License**

Copyright (c) 2026 Prashant C

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

Third-party libraries, models, skills, and services remain subject to their own licenses and terms.
''';
}
