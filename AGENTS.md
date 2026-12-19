# Meer — agent guide

Meer is a Flutter app (`meer_flutter/`) backed by a Serverpod 4.0.4 server
(`meer_server/`), with the generated client in `meer_client/`. The root
`pubspec.yaml` defines a Dart workspace containing all three packages — run
`flutter pub get` once from the repo root.

For full setup, commands, and feature documentation see
[`README.md`](README.md), plus the package READMEs.

## Architecture

- `meer_flutter/lib/` is feature-oriented: `presentation/<feature>/` holds
  BLoC state management (`bloc/`), logic/helpers (`logic/`), and UI
  (`screen/`, `view/`). `repository/` wraps endpoint calls and returns
  `Either<Failure, T>` (fpdart). `core/` holds routing, DI (GetIt), services,
  and constants. Freezed is used for models/state.
- `meer_server/lib/src/` has `endpoints/` (RPC), `services/` (business
  logic), `model/*.spy.yaml` (protocol), `future_calls/`, `generated/`.
- `meer_client/` is fully generated — never edit it.

## Generated code and migrations

- NEVER edit `meer_server/lib/src/generated/` or `meer_client/`. Change
  `.spy.yaml` models, endpoints, or `lib/server.dart`, then regenerate.
- The only hand-editable generated artifact is a migration's `migration.sql`
  (only to avoid data loss); keep its end schema identical to
  `definition.sql`. Prefer the MCP migration tools or CLI:
  `serverpod create-migration` (`--force` for destructive changes), applied
  automatically by `serverpod start`.

## Server lifecycle

The user starts everything with `serverpod start` from the repo root. It
finds `meer_server`, runs generation, hot reloads server and Flutter app,
applies pending migrations, and launches the companion app declared in
`meer_server/pubspec.yaml` → `serverpod: flutter_apps:` (`meer`,
`auto_launch: true`, target `lib/driver.dart`). Press `Q` to stop.

If the `serverpod` MCP server is available, prefer its tools over the CLI:
`create_migration`/`apply_migrations`/`create_repair_migration`,
`tail_server_logs`, `tail_flutter_logs`, `hot_reload`/`hot_restart`
(always hot-restart after Flutter changes that hot reload can't handle),
`spawn_flutter_app`, `get_flutter_app_dtd` (feed to the `dart` MCP for
`flutter_driver`). If MCP tools are unavailable or error because nothing is
running, use the CLI equivalents — do not stop just because MCP is missing.

CLI fallback (run in `meer_server/`): `serverpod generate`,
`serverpod create-migration`. `serverpod generate` from the repo root also
works because the CLI locates the server package.

Tests need no Docker: `config/test.yaml` sets `database.dataPath`, so
Serverpod runs an embedded PostgreSQL for tests.

## Chat and order streams

- Chat is order-based: each `OrderInfo` has one `OrderConversation`; messages
  live in `ChatMessage`. The server creates the conversation in the same
  transaction as the order.
- `ChatEndpoint` (`requireLogin`) authorizes against the order's customer
  and seller. It provides conversation list/detail, paginated messages,
  `getMessagesAfter`, `sendMessage`, `markMessagesAsRead`, and
  `watchConversation` — a `Stream<ChatStreamEvent>` emitting `message` and
  `closed` events.
- Completed orders get a `closeAt` 24 hours out plus a
  `ConversationClosureFutureCall`; cancel/reject close immediately in the
  status transaction. A recurring sweep FutureCall recovers missed closures.
- `OrderEndpoint.watchMyOrderUpdates` streams `OrderStreamEvent`s
  (`created`, `status_changed`, …) for real-time order updates.
- The Flutter chat UI exists under `presentation/chat/` and
  `presentation/conversation/` and consumes these streams.

## Notifications and background work

- FCM via `firebase_messaging`; the app registers device installations
  through `NotificationEndpoint` (`registerInstallation` /
  `unregisterInstallation`).
- Outbound notifications are written to the `notification_outbox` table and
  dispatched by the recurring `NotificationOutboxFutureCall` (scheduled in
  `lib/server.dart` after `pod.start()`, guarded by an advisory lock).
- Conversation closure uses `ConversationClosureFutureCall` (per-conversation
  `callAtTime` plus a recurring sweep). Both only run when
  `futureCall.enabled` is set in config.

## Command reference

From repo root unless noted:

| Task | Command |
| --- | --- |
| Install deps | `flutter pub get` |
| Start server + app | `serverpod start` (stop with `Q`) |
| Generate code | `cd meer_server; serverpod generate` |
| Server tests | `cd meer_server; dart test` |
| Flutter tests | `cd meer_flutter; flutter test --no-pub` |
| Server analyze | `cd meer_server; dart analyze --fatal-infos` |
| Flutter analyze | `cd meer_flutter; flutter analyze --no-pub` |
| Format check | `dart format --set-exit-if-changed .` in each package |
| Android debug APK | `cd meer_flutter; flutter build apk --debug` |

## Working rules

- Keep changes narrowly scoped; no unrelated refactors. Don't change backend
  behavior for a Flutter-only task (and vice versa).
- Preserve the BLoC + repository + `Either<Failure, T>` conventions; don't
  claim Clean Architecture everywhere.
- Only create migrations when the schema actually changes.
- After changes: run `dart analyze`/`flutter analyze` for affected packages,
  format changed files, run relevant tests, and check
  `tail_server_logs`/`tail_flutter_logs` when the server is running.
  `git diff --check` before committing; review the final diff for unrelated
  changes. Never claim tests pass or a feature works without running them.
- If asked to test the app via automation: `get_flutter_app_dtd` (serverpod
  MCP) → `connect_dart_tooling_daemon` (dart MCP) → `flutter_driver`. The app
  entrypoint `meer_flutter/lib/driver.dart` has text-entry emulation off;
  enable it only when the driver needs to type.

## Security

- NEVER commit `meer_server/config/passwords.yaml`,
  `config/firebase_service_account_key.json`, `google_client_secret.json`,
  signing keys, or any tokens/secrets — in code, docs, logs, or PRs.
- Secrets come from `passwords.yaml` locally or `SERVERPOD_PASSWORD_*`
  values on Serverpod Cloud (`scloud password set`).
- Never disable auth or authorization to make tests pass.
