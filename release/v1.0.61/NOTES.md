## Faster, more focused replies

- **No more tools on "hello":** each message is checked first. Greetings and small talk get a direct answer with no tools, no document search, no memory lookup and no thinking. Other messages are offered only the tools they ask for.
- **Right answers for sums, timers and alarms:** these requests always go through their tool instead of the model guessing.
- **Thinking that ends:** reasoning models (like Qwen3) think only for harder questions, within a 512-token budget, and are made to answer if they run over. A reply can no longer end inside its thoughts.
- **The chat follows the reply:** it auto-scrolls while you are near the bottom, stays put when you scroll up to read, and the down-arrow button is gone.
- **Lighter on the CPU:** the background shark freezes during conversations, and streaming redraws about 15 times a second instead of 50, leaving more power for the model.

## What was and was not verified

- Verified on an Android emulator with Qwen3 0.6B: "hello" answers directly; "explain step by step why 91 is not prime" thinks and then answers; "what is 1234 * 56" calls the calculator and answers 69,104 (the same model guessed 67,080 before this release). 635 Flutter tests pass.
- Not tested on a physical phone. Signed with the production key and the same rotation proof as v1.0.60, so it installs over v1.0.58–v1.0.60.

Production certificate SHA-256: `C8:E8:E1:21:98:BC:B2:A4:6D:DF:EA:C5:33:5F:C6:E3:34:22:D0:C0:E8:C4:1F:80:DE:1D:49:E3:F0:8F:80:64`. Verify downloads with `SHA256SUMS.txt`.
