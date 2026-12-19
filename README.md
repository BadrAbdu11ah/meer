# Meer

Meer is a marketplace that connects customers with productive, home-based
families. The initial product focus is home-prepared food. The app supports
both customer and seller roles and is Arabic-first (RTL). The backend is
built with [Serverpod](https://serverpod.dev) and the frontend is a Flutter
app.

## Features

Implemented in the current codebase:

- **Authentication** — Google sign-in and Saudi phone-number authentication
  with OTP (via the Authentica SMS provider), built on Serverpod
  authentication with JWT sessions.
- **Profiles** — customer and seller profiles (`MeerUserProfile`), including
  seller activation and delivery location.
- **Products** — product browsing and discovery with search, pagination, and
  availability toggling; seller product management (create, update, delete,
  image uploads).
- **Favorites** — customers can favorite products.
- **Cart and checkout** — cart management and order creation.
- **Orders** — customer and seller order lists, order details, and status
  transitions (accept, reject, mark ready, complete, cancel).
- **Chat** — order-based conversations between the customer and seller, with
  paginated history, unread tracking, and real-time updates over Serverpod
  Streams (`ChatStreamEvent`). Conversations for completed orders close after
  24 hours; cancelled and rejected orders close immediately.
- **Real-time order updates** — Serverpod Streams (`OrderStreamEvent`) notify
  clients of order creation and status changes.
- **Notifications** — Firebase Cloud Messaging push notifications, with
  device installation registration and a database-backed notification outbox
  dispatched by Serverpod FutureCalls.
- **File storage** — product images uploaded through Serverpod Cloud Storage
  (with a database fallback).
- **Arabic RTL interface** — the Flutter app runs in Arabic with RTL layout.

Not yet implemented (future scope): online payment gateway, maps/location-
based delivery navigation, and an integrated delivery/driver system.

## Technology Stack

- **Flutter** `^3.44.4` constraint (CI pins `3.47.6`), **Dart** `^3.12.2`
- **Serverpod** `4.0.4` (server, client, auth modules, cloud storage)
- **PostgreSQL** — via Serverpod's embedded PostgreSQL in development and
  tests, or the bundled `docker-compose.yaml` for a Dockerized database
- **Flutter BLoC** `^9.1.1` for state management
- **Freezed** `^3.2.5` for immutable models/state
- **fpdart** `^1.2.0` (`Either<Failure, T>`) for repository error handling
- **GetIt** `^9.3.0` service locator
- **Firebase Cloud Messaging** (`firebase_core` `^5.2.0`,
  `firebase_messaging` `^17.1.0`, `flutter_local_notifications` `22.3.3`)
- **Serverpod Cloud Storage** `4.0.4` for image uploads

## Repository Structure

This is a Dart workspace monorepo (see the root `pubspec.yaml`):

```text
meer/
├── meer_flutter/    # Flutter app (customer + seller UI, Arabic RTL)
├── meer_server/     # Serverpod backend (endpoints, services, models, migrations)
├── meer_client/     # Serverpod-generated client package
├── .github/workflows/ # CI: format, analyze, tests
├── pubspec.yaml     # Dart workspace definition
└── pubspec.lock     # Locked dependency versions
```

- `meer_flutter/lib/` is organized by feature under `presentation/`
  (BLoC + view), with `repository/` for data access and `core/` for shared
  services, routing, and DI.
- `meer_server/lib/src/` contains `endpoints/`, `services/`, `model/`
  (`.spy.yaml` protocol definitions), `future_calls/`, and `generated/`
  (do not edit).
- `meer_server/migrations/` holds Serverpod database migrations.
- `meer_server/web/` serves the built Flutter web app and static pages.

## Prerequisites

Required:

- **Git**
- **Flutter** `3.47.6` (the version used by CI; the project requires
  `^3.44.4`)
- **Dart SDK** `^3.12.2` (bundled with Flutter)
- **Serverpod CLI** `4.0.4` — see setup below
- **Android Studio / Android SDK** — only if you build or run the Android app

Optional / feature-dependent:

- **Docker** — only if you prefer running PostgreSQL via
  `meer_server/docker-compose.yaml` instead of the embedded instance
  (requires configuration changes, see
  [meer_server/README.md](meer_server/README.md#database)).
- **Firebase credentials** — required for push notifications.
- **Authentica credentials** — required for the phone-OTP SMS flow.
- **Google OAuth credentials** — required for Google sign-in.

## Local Setup

1. Clone the repository and enter the root:

   ```powershell
   git clone <repository-url>
   Set-Location meer
   ```

2. Install workspace dependencies (resolves all three packages at once):

   ```powershell
   flutter pub get
   ```

3. Install the Serverpod CLI `4.0.4` if it is not already available:

   ```powershell
   dart pub global activate serverpod_cli 4.0.4
   ```

   Make sure the pub-global bin directory is on your `PATH`
   (`%LOCALAPPDATA%\Pub\Cache\bin` on Windows). CI installs the same version
   with `dart install serverpod_cli@4.0.4`.

4. Verify the CLI:

   ```powershell
   serverpod --version
   ```

5. Configure local credentials. `meer_server/config/passwords.yaml` is
   git-ignored and is **not** included in a fresh clone. Obtain the required
   values through your team's approved secure channel, or configure your own
   environment-specific values — which keys are needed depends on the
   features and services you use (see
   [Credentials and Environment Configuration](#credentials-and-environment-configuration)).
   Never copy production secrets into local development.

6. Start the project (see [Running the Project](#running-the-project)):

   ```powershell
   serverpod start
   ```

## Running the Project

Run from the **repository root**:

```powershell
serverpod start
```

The Serverpod CLI locates `meer_server` automatically. It then:

- starts the API server (default port `8080`), Insights server (`8081`), and
  web server (`8082`) using `meer_server/config/development.yaml`;
- manages the development database — an embedded PostgreSQL instance
  provisioned by Serverpod (`database.dataPath` in
  `config/development.yaml`), no Docker required;
- watches for changes and runs incremental code generation plus hot reload
  for the server and Flutter app;
- launches the companion Flutter app declared under `flutter_apps:` in
  `meer_server/pubspec.yaml` (`meer`, path `../meer_flutter`,
  `auto_launch: true`, entrypoint `lib/driver.dart`).

Press `Q` in the `serverpod start` terminal to stop the server and the apps.

The Flutter entrypoint used during `serverpod start` is `lib/driver.dart`,
which enables the Flutter Driver extension with text-entry emulation off so
the app remains usable manually.

## Physical Android Device Configuration

When running on a physical Android device, `localhost` refers to the device
itself, not your development machine. The app resolves its backend URL in
this order (`meer_flutter/lib/client.dart` → `serverpod_flutter`'s
`getServerUrl`):

1. `--dart-define=SERVER_URL=...` at build/run time (highest priority):

   ```powershell
   flutter run --dart-define=SERVER_URL=https://your-server-url/
   ```

2. `assets/config.json` → `apiUrl` (the hosted Serverpod API URL currently
   configured in this repository).
3. Fallback `http://localhost:8080/`.

For a local backend on a physical device, use the machine's LAN IP (e.g.
`http://192.168.x.x:8080/`) or set up `adb reverse tcp:8080 tcp:8080` and keep
the localhost fallback. Do not commit private IPs or device identifiers.

## Credentials and Environment Configuration

Secrets live in `meer_server/config/passwords.yaml` (per-environment
sections: `shared`, `development`, `test`, `staging`, `production`) and are
injected into sessions as `SERVERPOD_PASSWORD_*` values. Known keys include:

- `database` — PostgreSQL password
- `jwtHmacSha512PrivateKey`, `jwtRefreshTokenHashPepper` — JWT token signing
- `serviceSecret`, `emailSecretHashPepper` — auth/email internals
- `googleClientSecret` — Google IdP
- `authenticaApiKey`, `authenticaUrl`, `authenticaVerifyUrl`,
  `authenticaTemplateId` — phone OTP SMS provider
- `otpRateLimitSecret` — OTP rate limiting

Rules:

- `config/passwords.yaml` and `config/firebase_service_account_key.json` are
  git-ignored and listed in `.scloudignore` — never commit them.
- `config/*.yaml` environment files are managed by Serverpod Cloud and are
  also excluded from cloud uploads.
- For Serverpod Cloud deployments, set secrets with
  `scloud password set <name> <value>`; they become `SERVERPOD_PASSWORD_*`
  session values.
- Firebase configuration for the Flutter app uses
  `meer_flutter/firebase.json`, `lib/firebase_options.dart`, and
  `android/app/google-services.json`.

Never put real passwords, API keys, private keys, or service-account JSON in
this repository or in documentation.

## Code Generation and Database Migrations

- Protocol models are defined as `.spy.yaml` files in
  `meer_server/lib/src/model/`.
- `serverpod generate` (run in `meer_server/`, or automatically by
  `serverpod start`) regenerates:
  - `meer_server/lib/src/generated/` — server-side protocol/ORM/endpoints
  - `meer_client/lib/` — the Dart client consumed by `meer_flutter`
- **Never edit generated code by hand.** Change models, endpoints, or
  `lib/server.dart`, then regenerate.
- After changing a model with a `table:`, create a migration:

  ```powershell
  Set-Location .\meer_server
  serverpod create-migration            # add --force for destructive changes
  Set-Location ..
  ```

  `serverpod start` applies pending migrations at boot. Only the
  `migration.sql` of a migration may be hand-edited (and only to avoid data
  loss); all other migration files are generated.

## Testing and Quality Checks

These mirror the GitHub Actions workflows (`.github/workflows/`):

Server tests (embedded PostgreSQL via `config/test.yaml` `database.dataPath`
— no Docker required):

```powershell
Set-Location .\meer_server
dart test
Set-Location ..
```

Flutter tests:

```powershell
Set-Location .\meer_flutter
flutter test --no-pub
Set-Location ..
```

Analysis:

```powershell
Set-Location .\meer_server
dart analyze --fatal-infos
Set-Location ..

Set-Location .\meer_flutter
flutter analyze --no-pub
Set-Location ..
```

Formatting:

```powershell
Set-Location .\meer_server
dart format --set-exit-if-changed .
Set-Location ..

Set-Location .\meer_flutter
dart format --set-exit-if-changed .
Set-Location ..
```

## Building and Deployment

Android debug APK:

```powershell
Set-Location .\meer_flutter
flutter build apk --debug
Set-Location ..
```

Release builds additionally require Android signing configuration
(`key.properties` / upload keystore), which is not part of this repository.

Server deployment uses **Serverpod Cloud** (`meer_server/scloud.yaml`,
project id `meer-app`). The verified command is:

```powershell
Set-Location .\meer_server
scloud deploy
Set-Location ..
```

Its `pre_deploy` scripts run `serverpod generate` and
`serverpod run flutter_build` (builds the Flutter web app into
`meer_server/web/app`). A `meer_server/Dockerfile` is also provided for
containerized deployments.

## CI Workflows

Three GitHub Actions workflows run on pushes and pull requests to `main`
(Flutter `3.47.6`):

- **Format** (`.github/workflows/format.yml`) — `dart format
  --set-exit-if-changed .` in `meer_server` and `meer_flutter`.
- **Analyze** (`.github/workflows/analyze.yml`) — `dart analyze
  --fatal-infos` in `meer_server`, `flutter analyze --no-pub` in
  `meer_flutter`.
- **Tests** (`.github/workflows/tests.yml`) — installs Serverpod CLI `4.0.4`,
  runs `serverpod generate`, then `dart test` in `meer_server` (with
  `SERVERPOD_PASSWORD_*` secrets) and `flutter test --no-pub` in
  `meer_flutter`.

## Current Scope and Future Work

Implemented: authentication (Google + Saudi phone OTP), profiles, product
catalog and seller management, favorites, cart/checkout, order lifecycle,
order-based chat with real-time streams, FCM notifications, image storage,
and the Arabic RTL app.

Future scope (not implemented): online payments, maps/location-based
delivery navigation, and an integrated delivery/driver system.
