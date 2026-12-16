# Smart Budget Manager

A local-first personal finance app built with **Flutter** — track monthly expenses, special purchases, travel and savings, with multi-currency support (TND / EUR / USD and more).

## Features

- **4 categories** — Monthly Expenses, Special Purchases, Travel, Savings, in a floating bottom bar: Home, Expenses, Plans (purchases · travel · savings) and Settings
- **Multi-currency** — TND base currency with exchange-rate conversion (per-transaction rate lock-in)
- **Charts** — pie (spend by subcategory), bar (spend per week of the month), and a 6-month trend line on the dashboard
- **Search & filters** — text, subcategory, currency, amount range (TND) and date range on monthly expenses
- **Recurring rules** — bills/subscriptions auto-insert into Monthly Expenses (or a trip / special purchase), and auto-save rules add contributions to savings goals
- **Budget alerts** — OS notifications when the monthly budget or a trip budget crosses the warning threshold (adjustable, default 80%) or 100%; each level notifies once
- **Savings & special purchases** — contribution history per goal, purchased flag for special items
- **Receipt photos** — camera or gallery, copied into app storage, on monthly expenses, travel expenses and special purchases
- **Auth & app lock** — local account, Google Sign-In, and an app lock with a PIN (salted hash in secure storage) and/or biometrics, re-locking after 30 s in the background
- **Localization** — English, French, and Arabic (RTL) via `.arb` files (`flutter gen-l10n`)
- **Dark mode** — light / dark / system, persisted across restarts
- **Design system** — deep-teal theme, Manrope font (bundled, OFL), shared components in `lib/core/theme/app_theme.dart` and `lib/presentation/widgets/ui_kit.dart`
- **Backup & restore** — export all money data to a JSON file and restore it (replaces current data; accounts, settings and receipt photos are not included)
- **Reports** — CSV or PDF export for one category or the full app, for this month, this year or all time (Settings → Data)

## Tech Stack

| Layer | Choice |
|---|---|
| UI | Flutter (Material 3) |
| State | `flutter_riverpod` |
| Database | `drift` (SQLite) with web + IO connection adapters |
| Charts | `fl_chart` |
| Notifications | `flutter_local_notifications` |
| Security | `local_auth` + `flutter_secure_storage` + `crypto` |
| Auth | `google_sign_in` + local password accounts |

## Getting Started

```bash
cd flutter
flutter pub get
flutter run
```

Regenerate localization files after editing `.arb` files:

```bash
flutter gen-l10n
```

Run the tests (repository, migration, provider logic and widget tests):

```bash
flutter test
```

Regenerate drift database code after editing `lib/data/local/database.dart`:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Project Layout

```
flutter/lib/
├── core/            → notification service, theming helpers, avatar utils
├── data/
│   ├── local/       → drift database (schema v7, with migrations) + platform connections
│   ├── models/      → default categories / currencies / regions
│   └── repositories/ → budget, settings, and auth repositories
├── logic/           → riverpod providers (state, filters, alerts, formatting)
├── l10n/            → .arb files + generated localizations
└── presentation/
    ├── screens/     → auth (login, lock), home, monthly, plans, special, travel,
    │                  savings, settings (rates, recurring rules)
    ├── shell/       → bottom-navigation shell (Home, Expenses, Plans, Settings)
    └── widgets/     → UI kit, shared form widgets, charts, goal cards
```

The full product spec lives in [docs/smart_budget_manager_spec.md](docs/smart_budget_manager_spec.md).
