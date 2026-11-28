# smart_supabase_kit

Zero-Gradle-plugin Supabase kit for Flutter — Email / OTP / Anonymous auth, PostgREST rows, starter RLS SQL, and Play-Store-compliant account deletion, all over plain `http` (EN + বাংলা):

- **No native plugin** — pure REST (`http` + `shared_preferences`): no Gradle changes, works on every platform including web and CI
- **Safe-Boot guest mode** — no `SUPABASE_URL` / anon key configured? The controller runs in offline guest mode instead of crashing (`continueOfflineAsGuest()`)
- **Auth flows** — email sign-up/sign-in, **email OTP**, anonymous sign-in; session persisted with automatic refresh via `ensureValidAccessToken()`
- **PostgREST helpers** — `upsertRows` (merge-duplicates) and `selectRows` (filters, order, limit) with typed `SupabaseApiException` errors
- **`SupabaseRlsTemplates.generateStarterSql()`** — paste-ready SQL: per-user RLS sync table, public-read leaderboard, and a `delete_own_account()` SECURITY DEFINER RPC
- **Account deletion** — `deleteMyAccount()` calls that RPC + wipes local state (Play Store requirement)
- **UI included** — `SupabaseAuthSheet`, `SupabaseAccountCard`; EN / বাংলা via `SupabaseStrings.bn()`

## Install

```yaml
dependencies:
  smart_supabase_kit:
    git:
      url: https://github.com/Keshab1997/smart_supabase_kit.git
      ref: main
```

## Quick Start

```dart
import 'package:smart_supabase_kit/smart_supabase_kit.dart';

// 1) Config from --dart-define (keys stay out of git):
final supabase = await SmartSupabaseController.create(
  config: SupabaseConfig.fromEnvironment(),
  // or: SupabaseConfig(url: 'https://xyz.supabase.co', anonKey: '...'),
);

// 2) Auth — pick a flow:
await supabase.signUpWithEmail(email: e, password: p);
await supabase.sendEmailOtp(e);              // passwordless OTP
await supabase.signInAnonymously();          // instant guest with real uid
await supabase.continueOfflineAsGuest();     // fully offline fallback

// 3) Drop-in auth UI:
SupabaseAuthSheet(controller: supabase, strings: const SupabaseStrings.bn());
SupabaseAccountCard(controller: supabase);

// 4) Data via PostgREST (RLS enforced by your policies):
await supabase.upsertRows(table: 'user_sync_records', rows: [record]);
final rows = await supabase.selectRows(
  table: 'leaderboard_scores',
  orderBy: 'score', ascending: false, limit: 20,
);

// 5) One-time backend setup — print & paste into Supabase SQL Editor:
print(SupabaseRlsTemplates.generateStarterSql());

// 6) Play Store account deletion:
await supabase.deleteMyAccount();
```

Widget tests: pass `httpClient: MockClient(...)` to `create()` — no project, no network.

## API

| Symbol | What it does |
|---|---|
| `SupabaseConfig` / `SupabaseConfig.fromEnvironment()` | url + anon key (+ `deleteAccountRpcName`), `isConfigured` check |
| `SmartSupabaseController.create({config, httpClient})` | `signUpWithEmail`, `signInWithEmail`, `sendEmailOtp`, `signInAnonymously`, `continueOfflineAsGuest`, `ensureValidAccessToken`, `signOut`, `deleteMyAccount` |
| `upsertRows({table, rows, onConflict})` / `selectRows({table, select, eqFilters, orderBy, limit})` | PostgREST data access |
| `isConfigured`, `isAuthenticated`, `isGuestMode`, `isBusy`, `lastError`, `session` | live state for UI |
| `SupabaseRlsTemplates.generateStarterSql({syncTable, leaderboardTable})` | RLS + RPC starter SQL |
| `SupabaseAuthSheet` / `SupabaseAccountCard` | Material 3 auth UI |
| `SupabaseStrings` / `.bn()` | all labels, English / বাংলা |
