# Messy Virgo x402 Agent Skill

Pay-per-call crypto market context, token due diligence, and a token checker for agents. Payment is x402 v2, scheme `exact`, in USDC on Base (`eip155:8453`). There is no API key and no account signup.

An unpaid `GET` to a paid URL answers `402 Payment Required` with a `PAYMENT-REQUIRED` header. A client that can sign a USDC authorization on Base repeats the same request with a `PAYMENT-SIGNATURE` header and receives the result. The buyer pays no gas.

This repository is an agent skill plus a read-only check. It does not hold a wallet, and it does not buy anything by itself.

## Live catalog

Host: `https://api.messyvirgo.com`

Discovery: [https://api.messyvirgo.com/.well-known/x402](https://api.messyvirgo.com/.well-known/x402)

The prices below were read from that discovery document and from each route's unpaid `402` response on 26 Dec 2026. USDC uses 6 decimals, so `10000` atomic units are `0.01` USDC. If the live catalog disagrees with this table, the live catalog wins.

| Product | Method and path | Price | Delivery | Required query |
|---|---|---|---|---|
| `context.macro` | `GET /api/v1/paid/context/macros/latest` | 0.01 USDC | sync `200` | none |
| `context.news` | `GET /api/v1/paid/context/news/latest` | 0.01 USDC | sync `200` | none |
| `context.narratives` | `GET /api/v1/paid/context/narratives/trend` | 0.02 USDC | sync `200` | none |
| `dd.scorecard` | `GET /api/v1/paid/token-due-diligence/scorecard` | 0.10 USDC | `200`, or `202` with a free `wait_url` | `chain`, `contract_address` |
| `dd.compact` | `GET /api/v1/paid/token-due-diligence/compact` | 0.15 USDC | `200`, or `202` with a free `wait_url` | `chain`, `contract_address` |
| `dd.report` | `GET /api/v1/paid/token-due-diligence/report` | 0.50 USDC | `200`, or `202` with a free `wait_url` | `chain`, `contract_address`; optional `language` |
| `security.compact` | `GET /api/v1/paid/token-security/compact` | 0.10 USDC | `200`, or `202` with a free `wait_url` | `chain` (`base`, `eth`, or `robinhood`), `contract_address` |

Due diligence covers 21 chains. The token checker covers Base, Ethereum, and Robinhood Chain only. Another chain on the token checker is refused with `422` before any payment challenge, and that request is not settled.

A claim-check purchase waits up to 45 seconds. If the run is done, the paid response is `200`. If it is slower, the paid response is `202` and the body carries `wait_url`. Polling `wait_url` is free.

## What each product returns

- **Macro.** A 0-100 macro score and risk regime, a written interpretation, and scheduled US macro events for the next 14 days. Refreshed four times a day.
- **News.** Triaged crypto news for a six-hour window, with a news score, verdict, and summary. Refreshed four times a day.
- **Narratives.** Market-cap momentum of 18 sector narratives over 15, 30, and 60 days, measured against BTC, ETH, and the altcoin market. Updated daily.
- **Scorecard.** Up to 106 KPIs and 9 scores from 0 to 100, across security and performance.
- **Compact due diligence.** The scorecard plus an analyst verdict (strong signal, watch, weak, or red flag), a summary, key risks, and what to watch.
- **Report.** A written due-diligence report. `language` may be `de`, `en`, `es`, `fr`, `hi`, `id`, `nl`, `pt`, `ru`, `tr`, `vi`, or `zh`, at the same price. Default is `en`.
- **Token checker.** On-chain security of one token: simulated buy and sell, owner and mint powers, holders, and liquidity locks, with scores, a verdict, and a short summary.

A score or report is a reading of the data. It is not advice to buy or sell. Messy Virgo and its team may hold tokens that these products rate.

## 30-second install

Copy `SKILL.md` into the skill folder your agent already reads. Do this from a checkout of this repository.

**Claude Code**

```bash
mkdir -p ~/.claude/skills/messy-virgo-x402
cp SKILL.md ~/.claude/skills/messy-virgo-x402/SKILL.md
```

**Cursor**

```bash
mkdir -p .cursor/skills/messy-virgo-x402
cp SKILL.md .cursor/skills/messy-virgo-x402/SKILL.md
```

**Grok Bot**

Add this repository's `SKILL.md` as the agent skill `messy-virgo-x402`. The agent should read the live discovery document before it quotes a price or a route.

**OpenAI Codex, Windsurf, OpenClaw, and other Agent Skills clients**

`SKILL.md` follows the open Agent Skills format. Drop `SKILL.md` into your agent's skills directory (for example `.agents/skills/messy-virgo-x402/SKILL.md` or your client's configured skills folder) and attach an x402 v2 Base USDC payer.

**Any x402 HTTP agent or framework (LangChain, CrewAI, custom agents)**

Point the agent at [https://api.messyvirgo.com/llms.txt](https://api.messyvirgo.com/llms.txt) and [https://api.messyvirgo.com/.well-known/x402](https://api.messyvirgo.com/.well-known/x402). Use an x402 v2 client for Base. Official clients are Python `x402[evm]` with httpx, and TypeScript `@x402/fetch` with `@x402/evm`. Give the HTTP client at least 60 seconds, because a claim-check purchase can hold for 45 seconds.

Keep the buyer private key in the paying client's own secret store. Do not paste it into a prompt, a log, or this repository.

## Check discovery without paying

```bash
bash examples/check-discovery.sh
```

The script reads the live discovery document and sends an unpaid `GET` to each paid route. It expects HTTP 402, a `PAYMENT-REQUIRED` header, network `eip155:8453`, and the prices in the table above. It never sends a payment and never reads a private key. Exit code 0 means the live catalog still matches.

You can also inspect one challenge by hand:

```bash
curl -sS -D - -o /dev/null https://api.messyvirgo.com/api/v1/paid/context/macros/latest
```

## Free samples

These public URLs answer without payment:

- [https://api.messyvirgo.com/api/v1/public/reports/macro/latest](https://api.messyvirgo.com/api/v1/public/reports/macro/latest)
- [https://api.messyvirgo.com/api/v1/public/reports/news/latest](https://api.messyvirgo.com/api/v1/public/reports/news/latest)
- [https://api.messyvirgo.com/api/v1/public/reports/narratives/trend](https://api.messyvirgo.com/api/v1/public/reports/narratives/trend)
- [https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/scorecard](https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/scorecard)
- [https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/compact](https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/compact)
- [https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/report](https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/report)
- [https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-security/compact](https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-security/compact)

The report sample may answer `307` and then the report body. Follow that redirect.

## Reference

- Product index: [https://api.messyvirgo.com/api/v1/public/paid-products](https://api.messyvirgo.com/api/v1/public/paid-products)
- OpenAPI: [https://api.messyvirgo.com/openapi.json](https://api.messyvirgo.com/openapi.json)
- API docs: [https://api.messyvirgo.com/docs](https://api.messyvirgo.com/docs)
- Agent guide: [https://api.messyvirgo.com/llms.txt](https://api.messyvirgo.com/llms.txt)
- KPI definitions: [https://api.messyvirgo.com/api/v1/public/definitions/due-diligence/kpis](https://api.messyvirgo.com/api/v1/public/definitions/due-diligence/kpis)
- Score definitions: [https://api.messyvirgo.com/api/v1/public/definitions/due-diligence/scores](https://api.messyvirgo.com/api/v1/public/definitions/due-diligence/scores)
- How the score is built: [https://app.messyvirgo.com/how-the-score-is-built](https://app.messyvirgo.com/how-the-score-is-built)
- Due diligence page: [https://www.messyvirgo.com/x402-token-due-diligence-api/](https://www.messyvirgo.com/x402-token-due-diligence-api/)
- Token checker page: [https://www.messyvirgo.com/x402-token-security-api/](https://www.messyvirgo.com/x402-token-security-api/)
- Market context page: [https://www.messyvirgo.com/x402-crypto-market-context-api/](https://www.messyvirgo.com/x402-crypto-market-context-api/)
- Messy Virgo: [https://messyvirgo.com/](https://messyvirgo.com/)
- App: [https://app.messyvirgo.com/](https://app.messyvirgo.com/)

`https://messyvirgo.com/` redirects to `https://www.messyvirgo.com/`. The paid API itself is on `https://api.messyvirgo.com`, not on `https://app.messyvirgo.com`.

## License

MIT. See [LICENSE](LICENSE).
