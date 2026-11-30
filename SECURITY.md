# Security Policy

## Supported version

Security fixes target the latest published PocketLLM Lite release. Older builds may not receive fixes.

## Report a vulnerability privately

Do not open a public issue for an unpatched vulnerability. Email **prashantc592114@gmail.com** with:

- the affected version and platform;
- reproducible steps or a minimal proof of concept;
- the expected impact and any known preconditions; and
- a safe way to contact you about remediation.

Please avoid accessing other people's data, disrupting services, or publishing exploit details before a fix is available. Receipt will normally be acknowledged within 48 hours, but remediation time depends on severity and reproducibility.

## Product security boundaries

PocketLLM Lite is local-first, not network-free:

- chats, settings, imported documents, indexes, memories, and local notes are stored in the application sandbox;
- provider API keys and embedded-server keys use platform secure storage;
- encrypted exports use AES-256-GCM with a PBKDF2-derived key and are validated before an import replaces local data;
- local inference stays on the device, while configured Ollama or OpenAI-compatible providers receive the prompt and context needed for a request;
- explicit model/update downloads, web search (the provider named in each confirmation), page reading, GitHub skill installation, and external links contact their displayed destinations; and
- Strict Offline Mode centrally blocks non-loopback app-managed HTTP clients and policy-aware external navigation. It cannot prevent another app from using the network after the user intentionally hands content to it, such as an email composer.

The optional embedded OpenAI-compatible server requires an API key. Binding it beyond loopback exposes the service to the selected network; use a trusted LAN and firewall because v1.0.36 does not provide TLS, trusted-host, or CORS allowlists.

Downloaded models and third-party skills remain third-party content. Review their source, license, checksum, requested capabilities, and output before relying on them.

## Verify a download

Starting with **v1.0.60**, release APKs are signed with the PocketLLM Lite production key:

- Certificate: `CN=PocketLLM Lite, OU=Release, O=PocketLLM, C=DE`
- SHA-256: `C8:E8:E1:21:98:BC:B2:A4:6D:DF:EA:C5:33:5F:C6:E3:34:22:D0:C0:E8:C4:1F:80:DE:1D:49:E3:F0:8F:80:64`

Releases up to v1.0.58 were signed with a debug certificate (SHA-256 `F1:1E:97:69:…:E3:B5`). v1.0.60 carries an APK Signature Scheme v3 rotation lineage from that certificate to the production key, so Android 9 and newer install it as an update. Android 7 and 8 do not read the lineage: back up in **Settings › Chats & Local Data**, uninstall, install v1.0.60 and restore.

Check the file against `SHA256SUMS.txt` on the release page, and the signer with `apksigner verify --print-certs <apk>`.
