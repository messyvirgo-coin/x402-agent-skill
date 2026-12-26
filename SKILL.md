---
name: messy-virgo-x402
description: Use Messy Virgo x402 pay-per-call endpoints for crypto macro context, curated news, narrative momentum, token due diligence, and the token checker. Use when an agent needs a paid USDC-on-Base x402 call, a free sample, or a read-only check of the live 402 challenge. Do not pay unless the user asked for that purchase.
---

# Messy Virgo x402

Messy Virgo sells crypto market context, token due diligence, and a token checker per request. Payment is x402 v2, scheme `exact`, USDC on Base (`eip155:8453`). There is no API-key signup.

Base host: `https://api.messyvirgo.com`

Read the live catalog before quoting a price, route, or product count:

- Discovery: https://api.messyvirgo.com/.well-known/x402
- Product index: https://api.messyvirgo.com/api/v1/public/paid-products
- Agent guide: https://api.messyvirgo.com/llms.txt
- OpenAPI: https://api.messyvirgo.com/openapi.json

If this file and the live catalog disagree, the live catalog wins.

## When to use each endpoint

All paid routes are `GET`.

| Use this when you need | Product | URL | Price on 26 Dec 2026 |
|---|---|---|---|
| Macro regime, 0-100 score, written interpretation, US events for the next 14 days | `context.macro` | https://api.messyvirgo.com/api/v1/paid/context/macros/latest | 0.01 USDC |
| Triaged crypto news for the latest six-hour window | `context.news` | https://api.messyvirgo.com/api/v1/paid/context/news/latest | 0.01 USDC |
| Which of 18 narratives lead over 15, 30, and 60 days versus BTC, ETH, and alts | `context.narratives` | https://api.messyvirgo.com/api/v1/paid/context/narratives/trend | 0.02 USDC |
| KPI scorecard for one token | `dd.scorecard` | https://api.messyvirgo.com/api/v1/paid/token-due-diligence/scorecard | 0.10 USDC |
| Scorecard plus a written verdict for one token | `dd.compact` | https://api.messyvirgo.com/api/v1/paid/token-due-diligence/compact | 0.15 USDC |
| Full written due-diligence report, optionally in another language | `dd.report` | https://api.messyvirgo.com/api/v1/paid/token-due-diligence/report | 0.50 USDC |
| On-chain security check of one token on Base, Ethereum, or Robinhood Chain | `security.compact` | https://api.messyvirgo.com/api/v1/paid/token-security/compact | 0.10 USDC |

Prefer the free sample when the user only wants to see the shape of a response.

## Query parameters

Context routes have no required query.

- `context.macro`: optional `as_of` (ISO date `YYYY-MM-DD`). Returns the latest snapshot on or before that date.
- `context.news`: optional `as_of` (ISO date or timestamp). Optional `include`: comma-separated `summary`, `score_components`, `active_items`, `monitoring_items`, `archived_items`, `source_diagnostics`, or `all`.
- `context.narratives`: optional `as_of`, `windows` (subset of `15,30,60`), `baselines` (`altcap_ex_stables`, `btc`, `eth`), and `narratives` (ids or labels).

Due diligence requires `chain` and `contract_address`. Supported `chain` values: `aptos`, `arbitrum`, `avax`, `base`, `bsc`, `celo`, `cro`, `eth`, `ftm`, `linea`, `mantle`, `optimism`, `polygon_pos`, `robinhood`, `scroll`, `sei-network`, `solana`, `sui-network`, `ton`, `tron`, `zksync`.

The report also accepts optional `language`: `de`, `en`, `es`, `fr`, `hi`, `id`, `nl`, `pt`, `ru`, `tr`, `vi`, `zh`. Default `en`. Same price in every language.

The token checker requires `chain` and `contract_address`. `chain` must be `base`, `eth`, or `robinhood`.

Example used by the public API guide:

```text
https://api.messyvirgo.com/api/v1/paid/token-due-diligence/scorecard?chain=base&contract_address=0x940181a94A35A4569E4529A3CDfB74e38FD98631
```

## How to handle 402

1. Send the `GET` without payment. A bare paid URL, and a valid query without payment, answers `402`.
2. Read the `PAYMENT-REQUIRED` header. It is base64 JSON. Pick the accepted requirement: scheme `exact`, network `eip155:8453`, USDC amount, and `payTo`. `amount` is in USDC atomic units (6 decimals). `10000` is 0.01 USDC.
3. The JSON body names `product_code`, `price_usd`, `required_params`, the payment header `PAYMENT-SIGNATURE`, and `hold_seconds` for claim-check products.
4. Only if the user asked to buy: let an x402 client sign the USDC authorization and repeat the identical request with `PAYMENT-SIGNATURE`. The buyer pays no gas.
5. Read the result. Context routes answer `200`. Due diligence and the token checker answer `200` when the run finishes within 45 seconds, otherwise `202` with a free `wait_url`. Poll `wait_url` until it is no longer `202`. Do not pay again for that poll.
6. The settlement receipt is in `PAYMENT-RESPONSE`.

Give the HTTP client at least 60 seconds.

A request that carries a query and fails validation answers `422` before any payment challenge. That includes an unknown query parameter, and a token-checker `chain` other than `base`, `eth`, or `robinhood`. A `422` is not settled. Fix the query. Do not treat `422` as a payment request.

Over 120 requests per 60 seconds per client network address and route, the API answers `429` with `Retry-After`. Quote `X-Request-Id` or the body field `request_id` when reporting a problem.

## Response fields

Use only fields that are in the response. Do not infer a formula from a score.

**Macro** (`context.macro`): `snapshot_date`, `observed` (`score`, `regime_label`), `news_overlay`, `effective` (`score`, `regime_label`), `interpretation`, `events`.

**News** (`context.news`): `snapshot_date`, `news_score_final`, `news_verdict`, `news_title`, `news_summary`, `curated_items` (headline, summary, materiality, impact direction).

**Narratives** (`context.narratives`): `snapshot_date`, `windows_days`, `baselines`, `narratives` with `narrative_id`, `narrative_label`, `change_pct_by_window`, and `relative_pp_by_baseline`.

**Due diligence and token checker**: top-level `process_id`, `lens_type`, `status`, `stage`, `outputs`, `symbol`, `retrieved_at`, `is_cached`, `cache_age_seconds`, `error`, `wait_url`.

Each item in `outputs` has `artifact_type`:

- `kpis`: KPI rows with `id`, `name`, `status`, `current`, `source`, and category.
- `scores`: score rows with `id`, `name`, `value`, `status`, and a verdict in the score metadata.
- `narrative`: `summary`, and on due diligence a `verdict` with `label` and `text`.
- `report`: written report content (`header`, `body`, `footer`, `annexes`), on `dd.report`.

`is_cached` and `cache_age_seconds` say whether the bought run was already finished before the purchase.

## Free samples

- https://api.messyvirgo.com/api/v1/public/reports/macro/latest
- https://api.messyvirgo.com/api/v1/public/reports/news/latest
- https://api.messyvirgo.com/api/v1/public/reports/narratives/trend
- https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/scorecard
- https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/compact
- https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-due-diligence/report
- https://api.messyvirgo.com/api/v1/public/paid-products/samples/token-security/compact

## Safety

- Do not buy unless the user explicitly asked for that call and accepted the live price.
- Never print, log, or commit a private key, seed phrase, or API token. The paying client reads its buyer key from its own secret store.
- Never ask the user to paste a private key into chat.
- Describe only the public response fields, the public verdict, and the public score page: https://app.messyvirgo.com/how-the-score-is-built
- A score, verdict, or report is not advice to buy or sell.
- Messy Virgo and its team may hold tokens that these products rate.
- If a live URL fails, treat that check as failed. Do not reuse an older price.

## Links

- https://messyvirgo.com/
- https://app.messyvirgo.com/
- https://api.messyvirgo.com/docs
