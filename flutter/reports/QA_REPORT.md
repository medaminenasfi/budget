# Smart Budget — QA Report

| | |
|---|---|
| **Testing date** | 16 December 2026 |
| **App version** | 2.0.0+1 (`pubspec.yaml`) |
| **Code base** | commit `e43f8cf` + uncommitted QA changes in the working tree (nothing committed) |
| **Flutter** | 3.47.2 (stable) |
| **Device** | Android Emulator `Medium_Phone_API_35` — Android 15 (API 35), x86_64, Google Play image |
| **Host** | Windows 11 — `flutter test` (headless) |

---

## A. Executive summary

The redesigned app is in **good shape**. Every main screen rendered on a real Android emulator at four screen sizes, in light mode, dark mode, with huge amounts / long text, and with no data, **without a single layout or overflow error**. All automated tests pass.

The audit found **11 defects**, 3 of them high severity: wrong monthly totals, a crash when two trips start on the same day, and a broken expense search. **All 11 are fixed**, and each fix was re-tested. For the 5 code defects, a regression test was proven to **fail on the old code and pass on the new code**.

| Metric | Result |
|---|---|
| Screens / views tested on device | all main views + lock, Recurring, Exchange rates, French and Arabic (RTL) × 4 sizes (**58 screenshots per size, 232 total**) |
| Automated tests executed (final run) | **121** = 88 host + 17 auth flows on the emulator + 12 journeys on the emulator + 4 on-device screenshot tours |
| Passed | **121** |
| Failed | **0** (failures found during the audit were bugs, all fixed — see §E) |
| Blocked | **3 checks** need real accounts or system UI (see §G) |
| `flutter analyze` | **No issues found** |
| Release assessment | **READY WITH MINOR ISSUES** (see §H) |

> **Debt Tracker.** Removed entirely at the product owner's request: screen, repository code, strings and tests. Database schema v8 drops the `debts` table and its unused category (migration test included); restoring an old backup drops that category too. Debt items in the QA brief do not apply.
>
> **Currencies.** The app now offers only **TND, EUR and USD**. Entries saved earlier in another currency still display and stay editable; a saved display currency outside these three falls back to TND.

---

## 1. Application audit — inventory and checklist

**Navigation:** floating bottom bar with 4 tabs: Home · Expenses · Plans (Purchases / Travel / Savings switcher) · Settings. On Android, Back returns to Home before leaving the app. Secondary routes: Trip details, Recurring expenses, Exchange rates. Auth routes: Onboarding, Login/Register, Lock screen, Biometric setup.

**Forms (9):** Add/edit expense, Set monthly budget, Add/edit special purchase, Add/edit savings goal, Add money (contribution), Add/edit trip, Add/edit travel expense, Add recurring rule, Exchange rate.
**Validation rules:** title/name required; amount must parse (comma or dot) and be > 0; trip budget > 0; auto-save rule needs a goal.

**Financial calculations:** monthly spent / budget / remaining / % used; category aggregation (donut); week-of-month aggregation (bar chart); goal funded / remaining / % (purchases, savings); trip spent / remaining; currency conversion into TND (per-transaction rate); budget alerts at a threshold (default 80%) and 100%.

**CRUD:** expenses, budgets, special purchases (+ contributions, mark as bought), savings goals (+ contributions, auto-save), trips (+ travel expenses), recurring rules, exchange rates, profile, backup/restore, CSV/PDF export.

**States:** loading (spinner), error (`LoadError`), empty (`EmptyMessage`) on every list screen.

| Area | Checklist items | Covered by |
|---|---|---|
| Dashboard | totals, remaining, % used, alerts, quick actions, budget cards, empty state | unit + journey + device tour |
| Expenses | add / edit / delete, month switch, search, filters, category & weekly analytics, validation, empty & error states | unit + journey + device tour |
| Purchases | add, fund, progress, remaining, mark as bought, empty state | unit + journey + device tour |
| Travel | add trip, add expense, edit budget, remaining, status, delete, same-day trips | unit + journey + device tour |
| Savings | add goal, contribute, cap at target, progress, empty state | unit + journey + device tour |
| Navigation | all tabs, Plans sections, state kept between tabs, Back → Home, compact bar < 340 px | journey (host + device) |
| Demo data | seed, no duplicates, totals correct, reset, isolation from user data, UI toggle | unit + journey |
| Settings | theme, language, currency, alerts, security, data, demo, sign out | device tour (render), journey (demo toggle) |
| Visual | 4 sizes, dark mode, large amounts, long text, empty states, keyboard | on-device screenshot tour |

---

## 2. Demo data

**Where:** Settings → **Demo** → *Demo mode* switch, and *Reset demo data*. A "Demo data" badge appears on Home while it is on.

**How it is kept separate:** demo mode opens a **separate database file** (`smart_budget_demo.sqlite`; on web, `smart_budget_demo`). The user's database is never opened while demo mode is on and is never written to.

- `DemoDataService` refuses to run against a non-demo database: `StateError`, covered by a unit test.
- Seeding is idempotent (a `demo_seeded` marker), so restarts never duplicate records (unit test).
- *Reset* wipes and re-seeds **only** the demo database (unit test).
- Signing out leaves demo mode first. The PIN/biometric lock still applies.

**Data:** all identities and records are fictional (profile "Sami Trabelsi", `sami.demo@example.com`), amounts in TND. Everything goes through the app's own repositories and models, and no numbers are hard-coded in widgets.

| Area | Content (December 2026 scenario) | Verified totals |
|---|---|---|
| Monthly expenses | Budget **2,500.000 TND**; 21 December expenses (rent, groceries, bills, transport, health, shopping, entertainment, education, family, personal care) from 12.800 to 750.000 TND, including one 4.99 € subscription; 12 November expenses (budget 2,400.000) | Spent **2,040.516 TND**, remaining **459.484**, **82 %** |
| Special purchases | Laptop for work · Washing machine (bought) · Noise-cancelling headphones (EUR) · New smartphone | 63 % · 100 % · 40 % · 13 % |
| Travel | Tozeur & Douz (Nov, completed) · Hammamet & Nabeul (14–19 Dec, in progress) · Istanbul (Feb 2027, upcoming, incl. a EUR hotel deposit) | remaining 101.000 · 428.500 · 1,692.000 TND |
| Savings | Emergency fund · Car down payment · Summer holiday 2027, each with a dated contribution history | 62 % · 25 % · 70 % |
| Recurring | Rent and Internet (monthly), auto-save 400 TND → Emergency fund; first due January 2027 (no surprise inserts in December) | — |
| Exchange rates | EUR 3.40, USD 3.12 | — |

Every figure above is asserted in `test/demo_data_test.dart` against values derived from the seeded records. For example, each goal's funded amount must equal the sum of its contribution log.

---

## B. Feature testing matrix

Counts are automated test cases that target the feature (final run). The *device* column counts on-device runs.

| Feature | Tests | Passed | Failed | Status | Main tests |
|---|---:|---:|---:|---|---|
| Dashboard | 5 + 4 device | 9 | 0 | ✅ Pass | remaining = budget − spent; ended-trip alerts; demo December totals; Scenario 1 Home total; demo-mode toggle |
| Expenses | 17 + 4 device | 21 | 0 | ✅ Pass | month bounds (BUG-01); EUR conversion; edit/delete; category & weekly aggregation; search & filters; amount parsing (BUG-03); empty, error and validation journeys; Scenario 1; search journey (BUG-04) |
| Purchases | 3 + 4 device | 7 | 0 | ✅ Pass | funding / remaining / mark bought; goal funding = contribution log; create journey |
| Travel | 6 + 4 device | 10 | 0 | ✅ Pass | remaining after expenses and budget change; same-day trips (BUG-02); delete cascades; ended-trip alerts (BUG-05); demo trips; Scenario 4 |
| Savings | 4 + 4 device | 8 | 0 | ✅ Pass | contributions add up, capped at target, completion; funding-notes parsing; demo goals; Scenario 2 |
| Debt Tracker | 1 | 1 | 0 | ⚪ N/A (UI removed) | repository: partial payment, overpayment settles at 0 |
| Navigation | 3 + 12 device | 15 | 0 | ✅ Pass | Scenario 5 (all tabs + Android Back → Home); Plans section kept; compact 320 px bar; all journeys on the emulator |
| Demo data | 9 | 9 | 0 | ✅ Pass | isolation, idempotency, totals, reset, profile, UI toggle keeps user data untouched |
| Existing suite (backup/report, repository, migration, providers, theme/l10n widgets) | 31 | 31 | 0 | ✅ Pass | pre-existing tests, unchanged |

---

## C. UI / responsive testing

**Method:** `integration_test/screenshot_tour_test.dart` runs on the emulator via `flutter drive`. It walks every main screen and captures screenshots. Any Flutter layout error (RenderFlex overflow, unbounded constraints, exceptions) is recorded and fails the run. Screen sizes were set with `adb shell wm size/density`, which gives exact logical sizes, and reset afterwards.

Each size covers 37 screenshots:
- **Demo data, light:** home, home_bottom, expenses, expenses_transactions, expenses_bottom, expenses_filters, plans_purchases, plans_travel, trip_details, plans_savings, settings, settings_bottom, add_expense_keyboard, add_expense_validation.
- **Dark mode:** the same 12 screens.
- **Edge data:** home, expenses, purchases, travel, savings.
- **Empty account:** home, expenses, purchases, travel, savings.
- **Sign-in flow:** onboarding, login.

| Size | Device config | Layout errors | Result | Notes |
|---|---|---:|---|---|
| 360 × 800 | 1080×2400 @ 480 dpi | **0** | ✅ | Smallest phone. Found BUG-09, BUG-10, BUG-11 here; all fixed and re-captured. Bottom bar shows icons + selected pill. |
| 390 × 844 | 1170×2532 @ 480 dpi | **0** | ✅ | — |
| 412 × 915 | 1236×2745 @ 480 dpi | **0** | ✅ | Full labels in bottom bar. |
| 768 × 1024 (tablet) | 1536×2048 @ 320 dpi | **0** | ⚠️ Works | Phone layout stretched to full width (very wide cards, large empty margins). See R-02. |

**Checklist results**

| Check | Result |
|---|---|
| Text overflow / RenderFlex overflow | ✅ None at any size. One latent overflow (month label) fixed — BUG-08 |
| Spacing, alignment, card consistency | ✅ Consistent across screens. Truncated budget-card and trip-card text fixed (BUG-09, BUG-10) |
| Bottom navigation overlap | ✅ Lists end with clearance above the floating bar |
| FAB overlap | ⚠️ While scrolling, the FAB floats over list content (standard Material behaviour, list end has clearance). Empty-state button hidden behind FAB fixed (BUG-11) |
| Keyboard covering inputs | ⛔ Blocked — the emulator uses a hardware keyboard, so the soft keyboard never appeared (R-04). Dialogs fit on 360×800 without it |
| Scrolling / SafeArea | ✅ All screens scroll to their end. Status bar and gesture bar are respected |
| Charts | ✅ Donut and weekly bars render with demo, huge-amount and single-item data |
| Empty states | ✅ Every list has an icon + message. Single primary action (FAB) |
| Long descriptions | ✅ Ellipsis on one line in lists. Up to two lines for trip names and goal subtitles |
| Large amounts (≈ 1 billion TND) | ✅ Fit everywhere, over-budget values shown in red. ⚠️ No thousands separators (R-01) |
| Dark mode | ✅ All 12 screens checked. Contrast fine, no light-only colours |
| Visual consistency | ✅ Same header, card, pill, icon and spacing system on every page |

Screenshots: [`reports/screenshots/<size>/<screen>.png`](screenshots/), e.g. `screenshots/360x800/home.png`, `screenshots/768x1024/dark_settings.png`.

---

## D. Automated test results

| Suite | Command | Result |
|---|---|---|
| Static analysis | `flutter analyze` | **No issues found** |
| Unit tests (repositories, calculations, demo data, migration, providers, backup/report) | `flutter test` | **53 / 53 passed** |
| Widget + journey tests (host, real `MainShell`, in-memory DB, real Manrope fonts) | `flutter test` | **20 / 20 passed** |
| **Host total** | `flutter test` | **73 / 73 passed** (00:16) |
| Journeys on Android emulator (API 35) | `flutter test integration_test/journeys_test.dart -d emulator-5554` | **12 / 12 passed** |
| Screenshot tour on emulator | `flutter drive … screenshot_tour_test.dart --dart-define=QA_SIZE=…` | **4 / 4 sizes passed, 0 layout errors** |

**New test files**

| File | Kind | Tests |
|---|---|---:|
| `test/qa_calculations_test.dart` | unit: totals, remaining, conversion, edit/delete, category & weekly aggregation, search/filters, savings & purchase progress, travel, debt balance, input validation, 4 bug regressions | 22 |
| `test/demo_data_test.dart` | unit: isolation, idempotency, totals, goals, trips, recurring, reset | 8 |
| `test/qa_journeys_test.dart` | widget/journey: Scenarios 1, 2, 4, 5, Plans state, compact nav, empty/error states, validation, search, purchase creation, demo toggle | 12 |
| `test/support/test_app.dart` | harness: real app shell, isolated in-memory DBs, stubbed plugins, real fonts | — |
| `integration_test/journeys_test.dart` | runs the 12 journeys on a device | — |
| `integration_test/screenshot_tour_test.dart` + `test_driver/integration_test.dart` | on-device visual tour + screenshot saver | — |

**Required integration scenarios**

| Scenario | Status |
|---|---|
| 1. Add expense → dashboard total → listed in Monthly Expenses | ✅ host + emulator |
| 2. Create savings goal → add contribution → progress (25 %) | ✅ host + emulator |
| 3. Create debt → record payment → remaining | ⚪ N/A: Debt Tracker UI removed. Repository behaviour unit-tested |
| 4. Create trip → add expense → remaining travel budget | ✅ host + emulator |
| 5. Navigate through all destinations (+ Android Back) | ✅ host + emulator |

All tests use **isolated in-memory databases**. No real app database was opened, reset or modified. Only SDK packages were added (`integration_test`, `flutter_driver`, both `sdk: flutter`).

---

## D2. Second round (follow-up fixes)

| ID | Severity | Area | Problem | Fix | Proof |
|---|---|---|---|---|---|
| AUTH-01 | **High** | Login / sign-up | After entering the password, the app went through start-up again and showed the **PIN lock right after login** | Sign-in goes straight to the signed-in app (`/home`) | Device + host test; fails on old code |
| AUTH-02 | **High** | Sign-out / lock | Signing out (incl. "Forgot PIN? Sign out") **kept the old PIN**, so the next sign-in was locked by a PIN the user may not know | Sign-out clears PIN and biometric lock | Device + host test; fails on old code |
| AUTH-03 | Medium | Passwords | Passwords stored as **unsalted SHA-256** | Salted PBKDF2-SHA256 (20,000 rounds) in a background isolate; old hashes still work and are upgraded at next login | Unit tests |
| AUTH-04 | Medium | Start-up | Any start-up error left an **endless spinner**; a session for a deleted profile was never cleared | Falls back to sign-in; stale session cleared | Host + device tests |
| AUTH-05 | Medium | Login | DB error left the Sign-in button stuck; Google-only accounts got "wrong password" | Errors caught; clear message for Google accounts | Tests |
| AUTH-06 | Low | Sign-up | Email check was only "contains @"; no password confirmation; duplicate email found only at the last step | Real email format check, confirm-password field, duplicate checked on step 1 | Tests |
| AUTH-07 | Low | Google | Android refused Google Sign-In unless a web client ID was set | Web needs the ID (button hidden without it); Android/iOS use their registered OAuth client | Code review (needs a real Google account) |
| R-01 | Low | Amounts | No thousands separators | "2,040.516 TND" everywhere on screen (inputs and CSV stay plain) | Unit tests + screenshots |
| R-02 | Low | Tablet | Phone layout stretched full width | From 700 px the app is a centred 600 px column (pages, dialogs, sheets) | 768×1024 screenshots |
| R-03 | Low | FAB | Floating button covered list content while scrolling | Button slides away on scroll down, returns on scroll up | Screenshots |
| R-04 | — | Keyboard | Not checked before | Tour measures the real keyboard on the emulator: the focused field stayed above it in every case, 0 issues at 4 sizes. Note: on this emulator the add-expense dialog only raised a short keyboard strip; the sign-up form raised a full keyboard (up to 320 px) | Device tour |
| R-08/09 | — | Coverage | Arabic, French, Recurring, Exchange rates, lock screen not in tour | Added to the tour at all 4 sizes | 232 screenshots |

## E. Bug report

All bugs below are **fixed** and **re-tested (Pass)**. "Regression proven" means the new test was run against the original code, failed, and then passed with the fix.

| ID | Severity | Area | Description |
|---|---|---|---|
| BUG-01 | **High** | Expenses, Dashboard | Expenses dated the 1st at 00:00 were counted in **two months** |
| BUG-02 | **High** | Travel | Creating a second trip that starts on the same day **crashed** |
| BUG-04 | **High** | Expenses | Expense **search did not filter**: typed text was discarded |
| BUG-07 | Medium | All forms | Invalid input gave **no feedback**: Save silently did nothing |
| BUG-06 | Medium | Expenses, Plans, Home | Lists were replaced by a spinner on every reload, so the search field lost focus after each keystroke |
| BUG-11 | Medium | Purchases, Savings, Travel, Expenses | Empty-state button hidden behind the floating button (duplicate action) |
| BUG-03 | Low | All amount fields | "NaN", "Infinity", "1e400" threw an exception |
| BUG-05 | Low | Alerts | Budget alerts kept reporting trips that had already ended |
| BUG-08 | Low | Expenses | Month label in the month selector could overflow |
| BUG-09 | Low | Home | Budget cards cut off the remaining amount at 360 px |
| BUG-10 | Low | Travel | Trip title truncated and dates wrapped at 360 px |

**BUG-01 — Month totals double-count the 1st of the next month** · High
- *Steps:* add an expense dated 1 January (the date picker produces 00:00). Open December.
- *Expected:* the expense appears only in January.
- *Actual:* it also appears in December's list, total and dashboard.
- *Root cause:* `isBetweenValues(start, nextMonthStart)` is SQL `BETWEEN`, which is inclusive at both ends.
- *Fix:* half-open range `date >= start AND date < nextMonthStart` (`_inMonth` in `budget_repository.dart`), used by the monthly list and the dashboard.
- *Retest:* ✅ Pass. Regression proven.

**BUG-02 — Two trips starting the same day crash** · High
- *Steps:* add trip A starting 20 Dec, then trip B also starting 20 Dec.
- *Expected:* both are saved.
- *Actual:* `SqliteException(2067): UNIQUE constraint failed: budgets…`, and the second trip can't be created.
- *Root cause:* a trip's budget scope was its start timestamp, and the unique index covers (category, month, year, scope).
- *Fix:* `_freeTripScope()` picks the next free scope.
- *Retest:* ✅ Pass. Regression proven.

**BUG-03 — Non-finite amounts throw** · Low
- *Steps:* type `Infinity` in an amount field.
- *Expected:* rejected as invalid.
- *Actual:* `UnsupportedError` from `.round()` (red error in the converted preview, exception on Save).
- *Fix:* `parseCurrencyMinor` rejects NaN/∞ and values above 1,000,000,000.
- *Retest:* ✅ Pass. Regression proven.

**BUG-04 — Expense search discards the typed text** · High
- *Steps:* Expenses → type "fuel" in Search.
- *Expected:* only "Fuel" is listed.
- *Actual:* the list stays unfiltered (21 items) and the field is cleared.
- *Root cause:* `filteredMonthlyExpensesProvider` awaited the expense list *before* watching the auto-dispose search/filter providers. During the await they had no listener and were disposed, resetting to empty.
- *Fix:* watch all filter state before the first `await`.
- *Retest:* ✅ Pass. Regression proven (journey test fails on the old provider).

**BUG-06 — Lists flash a spinner on every reload, losing focus and scroll** · Medium
- *Steps:* type in the Expenses search, or change month.
- *Expected:* content stays while results update.
- *Actual:* each change rebuilt the whole page as a spinner, unmounting the search field. Found by code analysis while root-causing BUG-04; not reproduced separately.
- *Root cause:* `AsyncValue.when` shows loading on dependency reloads by default.
- *Fix:* `skipLoadingOnReload: true` on all 12 screen-level `when` calls (Home, Expenses, Purchases, Savings, Travel, Trip details, Recurring, Rates).
- *Retest:* ✅ Pass (search journey on host and emulator).

**BUG-07 — Forms give no validation feedback** · Medium
- *Steps:* open Add expense → tap Save with empty fields.
- *Expected:* the error is explained.
- *Actual:* nothing happens.
- *Fix:* all 9 forms show "This field is required" / "Enter an amount greater than 0" (EN/FR/AR) and stay open. Errors clear as the user types.
- *Retest:* ✅ Pass (validation journey; screenshot `add_expense_validation.png`).

**BUG-08 — Month label could overflow** · Low
- *Steps:* 390 px layout with a wide font, or long localized month names / large text scale.
- *Expected:* the label ellipsizes.
- *Actual:* "RenderFlex overflowed by 12 pixels" (reproduced in the widget test with the default test font).
- *Fix:* `Flexible` + one-line ellipsis.
- *Retest:* ✅ Pass. 0 layout errors at all sizes.

**BUG-05 — Alerts for finished trips** · Low
- *Steps:* have a trip that ended last month above 80 % of its budget.
- *Expected:* no alert, since nothing can be done about it.
- *Actual:* Home showed "Trip: Tozeur & Douz: 89 % used" (on-device screenshot).
- *Fix:* trips whose end date is before today are skipped. The last day still counts.
- *Retest:* ✅ Pass. Regression proven. Re-captured on device.

**BUG-09 — Remaining amount truncated on Home budget cards** · Low
- *Steps:* Home at 360×800.
- *Expected:* "Remaining 4158.600 TND" fully visible.
- *Actual:* "Remaining 4158.600 …".
- *Fix:* the subtitle may wrap to two lines.
- *Retest:* ✅ Pass (`360x800/home_bottom.png`).

**BUG-10 — Trip title truncated by the status pill** · Low
- *Steps:* Plans → Travel at 360×800.
- *Expected:* "Hammamet & Nabeul" readable, dates on one line.
- *Actual:* "Hammamet &…", with dates wrapped.
- *Fix:* the status pill moved next to the dates (wrapping line), and the title may use two lines.
- *Retest:* ✅ Pass (`360x800/plans_travel.png`).

**BUG-11 — Empty-state button overlapped by the FAB** · Medium
- *Steps:* new account → Plans → Purchases (or Savings) at 360×800.
- *Expected:* one clear action.
- *Actual:* the empty-state "Add purchase" button sat behind the extended "Add purchase" FAB.
- *Fix:* empty states show only the message. The always-visible FAB is the single primary action.
- *Retest:* ✅ Pass (`360x800/empty_plans_purchases.png`).

Problems found in the **test code** itself (wrong expected value, nested `runAsync`, IndexedStack hidden fields, closing in-memory DBs in fake-async) were fixed in the tests. No assertion was weakened to make an app bug pass.

---

## F. Screenshots

`reports/screenshots/` has one folder per size: `360x800/`, `390x844/`, `412x915/`, `768x1024/`. Each folder holds the same 37 files:

| Group | Files |
|---|---|
| Demo data (light) | `home`, `home_bottom`, `expenses`, `expenses_transactions`, `expenses_bottom`, `expenses_filters`, `plans_purchases`, `plans_travel`, `trip_details`, `plans_savings`, `settings`, `settings_bottom` |
| Forms | `add_expense_keyboard`, `add_expense_validation` |
| Dark mode | `dark_*` (the 12 screens above) |
| Huge amounts / long text | `edge_home`, `edge_expenses`, `edge_plans_purchases`, `edge_plans_travel`, `edge_plans_savings` |
| Empty account | `empty_home`, `empty_expenses`, `empty_plans_purchases`, `empty_plans_travel`, `empty_plans_savings` |
| Sign-in | `auth_onboarding`, `auth_login` |

Screenshots are taken with an isolated test account ("Lina Haddad", fictional), so Home greets "Lina" even with demo data. In the real app, demo mode shows the demo profile "Sami Trabelsi".

---

## G. Remaining issues, limitations and blocked tests

**Open issues:** none. R-01 to R-03 were fixed in the second round (§D2).

**Still not performed**

| Check | Reason |
|---|---|
| Real Google Sign-In | Needs a Google account and the app's OAuth client registered in Google Cloud |
| Real fingerprint / face unlock | Would require enrolling a fingerprint and a screen lock on the emulator; the flow is covered with the plugin mocked |
| Backup/export share sheet, file picker, OS notifications | System UI outside the app; the underlying code is unit-tested |

## H. Final release assessment

### **READY** (pending the 3 checks above on a real phone)

**Why it's releasable:**
- All three high-severity defects affected money totals or core flows, and all are fixed with regression tests proven against the old code.
- The full suite (88 host + 17 auth flows and 12 journeys on the emulator + 4 on-device visual tours) passes, and `flutter analyze` is clean.
- No layout errors on any screen, size or theme, including extreme amounts and empty data.

**Before a store release:** run real Google Sign-In, real fingerprint unlock and a backup → restore round trip on a physical phone.
