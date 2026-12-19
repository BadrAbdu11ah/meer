# meer_client

Generated Dart client for the Meer Serverpod backend (`meer_server`).

**Do not edit the files in this package by hand** — they are rewritten by
`serverpod generate`. To change the API, edit the `.spy.yaml` models or
endpoints in `meer_server/lib/src/`, then regenerate:

```powershell
Set-Location .\meer_server
serverpod generate
Set-Location ..
```

This package is consumed by `meer_flutter` (workspace dependency). The
protocol definitions live in `meer_server/lib/src/model/` and
`meer_server/lib/src/endpoints/`.
