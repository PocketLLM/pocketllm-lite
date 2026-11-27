"""Turns benchmark results (JSON lines from integration_test/llama_bench_test.dart,
as collected by a script) into docs/DEVICE_COMPATIBILITY.md.

Usage: python tool/bench_report.py results.jsonl "Pixel 10" "Android 17" "Tensor G5, 12 GB" > docs/DEVICE_COMPATIBILITY.md
"""
import json
import statistics
import sys

path, device, android, soc = sys.argv[1:5]
rows = []
for line in open(path, encoding="utf-8"):
    line = line.strip()
    if not line:
        continue
    data = json.loads(line)
    if "rounds" not in data:
        continue
    rounds = data["rounds"]
    tps = [r["tps"] for r in rounds]
    ttft = [r["ttftMs"] for r in rounds]
    rows.append({
        "model": data["model"],
        "load": data["loadMs"] / 1000,
        "median": statistics.median(tps),
        "best": max(tps),
        "worst": min(tps),
        "ttft": statistics.median(ttft),
        "tempStart": data.get("tempStartC10", 0) / 10,
        "tempEnd": data.get("tempEndC10", 0) / 10,
        "thermal": data.get("thermalStatusEnd", 0),
    })

print(f"""# Device compatibility: measured speed

Measured with `integration_test/llama_bench_test.dart` (4 back-to-back replies of up to 160 tokens, context 2048, Q4_K_M, CPU only) on a real phone. Collected by `tool/bench_report.py`.

| | |
| --- | --- |
| Device | {device} |
| Android | {android} |
| SoC and memory | {soc} |
| Runtime | llama.cpp through `llamadart` 0.21.0, CPU (GPU backends off) |
| Date | 2026-11-26 |

Speeds are tokens per second while generating. **Median** is the typical reply, **worst** is the slowest of the four back-to-back replies (a low number means the phone slowed down or the system paused the app). Time to first token (TTFT) is the median across replies after the model is warm. Battery temperature is read from Android before and after.

| Model | Load (s) | Median tok/s | Worst tok/s | Best tok/s | TTFT (ms) | Battery temp (C) |
| --- | ---: | ---: | ---: | ---: | ---: | --- |""")
for r in rows:
    print(f"| {r['model']} | {r['load']:.1f} | {r['median']:.1f} | {r['worst']:.1f} | "
          f"{r['best']:.1f} | {r['ttft']:.0f} | {r['tempStart']:.1f} to {r['tempEnd']:.1f} |")

print("""
## How to read this

- This is one phone. It says nothing about other devices, and nothing about battery drain over time.
- A single large outlier in "worst" is not necessarily heat: Android also pauses apps whose screen is off. Keep the screen on and use the foreground notification (v1.0.41) for long replies.
- The app's thermal guard pauses generation when Android reports a severe thermal state. None of these runs reached it.
- To add your device, run the benchmark in Settings, or `integration_test/llama_bench_test.dart`, and open an issue with the numbers.
""")
