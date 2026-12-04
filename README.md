<div align="center">

<img src="site/assets/icon-tokenpeek.png" width="104" alt="TokenPeek">

# TokenPeek

**Your AI token spend, in the menu bar.**
Usage, balance and cost for DeepSeek · OpenCode · Ollama · any custom source — at a glance.

[English](README.md) · [简体中文](README.zh-CN.md)

[![release](https://img.shields.io/github/v/release/0xTack/TokenPeek?color=2f6f4e&label=release)](https://github.com/0xTack/TokenPeek/releases/latest)
[![platform](https://img.shields.io/badge/platform-macOS%2014%2B%20%7C%20Windows%2011-2f6f4e)](https://0xtack.github.io/TokenPeek/)
[![license](https://img.shields.io/github/license/0xTack/TokenPeek?color=2f6f4e)](LICENSE)

<img src="site/assets/hero-light.png" width="960" alt="TokenPeek menu bar panel">

</div>

## Install

**macOS 14+** — one line, no Gatekeeper prompt:

```bash
curl -fsSL https://0xtack.github.io/TokenPeek/install.sh | sh
```

Or grab the [`.dmg` / `.zip` from Releases](https://github.com/0xTack/TokenPeek/releases/latest). Builds are ad-hoc signed, not notarized — on first launch: double-click the app, click **Done**, then open **System Settings → Privacy & Security → Open Anyway**.

**Windows 11** — download the zip from Releases and unzip anywhere. SmartScreen: *More info → Run anyway*.

No account, no telemetry. Everything is read from your own machine.

## Why

You pay per token. DeepSeek charges half price off-peak. You have no idea whether today cost ¥2 or ¥40, or whether your cache is working.

TokenPeek answers that from the menu bar: what you spent, what you saved, and whether your prompts are being cached.

## Features

- **Menu bar at a glance** — `☾ Off-peak` (green) or `⚡ Peak` (orange), plus a countdown to the next switch
- **Both price tiers side by side** — Flash and Pro, off-peak and peak
- **Reads your local OpenCode usage automatically** — today / last 7 days / this month
- **Switchable sources** — official DeepSeek (by login token), OpenCode, Ollama, custom apps, custom JSONL files
- **Top 3 by API key, API name or app** — ranked by tokens
- **Local models priced as "saved"** — Ollama usage valued at the current DeepSeek rate
- **Cache hit rate** with a 7-day sparkline and concrete suggestions
- **Right-click menu** — launch at login, price source, quit
- **Bilingual UI** — English / 简体中文

## Pricing it uses

DeepSeek's official CNY pricing, per million tokens:

| Model | Cache hit (off-peak / peak) | Cache miss (off-peak / peak) | Output (off-peak / peak) |
| --- | --- | --- | --- |
| deepseek-flash | ¥0.02 / ¥0.04 | ¥1 / ¥2 | ¥4 / ¥8 |
| deepseek-v4-pro | ¥0.15 / ¥0.30 | ¥4.5 / ¥9 | ¥13.5 / ¥27 |

**Peak** is Monday–Friday, 09:00–12:00 and 14:00–18:00 Beijing time, excluding Chinese public holidays. Everything else — nights, weekends, holidays — is **off-peak at 50%**.

Chinese public holidays for 2025–2026 are built in.

Source: [DeepSeek pricing docs](https://api-docs.deepseek.com/zh-cn/quick_start/pricing/)

## Where the numbers come from

**Local OpenCode** — reads `~/.local/share/opencode/opencode.db` and counts assistant messages, pricing each one at the tier that was active at that timestamp. No login required, nothing uploaded, and it only covers this Mac.

**Official DeepSeek** — the same data as the web console, across all clients and keys. It needs your web login token (not an `sk-` API key); the menu bar has a "log in" item that fetches it for you. The token is stored locally with `600` permissions and sent only to DeepSeek.

**Any other app** — one command reports a usage record:

```bash
/Applications/TokenPeek.app/Contents/MacOS/DeepSeekCost \
  --report --app Obsidian --model deepseek-flash \
  --hit 0 --miss 1000 --output 200
```

**Any other provider** — drop a `.jsonl` into `~/Library/Application Support/DeepSeekCost/sources/`, or point the app at a script. OpenAI Admin API examples are in the [custom sources guide](docs/自定义来源接入说明.md) (Chinese).

## macOS says the app is damaged

It isn't. The build is signed ad-hoc because Apple notarization costs $99/year, and the download picked up a quarantine flag. Either use the one-line installer above (no quarantine), or:

1. Double-click the app once, then click **Done** in the warning.
2. Open **System Settings → Privacy & Security**.
3. Click **Open Anyway** next to "TokenPeek was blocked", then authenticate.

macOS 14 and earlier can still right-click the app → **Open**.

The zip also includes a `README.html` with the same steps.

```bash
xattr -dr com.apple.quarantine /Applications/TokenPeek.app
```

Details: [macOS open guide](https://0xtack.github.io/TokenPeek/macos-open.html) (Chinese).

## Build from source

```bash
./build.sh                      # compile, sign, install to /Applications, launch
./package.sh                    # Apple Silicon dmg + zip → dist/
./package-intel13.sh            # Intel
cd windows && ./build-windows.sh # Windows 11 x64
```

Requires Xcode command line tools. The app is a single Swift file (`main.swift`) built with `swiftc`.

## Self-check

```bash
"/Applications/TokenPeek.app/Contents/MacOS/DeepSeekCost" --self-test
"/Applications/TokenPeek.app/Contents/MacOS/DeepSeekCost" --check
"/Applications/TokenPeek.app/Contents/MacOS/DeepSeekCost" --usage
```

## Docs

- [Custom sources](docs/自定义来源接入说明.md) (Chinese)
- [Site & release pipeline](site/README.md) (Chinese)
- [Windows build](windows/README-Windows.md)

## License

[MIT](LICENSE)
