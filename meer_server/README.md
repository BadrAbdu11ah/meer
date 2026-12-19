# meer_server

The Meer Serverpod backend (version `4.0.4`). It exposes the RPC endpoints
consumed by `meer_flutter` through the generated `meer_client` package, and
serves the built Flutter web app plus static files.

## Layout

- `lib/server.dart` — server bootstrap: auth (JWT + Google IdP + phone OTP),
  static/web routes, cloud storage, FutureCall scheduling.
- `lib/src/endpoints/` — RPC endpoints (auth, products, cart, orders, chat,
  favorites, images, notifications, seller).
- `lib/src/services/` — business logic (orders, chat, OTP, FCM, outbox).
- `lib/src/model/*.spy.yaml` — protocol/data-model definitions.
- `lib/src/generated/` — generated code; **do not edit**.
- `lib/src/future_calls/` — scheduled background work.
- `config/` — per-environment YAML; secrets in `passwords.yaml` (git-ignored).
- `migrations/` — Serverpod database migrations.
- `web/` — served web content (Flutter web build output goes to `web/app`).
- `test/` — integration tests using `serverpod_test`.

## Prerequisites

- Serverpod CLI `4.0.4`: `dart pub global activate serverpod_cli 4.0.4`
  (CI uses `dart install serverpod_cli@4.0.4`).
- Dependencies installed from the repo root: `flutter pub get`.

## Running locally

From the **repository root**:

```powershell
serverpod start
```

The CLI finds this package automatically. It generates code, applies
migrations, watches for changes (incremental generation + hot reload), and
launches the Flutter companion app. Press `Q` to stop.

Configuration: `config/development.yaml` (API `8080`, Insights `8081`, web
`8082`). Secrets come from `config/passwords.yaml` — never commit it.

### Database

`config/development.yaml` and `config/test.yaml` set `database.dataPath`, so
Serverpod runs an **embedded PostgreSQL** managed by the framework — this is
the default for local development and for `dart test`, and requires no
Docker.

Starting `docker-compose.yaml` alone does **not** switch the project to the
Docker PostgreSQL instance. To use it instead, remove `dataPath` from
`config/development.yaml`, point `database.host`/`port`/`name`/`user` at the
Compose service, provide matching credentials in `config/passwords.yaml`,
and then run `docker compose up` from `meer_server/`.

## Code generation and migrations

```powershell
Set-Location .\meer_server
serverpod generate
serverpod create-migration   # --force for destructive changes
Set-Location ..
```

Generation rewrites `lib/src/generated/` and `meer_client/`. Never edit
generated files; change `.spy.yaml` models, endpoints, or `server.dart`, then
regenerate. Pending migrations are applied automatically at server start.

## Tests and analysis

```powershell
Set-Location .\meer_server
dart test                  # embedded PostgreSQL, no Docker required
dart analyze --fatal-infos
dart format --set-exit-if-changed .
Set-Location ..
```

## Future Calls / background processing

`lib/server.dart` schedules recurring FutureCalls after `pod.start()` when
`futureCall.enabled` is set: the notification-outbox dispatcher and the
conversation-closure sweeper, each guarded by a PostgreSQL advisory lock.

## Deployment

Serverpod Cloud (`scloud.yaml`, project `meer-app`):

```powershell
Set-Location .\meer_server
scloud deploy
Set-Location ..
```

`pre_deploy` runs `serverpod generate` and `serverpod run flutter_build`.
A `Dockerfile` is also provided for containerized deployments. Set cloud
secrets with `scloud password set <name> <value>` — never commit them.
