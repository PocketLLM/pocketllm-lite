# Device compatibility: measured speed

Measured with `integration_test/llama_bench_test.dart` (4 back-to-back replies of up to 160 tokens, context 2048, Q4_K_M, CPU only) on a real phone. Collected by `tool/bench_report.py`.

| | |
| --- | --- |
| Device | Pixel 10 |
| Android | Android 17 |
| SoC and memory | Tensor G5, 12 GB |
| Runtime | llama.cpp through `llamadart` 0.21.0, CPU (GPU backends off) |
| Date | 2026-11-26 |

Speeds are tokens per second while generating. **Median** is the typical reply, **worst** is the slowest of the four back-to-back replies (a low number means the phone slowed down or the system paused the app). Time to first token (TTFT) is the median across replies after the model is warm. Battery temperature is read from Android before and after.

| Model | Load (s) | Median tok/s | Worst tok/s | Best tok/s | TTFT (ms) | Battery temp (C) |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| smollm2-360m | 1.9 | 27.6 | 26.8 | 30.8 | 103 | 23.4 to 23.1 |
| qwen3-0.6b | 1.5 | 18.8 | 1.8 | 24.7 | 712 | 22.8 to 24.0 |
| gemma-3-1b | 2.3 | 18.3 | 9.5 | 18.9 | 176 | 24.0 to 26.1 |
| llama-3.2-1b | 2.3 | 19.4 | 19.1 | 19.7 | 148 | 26.1 to 26.1 |
| qwen3-1.7b | 2.8 | 14.9 | 14.7 | 15.3 | 774 | 27.9 to 25.6 |

## How to read this

- This is one phone. It says nothing about other devices, and nothing about battery drain over time.
- A single large outlier in "worst" is not necessarily heat: Android also pauses apps whose screen is off. Keep the screen on and use the foreground notification (v1.0.41) for long replies.
- The app's thermal guard pauses generation when Android reports a severe thermal state. None of these runs reached it.
- To add your device, run the benchmark in Settings, or `integration_test/llama_bench_test.dart`, and open an issue with the numbers.


## Not measured yet

Only the five models above have been run. Llama 3.2 3B, Qwen3 4B, Phi-4 mini and Gemma 3 4B have **no** numbers here, so the app makes no speed claim for them. The slow replies in the table (Qwen3 0.6B round 3 at 1.75 tok/s, Gemma 3 1B round 4 at 9.5 tok/s) were not explained: the battery stayed under 30 C and Android reported no thermal status, so there is no sign of heat, but the cause is unknown. Treat any single round far below the median as an unexplained stall until it is reproduced.

No other phone has been measured. Other devices, the emulator (about 12 tok/s on a desktop CPU) and GPU backends are not covered by this table.
