# 14. Personal finance

Date: 2026-12-09

Status: Accepted; container 2035 is replaced by virtual machine 2040 in [ADR 21](0021-fedora-virtual-machines.md)

## Context

The homelab needs a self-hosted personal finance application. Requirements: budgeting, net worth including investments valued at market prices, one user, and access from a phone.

This serves the first purpose, running the homelab.

## Options considered

### Software

Stars and latest release checked on GitHub on 2026-12-09.

- **Actual Budget** ([repo](https://github.com/actualbudget/actual), MIT, 30.8k stars). Strongest argument: mature envelope budgeting, schedules for subscriptions ([docs](https://github.com/actualbudget/actual/blob/master/packages/docs/docs/schedules.md)), and templates that fund schedules and send the remainder to a category ([docs](https://github.com/actualbudget/actual/blob/master/packages/docs/docs/experimental/goal-templates.md), experimental). Rejected: off-budget accounts track balances only, with no holdings or prices ([docs](https://actualbudget.org/docs/accounts/)).
- **Wealthfolio** ([repo](https://github.com/afadil/wealthfolio), AGPL-3.0, 9.9k stars). Strongest argument: one service for spending, budgets, investments with market prices, and goals with a target amount, a priority and funding accounts ([goals model](https://github.com/afadil/wealthfolio/blob/main/crates/core/src/goals/goals_model.rs)). Chosen. Its budget is planned against actual per category with optional rollover, not envelope budgeting ([budget model](https://github.com/afadil/wealthfolio/blob/main/crates/spending/src/budget/model.rs)), and it has no schedules for subscriptions.
- **Actual Budget and Wealthfolio together.** Strongest argument: each tool does what it is best at. Rejected: two services to maintain and back up, and transfers to investment accounts recorded in both.
- **Ghostfolio** ([repo](https://github.com/ghostfolio/ghostfolio), AGPL-3.0, 9.9k stars). Strongest argument: focused on investments, with several market data providers. Rejected: no budgeting, and it needs PostgreSQL and Redis.
- **Firefly III** ([repo](https://github.com/firefly-iii/firefly-iii), AGPL-3.0, 25.5k stars). Strongest argument: mature double-entry bookkeeping with budgets. Rejected: its README does not mention securities or prices.
- **Sure** ([repo](https://github.com/we-promise/sure), AGPL-3.0, 19.4k stars), a fork of the archived Maybe. Strongest argument: net worth and a mobile app. Rejected: budgeting and price tracking could not be confirmed from its README, and it needs PostgreSQL and Redis.
- **Plain-text accounting** (Beancount with Fava, hledger). Strongest argument: no server, and the data outlives any software. Rejected: mobile entry depends on third-party apps ([list](https://hledger.org/mobile.html)).

### Importing transactions

- **Bank sync through Enable Banking**, supported by Actual Budget ([docs](https://github.com/actualbudget/actual/blob/master/packages/docs/docs/advanced/bank-sync/enable-banking.md)). Strongest argument: no manual import for the current accounts. Rejected: PSD2 account information covers payment accounts only ([EBF guidance](https://www.ebf.eu/wp-content/uploads/2019/12/EBF-PSD2-guidance-Final-December-2019.pdf)), so it cannot read investment accounts; it adds a third party reading the accounts, a private key to protect and outbound access. Wealthfolio's broker sync is a paid service ([brokerages](https://wealthfolio.app/connect/brokerages/)).
- **Manual import of bank exports.** Strongest argument: no third party and no secret. Chosen.

### Reverse proxy

- **Traefik on the guest, configured as in [ADR 13](0013-photo-library-migration.md).** Strongest argument: no new dependency, and the pattern already exists. Chosen.
- **A central reverse proxy.** Strongest argument: one place for certificates and the Cloudflare token. Rejected: one more guest that every service depends on, for two services.

## Decision

- Wealthfolio, as a provisional choice: Actual Budget is the known alternative if the budget or the lack of schedules falls short.
- Container 2035, following [ADR 10](0010-guest-conventions.md): static address `10.20.0.35`, name `finance.server.internal.marcobonomi.com`.
- Data on a mount point on `zfs-fast` with `backup = true`; `protection` on and `prevent_destroy` in code, as in ADR 13.
- Traefik with the file provider and Let's Encrypt through the DNS-01 challenge, with a new Cloudflare token for this guest only, so each token can be revoked on its own.
- Transactions are imported by hand.

## Consequences

- Tested on 2026-12-09: a manual backup of container 2035 restored to a temporary container following the [restore note](../notes/restore-container-from-pbs.md); Wealthfolio started healthy and the database checksum matched the live guest.
- There is no copy of the financial data outside the home, as for the photo library.
- The service is reachable only from the home network; access from the phone away from home is decided separately.
- Reminders before annual renewals are not covered by Wealthfolio.
- Backing out: export the data as CSV or JSON from the settings ([source](https://github.com/afadil/wealthfolio/blob/main/apps/frontend/src/pages/settings/exports/exports-form.tsx)), stop container 2035, and move to Actual Budget alone or with Wealthfolio.
