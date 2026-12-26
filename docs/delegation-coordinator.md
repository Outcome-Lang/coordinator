# Delegation Coordinator (`olcoord`)

`olcoord` is Outcome Lang's verified delegation authority coordinator. It lets
multiple `ol` programs, tools, or agents share constrained capability grants,
nested budgets, use limits, and instant cascading revocation through a single
durable authority.

Its entire security core—credential authentication, grant chain validation,
permission narrowing, shared-ancestor quota accounting, idempotency, wire
protocol decoding, JSON encoding, and journal replay—is written and proved in
Rocq and extracted to OCaml (`delegation/delegation_core.ml`).

> **Scope at a glance**
> - **One serial authority** backed by a single exclusively-locked SQLite
>   journal (not an active-active or distributed consensus service).
> - **Loopback-only listener** (`127.0.0.1` or `::1`), with optional native
>   TLS 1.2/1.3 (`--tls-cert` / `--tls-key`).
> - **Committed ledger entries *are* the protected effect.** Reserving holds
>   budget against every ancestor; committing rechecks current authority and
>   permanently transitions the entry to `committed`. `olcoord` does not claim
>   exactly-once execution of arbitrary unproved external callbacks.

---

## Core Concepts

```text
  operator genesis.json
  (credentials + edges + roots)
              │
              ▼
         ┌─────────┐    POST /v1/exchange (or /oauth/token)
  owner ─┤ olcoord ├──────────────────────────► narrowed child grants
         └────┬────┘                            (client-a, client-b, ...)
              │
              ├── POST /v1/reserve   (holds budget & 1 use on every ancestor)
              ├── POST /v1/status    (inspect pending / committed / released)
              ├── POST /v1/commit    (rechecks entire chain -> durable receipt)
              ├── POST /v1/release   (frees pending budget on every ancestor)
              └── POST /v1/revoke    (blocks subtree & releases pending holds)
```

- **Principals & credentials**: Execution identities (`owner`, `client-a`,
  `client-b`, …) provisioned in `genesis.json`. Every request authenticates with
  an exact `Authorization` header value (`Bearer ...` or `Basic ...`).
- **Delegation graph (`edges`)**: Mandatory operator policy listing allowed
  `from -> to` delegation hops. Registering a principal does *not* permit
  delegating to it unless an explicit edge allows the hop.
- **Grants & attenuation**: Each grant binds a `subject`, `tenant`, `actor`,
  `audience`, `scope`, `resource`, `expires_at` (Unix seconds, exclusive),
  `depth`, `budget`, and `uses`. Every child grant must:
  - preserve the parent's `subject` and `tenant`,
  - be issued by the parent's authenticated `actor` along an allowed edge,
  - request exact subsets of the parent's `audience`, `scope`, and `resource`,
  - narrow `expires_at <= parent.expires_at` (with `now < expires_at`),
    `budget <= parent.budget`, and `uses <= parent.uses`, and
  - strictly decrease `depth < parent.depth` (with `0 <= depth`; a grant at
    `depth == 0` cannot delegate further).
- **Shared ancestor quotas (reserve → commit / release)**:
  - `POST /v1/reserve` reserves `amount` budget and `1` use against **every
    grant on its ancestor chain** up to the root. Sibling delegates contend on
    the same ancestor limits.
  - `POST /v1/commit` re-verifies that the entire chain is still live and
    unrevoked, then permanently marks the reservation `committed` and returns a
    durable `receipt`.
  - `POST /v1/release` transitions a `pending` reservation to `released`,
    immediately returning its budget and use count to every ancestor. A
    `committed` reservation can never be released.
- **Instant cascading revocation**:
  - `POST /v1/revoke` revokes a grant, blocking all future reserves, commits, and
    child exchanges anywhere beneath it, and **immediately releasing every
    `pending` reservation** under that grant so a revoked delegate cannot keep
    holding ancestor budget. Already `committed` receipts stay valid.
  - A child grant may be revoked by its `actor` or its delegating `grantor`. A
    root grant may be revoked **only by its `actor`** (a root's `grantor` is its
    `subject` label, not a provisioned principal).

---

## Quickstart

This walkthrough starts `olcoord` locally, delegates a narrowed grant from
`owner` to `worker`, reserves and commits budget, and revokes the root grant.

### 1. Create `genesis.json`

Generate strong random values for credentials and root grant IDs (for example
`openssl rand -hex 24` for each), and set `expires_at` to a future Unix
timestamp in seconds. `olcoord` refuses to start with the placeholders below:

```json
{
  "credentials": [
    {"secret": "Bearer REPLACE_WITH_RANDOM_OWNER_SECRET", "principal": "owner"},
    {"secret": "Bearer REPLACE_WITH_RANDOM_WORKER_SECRET", "principal": "worker"}
  ],
  "edges": [
    {"from": "owner", "to": "worker"}
  ],
  "roots": [
    {
      "id": "REPLACE_WITH_RANDOM_ROOT_REFERENCE",
      "subject": "alice",
      "tenant": "tenant-a",
      "actor": "owner",
      "audience": "coordinator",
      "scope": "append",
      "resource": "urn:outcome:resource:ledger",
      "expires_at": 4102444800,
      "depth": 2,
      "budget": 100,
      "uses": 10
    }
  ]
}
```

### 2. Validate `genesis.json`

Check your configuration through the verified initializer before creating a
database or opening a socket:

```sh
olcoord --check --config genesis.json
```

Expected output:

```text
genesis accepted by the verified initializer
```

### 3. Start `olcoord`

Run on loopback HTTP (default `127.0.0.1:8790`):

```sh
olcoord --config genesis.json --db authority.sqlite --bind 127.0.0.1 --port 8790
```

Or bind IPv6 loopback with native TLS 1.2/1.3:

```sh
olcoord --config genesis.json --db authority.sqlite \
  --bind ::1 --port 8790 \
  --tls-cert cert.pem --tls-key key.pem
```

The steps below use the plain HTTP address.

### 4. Delegate a narrowed child grant (`owner` → `worker`)

```sh
curl -sS -X POST http://127.0.0.1:8790/v1/exchange \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer REPLACE_WITH_RANDOM_OWNER_SECRET' \
  -d '{
    "request_id": "issue-worker-1",
    "subject_token": "REPLACE_WITH_RANDOM_ROOT_REFERENCE",
    "target_client": "worker",
    "audience": "coordinator",
    "scope": "append",
    "resource": "urn:outcome:resource:ledger",
    "expires_at": 4102444000,
    "depth": 0,
    "budget": 25,
    "uses": 5
  }'
```

Response (`200 OK`):

```json
{
  "ok": true,
  "status": "issued",
  "reservation": "",
  "receipt": "",
  "access_token": "<opaque-child-grant-ref>",
  "expires_in": 2300000000,
  "issued_token_type": "urn:outcome:token-type:delegation",
  "token_type": "N_A"
}
```

Save `access_token` as `CHILD_GRANT`. Because `depth` is `0`, `worker` can use
this grant to reserve and commit, but cannot sub-delegate it further.

### 5. Reserve, inspect, and commit (`worker`)

Reserve `10` units of budget (passing the grant in `X-Outcome-Grant` and
authenticating as `worker` in `Authorization`):

```sh
curl -sS -X POST http://127.0.0.1:8790/v1/reserve \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer REPLACE_WITH_RANDOM_WORKER_SECRET' \
  -H "X-Outcome-Grant: $CHILD_GRANT" \
  -d '{
    "request_id": "res-1",
    "audience": "coordinator",
    "scope": "append",
    "resource": "urn:outcome:resource:ledger",
    "amount": 10
  }'
```

Response (`200 OK`):

```json
{
  "ok": true,
  "status": "pending",
  "reservation": "<reservation-id>",
  "receipt": "",
  "access_token": "",
  "expires_in": 0,
  "issued_token_type": "urn:outcome:token-type:delegation",
  "token_type": "N_A"
}
```

Commit the reservation (use a fresh `request_id`):

```sh
curl -sS -X POST http://127.0.0.1:8790/v1/commit \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer REPLACE_WITH_RANDOM_WORKER_SECRET' \
  -d "{
    \"request_id\": \"commit-1\",
    \"reservation\": \"$RESERVATION_ID\"
  }"
```

Response (`200 OK`):

```json
{
  "ok": true,
  "status": "committed",
  "reservation": "<reservation-id>",
  "receipt": "<reservation-id>",
  "access_token": "",
  "expires_in": 0,
  "issued_token_type": "urn:outcome:token-type:delegation",
  "token_type": "N_A"
}
```

To release a *pending* reservation without committing (returning its budget to
the child grant and all ancestors), call `POST /v1/release` with the same body
shape and a fresh `request_id`. To inspect current phase, call `POST /v1/status`
with a fresh `request_id`.

### 6. Revoke a grant (`owner`)

```sh
curl -sS -X POST http://127.0.0.1:8790/v1/revoke \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer REPLACE_WITH_RANDOM_OWNER_SECRET' \
  -d "{
    \"request_id\": \"revoke-worker-1\",
    \"token\": \"$CHILD_GRANT\"
  }"
```

Any pending reservations under `$CHILD_GRANT` are released immediately and
future reserves or commits using it return `403` (`invalid_grant`). Retrying
`"commit-1"` with its original payload still replays the already-committed
receipt.

---

## Connecting Sandboxed OL Programs

In a multi-service OL deployment, **OL programs never see credentials or grant
tokens as OL values**. Instead, a host launcher exchanges narrowed child grants
for each service and injects `COORDINATOR_AUTH` and `COORDINATOR_GRANT` as
host-owned environment secrets into `ol`'s net port (`to net`).

From [`examples/delegation/client_a.ol`](../examples/delegation/client_a.ol):

```ol
to net reserve(request_id: str, audience = "coordinator", scope = "append",
               resource = "urn:outcome:resource:ledger", amount = 1)
  post "http://127.0.0.1:8799/v1/reserve"
  header "Authorization" = secret COORDINATOR_AUTH
  header "X-Outcome-Grant" = secret COORDINATOR_GRANT
  request_id from form.value[key = "request_id"]
  when ...
  reply json(ok: bool, status: str, reservation: str, receipt: str).

to net commit(request_id: str, reservation: str)
  post "http://127.0.0.1:8799/v1/commit"
  header "Authorization" = secret COORDINATOR_AUTH
  request_id from reserve_data.request_id, "commit:"
  reservation from reserve_data.reservation
  when ...
  reply json(ok: bool, status: str, receipt: str).
```

When launching the sandboxed OL program, bind each secret exclusively to the
coordinator's `HOST:PORT` using `--secret NAME=HOST` and pass the secret values
via environment variables:

```sh
COORDINATOR_AUTH="Bearer $WORKER_SECRET" \
COORDINATOR_GRANT="$CHILD_GRANT" \
OL_NET_ALLOW_PRIVATE=1 \
OL_NET_ALLOW_HTTP_SECRETS=1 \
ol run client_a.ol --sandbox --bind 127.0.0.1 --port 8081 \
  --secret COORDINATOR_AUTH=127.0.0.1:8799 \
  --secret COORDINATOR_GRANT=127.0.0.1:8799
```

The example's source names port 8799 and the quickstart above serves on 8790:
start `olcoord` with `--port 8799`, or change the two URLs in the program (they
are part of its checked contract), so that the URL and `--secret` agree.

Notes on the sandbox's egress guards (outcome-lang's `runtime/ports/olnet.py`):
- **`OL_NET_ALLOW_PRIVATE=1`** is required whenever a sandboxed OL program
  calls loopback `olcoord` (sandbox mode blocks private/loopback addresses by
  default to prevent SSRF). In the pinned outcome-lang it lifts that check for
  *every* private address, not only the coordinator's: set it for that one
  process, and only for a program whose `to net` addresses you have read.
- **HTTPS vs. local HTTP**: sandbox mode refuses sending secrets over plain
  `http://` unless `OL_NET_ALLOW_HTTP_SECRETS=1` is set. For production local
  deployments without `OL_NET_ALLOW_HTTP_SECRETS=1`, start `olcoord` with
  `--tls-cert` and `--tls-key` and point `to net` at `https://127.0.0.1:...`.
- **Host isolation**: a reservation ID observed by an OL program is not a bearer
  capability—even if leaked, another principal cannot commit, release, or query
  it because `olcoord` checks the authenticated `Authorization` owner and
  rechecks the grant chain at commit time.

To run the full two-program demo (where `client_a.ol` and `client_b.ol` share a
two-unit ancestor budget and a third reservation is denied), see
[`examples/delegation/README.md`](../examples/delegation/README.md) or run:

```sh
python3 examples/delegation/demo.py "$(which olcoord)" "$(which ol)"
```

---

## Genesis Configuration Reference

Genesis JSON is decoded and strictly validated inside the extracted Rocq
protocol (`decode_config` / `coord_init`). Only the three top-level keys
`credentials`, `edges`, and `roots` are permitted; extra keys or invalid UTF-8
are rejected.

| Section | Fields | Validation rules |
| --- | --- | --- |
| `credentials[]` | `secret` (str), `principal` (str) | Non-empty strings; both `secret` and `principal` must be unique across all entries. `secret` is the **entire** `Authorization` header value, scheme included (e.g. `"Bearer ..."` or `"Basic ..."`). `olcoord` itself also refuses a secret that is a placeholder, has under 16 characters after the scheme, or has fewer than 6 different ones, unless `--allow-weak-secrets` is given. |
| `edges[]` | `from` (str), `to` (str) | Both `from` and `to` must match a declared `principal` in `credentials`. |
| `roots[]` | `id` (str), `subject` (str), `tenant` (str), `actor` (str), `audience` (str), `scope` (str), `resource` (str), `expires_at` (int), `depth` (int), `budget` (int), `uses` (int) | Unique non-empty `id`; non-empty `subject` and `tenant`; `actor` must match a declared `principal`; `expires_at` strictly greater than initialization time (`now < expires_at`, Unix seconds, exclusive); `depth >= 0`, `budget >= 0`, `uses >= 0`. |

### Permission & numeric profile

- **Exact byte equality**: `audience`, `scope`, and `resource` match by exact
  string equality—there are no wildcards, prefixes, or scope hierarchies.
- **Identifier syntax**:
  - `audience` and `scope`: non-empty ASCII strings containing only
    `A-Z`, `a-z`, `0-9`, `-`, `_`, `.`.
  - `resource`: must start with `urn:outcome:resource:` followed by one or more
    characters from the same safe ASCII set (e.g. `urn:outcome:resource:ledger`).
  - The initial wire profile carries one `audience`, one `scope`, and one
    `resource` per grant; the formal kernel supports permission lists.
- **Exact integers**: all timestamps, depths, budgets, amounts, and use limits
  are exact integers (`Z` / Zarith) of at most **64 digits**; longer ones are
  refused before they are read (`protocol_integers_bounded`). Floating-point
  numbers (such as `1.0`) are rejected.
- **Immutable per journal**: the exact genesis bytes are stored in SQLite on
  first startup (`coord_config`) and verified byte-for-byte on every restart.
  Online policy edits, key rotation, and schema migration are not implemented in
  v0.1.0.
- **Principal vs. human identity**: credentials identify provisioned execution
  principals, not end users submitting HTTP forms to an OL app. Use separate
  credentials and process contexts when tenants or grants must be isolated, and
  do not give those processes an uncoordinated side channel to the protected
  resource.

---

## HTTP API & Wire Protocol Reference

### Request framing & security rules

- **Method**: `POST` only on all endpoints.
- **Authentication**: exactly one `Authorization` header whose full value matches
  a configured credential (`Bearer ...`, `Basic ...`, etc.). It is checked
  first: without a configured credential nothing else of the request is decoded
  (`protocol_unknown_client_ignored`).
- **Framing**:
  - Exactly one `Content-Length` header whose value is the canonical decimal
    byte length of the body (`Transfer-Encoding` is always rejected).
  - One bounded request per TCP connection (`Connection: close`).
  - Maximum request size: **80 KiB** (`81920` bytes); oversized requests return
    `413`.
  - Timeouts & concurrency: **10 s** read timeout, **5 s** send timeout, at most
    **64** concurrent multiplexed connections. Slow or stalled clients do not
    block other callers: when all 64 are taken, a new connection replaces the
    one that has waited longest. A client whose connection is closed without an
    answer retries with the same `request_id`.
- **Strict parsing**: duplicate `Authorization`, `X-Outcome-Grant`,
  `Content-Type`, or `Content-Length` headers, extra or duplicate JSON keys,
  invalid UTF-8, or malformed percent-encoding on `/oauth/token` are all
  rejected with `400`.
- **Reference cap**: client-chosen references (`request_id`, `subject_token`,
  `target_client`, `reservation`, `token`) are capped at **256 bytes**
  (`protocol_refs_bounded`).

### Endpoints

| Endpoint | `Content-Type` | Required Headers | Request Fields |
| --- | --- | --- | --- |
| `POST /v1/exchange` | `application/json` | `Authorization` | `request_id`, `subject_token`, `target_client`, `audience`, `scope`, `resource`, `expires_at` (int), `depth` (int), `budget` (int), `uses` (int) |
| `POST /oauth/token` | `application/x-www-form-urlencoded` | `Authorization` | Narrow RFC 8693 profile (see below) |
| `POST /v1/reserve` | `application/json` | `Authorization`, `X-Outcome-Grant` | `request_id`, `audience`, `scope`, `resource`, `amount` (int, `>= 0`) |
| `POST /v1/commit` | `application/json` | `Authorization` | `request_id`, `reservation` |
| `POST /v1/release` | `application/json` | `Authorization` | `request_id`, `reservation` |
| `POST /v1/status` | `application/json` | `Authorization` | `request_id`, `reservation` |
| `POST /v1/revoke` | `application/json` | `Authorization` | `request_id`, `token` |

### Narrow RFC 8693 profile (`POST /oauth/token`)

`POST /oauth/token` follows [RFC 8693](https://www.rfc-editor.org/rfc/rfc8693.html)
(sections 2.1, 2.2, and 4.1) with a deliberately narrow, private token profile:

- **Standard parameters (all required except `requested_token_type`)**:
  - `grant_type=urn:ietf:params:oauth:grant-type:token-exchange`
  - `subject_token_type=urn:outcome:token-type:delegation` (private, unregistered URI)
  - `requested_token_type=urn:outcome:token-type:delegation` (optional; if supplied, must match)
  - `subject_token`, `audience`, `scope`, `resource`
- **Deployment extension parameters (all required)**:
  - `outcome_request_id`, `outcome_target_client`, `outcome_expires_at`,
    `outcome_depth`, `outcome_budget`, `outcome_uses`
- **Unsupported parameters**: `actor_token`, caller-supplied `act`, and any
  unlisted parameter are rejected with `400`. Authentication establishes the
  grantor; `olcoord` reconstructs ancestry strictly from its own grant records.
- **Issued token semantics**: `access_token` is an opaque grant reference bound
  to the named recipient's separate client credential (`issued_token_type` is
  `urn:outcome:token-type:delegation` and `token_type` is `"N_A"`). It is **not**
  a Bearer access token, JWT, mTLS token, or DPoP implementation.

Example form-encoded request:

```sh
curl -sS -X POST http://127.0.0.1:8790/oauth/token \
  -H 'Content-Type: application/x-www-form-urlencoded' \
  -H 'Authorization: Bearer REPLACE_WITH_RANDOM_OWNER_SECRET' \
  --data-urlencode 'grant_type=urn:ietf:params:oauth:grant-type:token-exchange' \
  --data-urlencode 'subject_token_type=urn:outcome:token-type:delegation' \
  --data-urlencode 'subject_token=REPLACE_WITH_RANDOM_ROOT_REFERENCE' \
  --data-urlencode 'audience=coordinator' \
  --data-urlencode 'scope=append' \
  --data-urlencode 'resource=urn:outcome:resource:ledger' \
  --data-urlencode 'outcome_request_id=oauth-issue-1' \
  --data-urlencode 'outcome_target_client=worker' \
  --data-urlencode 'outcome_expires_at=4102444000' \
  --data-urlencode 'outcome_depth=0' \
  --data-urlencode 'outcome_budget=25' \
  --data-urlencode 'outcome_uses=5'
```

### Response envelope & status codes

Every protocol response includes `Content-Type: application/json`,
`Cache-Control: no-store`, and `Pragma: no-cache`. Every `401` response also
includes `WWW-Authenticate: Bearer realm="ol-coordinator"`.

Standard JSON response fields on `/v1/*` (and `200` on `/oauth/token`):

| Field | Type | Meaning |
| --- | --- | --- |
| `ok` | `bool` | `true` on success, `false` on denial |
| `status` | `str` | Operation outcome (`issued`, `pending`, `committed`, `released`, `revoked`) or error code |
| `reservation` | `str` | Reservation ID (populated on `reserve`, `commit`, `release`, `status`) |
| `receipt` | `str` | Durable receipt ID (populated when `status == "committed"`, otherwise `""`) |
| `access_token` | `str` | Issued child grant reference (populated on `exchange` / `/oauth/token`, otherwise `""`) |
| `expires_in` | `int` | Remaining lifetime in seconds at issuance (`expires_at - now`, `0` on non-exchange replies) |
| `issued_token_type` | `str` | Always `"urn:outcome:token-type:delegation"` |
| `token_type` | `str` | Always `"N_A"` |

HTTP status & error codes:

| HTTP Status | `status` / `error` value | When it occurs |
| --- | --- | --- |
| `200` | `issued`, `pending`, `committed`, `released`, `revoked` | Command succeeded (or replayed an exact previous success). |
| `400` | `invalid_request` (or RFC 6749 `{"error":"..."}` on `/oauth/token`) | Malformed JSON/form, extra/duplicate fields or headers, bad `Content-Length`, `Transfer-Encoding`, reference > 256 bytes, integer > 64 digits, invalid UTF-8, or non-`POST`, from a client whose credential is configured (or with duplicate `Authorization` headers). On `/oauth/token`, authority errors also return `400` with `{"error": "invalid_grant" \| "invalid_target" \| "invalid_request"}` per RFC 6749 §5.2. Host framing errors return `{"ok":false,"error":"..."}`. |
| `401` | `invalid_client` | Missing or unrecognized `Authorization` header, whatever else the request holds (includes `WWW-Authenticate` challenge). |
| `403` | `invalid_grant` | Unknown, expired, revoked, wrong-actor, non-narrowing, or unauthorized grant (also used uniformly when revoking an unknown or unauthorized grant so grants cannot be probed). |
| `403` | `invalid_target` | Requested `audience` or `resource` is outside the parent grant on `/v1/exchange` (`400` `{"error":"invalid_target"}` on `/oauth/token`). Reported **only** to the parent grant's authenticated actor after all other checks pass. |
| `403` | `quota_or_state_conflict` | Requested reservation exceeds remaining `budget` or `uses` on the grant or any ancestor. |
| `403` | `invalid_reservation` | Unknown reservation ID **or** a reservation owned by another principal (uniform error to prevent reference probing). |
| `403` | `already_released` | Attempted to `commit` a reservation that was already released (explicitly or by revocation). |
| `403` | `already_committed` | Attempted to `release` a reservation that is already committed. |
| `409` | `idempotency_conflict` | `request_id` was previously succeeded by this principal with a *different* command or arguments. |
| `413` | `{"ok":false,"error":"the request is too large"}` | Request exceeds the 80 KiB host limit. |
| `503` | plain text message | Wall clock jumped forward past `--max-clock-step`; nothing persisted. |

### Idempotency & retry semantics

- **Receipt key**: idempotency is keyed by `(authenticated_principal, request_id)`.
  Use a fresh `request_id` for every distinct operation.
- **What is recorded**: a success that changes the authority's state (an
  exchange, a reserve, and the commit, release or revocation that took effect).
  A `status` query, and a commit, release or revocation of what is already
  committed, released or revoked, changes nothing: it is answered from the
  current state, is not journaled, and does not use up its `request_id`
  (`coord_unrecorded_no_change`).
- **Exact retry of a recorded success**: replays the original recorded response
  without modifying authority state.
  - Re-sending a `commit` request with the same `request_id` returns the
    committed receipt even if the grant was later revoked; it never creates a
    second effect.
  - Re-sending an `exchange` request replays the recorded issuance including its
    original `expires_in`; it does **not** renew the grant or extend its stored
    absolute `expires_at`. Treat it as a historical receipt.
- **Changed payload with an existing `request_id`**: rejected with `409`
  (`idempotency_conflict`).
- **Denials are never journaled**: a denied request records no receipt and
  changes no state. Retrying a budget-denied `reserve` with the same
  `request_id` re-evaluates it and succeeds once budget is released.

---

## CLI Flags & Operations

### Command-line flags

```sh
olcoord --config FILE.json --db FILE.sqlite [OPTIONS]
olcoord --check --config FILE.json
```

| Flag | Default | Description |
| --- | --- | --- |
| `--config FILE` | *(required)* | Path to operator `genesis.json`. |
| `--db FILE` | *(required to serve)* | Path to SQLite durable journal file (created on first start). |
| `--bind HOST` | `127.0.0.1` | Loopback bind address (`127.0.0.1` or `::1`). Non-loopback addresses are refused at startup. |
| `--port PORT` | `8790` | TCP listen port (`1`–`65535`). |
| `--tls-cert FILE` | *(none)* | PEM certificate chain for native TLS 1.2/1.3 (HTTPS). Must be paired with `--tls-key`. |
| `--tls-key FILE` | *(none)* | PEM private key matching `--tls-cert`. |
| `--max-clock-step SECS` | `300` | Maximum allowed forward wall-clock jump (seconds) beyond elapsed boot time before refusing requests (`503`). Pass `0` to disable. |
| `--accept-clock` | `false` | Allow startup after a same-boot forward wall-clock jump exceeding `--max-clock-step` since the last persisted write. |
| `--allow-weak-secrets` | `false` | Start although a client's secret can be guessed or is a placeholder. For demonstrations, and for a journal whose genesis (which cannot change) already has such a secret. |
| `--check` | `false` | Validate `--config` through the verified initializer, check its secrets, and exit without opening a DB or socket. |
| `--version`, `-V` | — | Print `olcoord <version>` and exit. |
| `--help`, `-h` | — | Print usage summary and exit. |

Environment variables: with `--tls-cert` / `--tls-key`, `OL_LIBSSL` names the
OpenSSL 3 library to use instead of the system's (`libssl.so.3`,
`libssl.3.dylib`), and `OL_LIBCRYPTO` its libcrypto. Windows has no system
OpenSSL: set `OL_LIBSSL` there to the full path of `libssl-3-x64.dll` (the
libcrypto beside it is used), unless Git for Windows or MSYS2 has one at its
usual place. `olcoord` does not look for it on `PATH`.

### Durability, SQLite locking, and backups

- `olcoord` opens `--db` with `PRAGMA journal_mode=DELETE`,
  `PRAGMA synchronous=FULL`, `PRAGMA foreign_keys=ON`, and
  `PRAGMA locking_mode=EXCLUSIVE` (`ol_meta`, `coord_events`, `coord_headers`).
- Exclusive locking guarantees a single coordinator process owns the database at
  a time. On Unix systems, `olcoord` sets `umask 0o077` so newly created journal
  files are readable only by their owner.
- **Persist-before-publish**: every fresh authenticated success commits its
  SQLite transaction before updating in-memory state or writing the HTTP reply.
  On any storage error, `olcoord` exits without sending a success reply;
  restarting replays the committed prefix.
- **Growth**: the journal grows only with operations that change the authority's
  state, and an event keeps the request's body and the headers that decide it
  (`Authorization`, `Content-Type`, `Content-Length`, and `X-Outcome-Grant` on
  `/v1/reserve`), no others. A principal that may delegate or reserve can still
  grow it by doing so again and again (reserve and release, for instance);
  there is no compaction, so watch the file's size and revoke what misbehaves.
- **Backups**: stop `olcoord` cleanly before copying the SQLite file. Because
  the journal stores genesis credentials, headers, and grant material, treat the
  database file and its backups as secrets.

### Graceful shutdown

Sending `SIGINT`, `SIGTERM`, or Windows `Ctrl+C`/`Ctrl+Break` stops accepting
new connections, drains queued replies (up to 2 seconds), closes all sockets and
SQLite cleanly, prints `olcoord stopped cleanly`, and exits with status `0`.

### Clock-jump protection

Because the journal clock is strictly monotonic (preventing a backward host
clock from resurrecting expired grants), serving a single request during a bogus
forward wall-clock jump would advance the journal clock and permanently expire
every active grant. `olcoord` guards against this using the OS monotonic boot
clock (`CLOCK_BOOTTIME` on Linux, `mach_continuous_time` on macOS,
`GetTickCount64` on Windows):

- **While running**: if wall time moves more than `--max-clock-step` seconds
  (default `300`) further ahead than the boot clock has elapsed since the last
  served request, `olcoord` returns `503` and persists nothing until the wall
  clock returns.
- **Across restarts**: each write saves a clock anchor (`coord_clock_anchor`:
  boot ID, wall time, boot uptime). On restart within the same boot (Linux
  `/proc/sys/kernel/random/boot_id` or macOS `kern.bootsessionuuid`), a forward
  jump beyond `--max-clock-step` refuses startup until you fix the system clock
  or explicitly pass `--accept-clock`.
- **After a reboot or on Windows**: a reboot resets the boot clock (and Windows
  does not provide a matching boot session ID), so `olcoord` logs a notice to
  stderr and skips the restart comparison, while continuing to enforce the live
  running jump check. If no boot clock is available at all, `olcoord` fails
  closed unless `--max-clock-step 0` is explicitly passed.

---

## Verifying Proofs, Extraction, and Runtime Tests

The repository includes an end-to-end verification script that rebuilds the
Rocq proofs, checks that the committed extraction
(`delegation/delegation_core.ml{,i}`) is byte-identical to a fresh
extraction, audits all **80** public theorems in
[`extraction/DelegationAssumptions.v`](../extraction/DelegationAssumptions.v)
for `Closed under the global context` (zero axioms, zero `Admitted`), and runs
both OCaml unit tests and the real HTTP/HTTPS/restart/sandboxed-OL integration
suite. CI (`.github/workflows/check.yml`) runs the same script:

```sh
# Everything (Rocq 9.0, OCaml 5 with dune, Python 3, openssl):
bash scripts/verify-delegation.sh

# The proofs, extraction and audit only:
bash scripts/verify-delegation.sh --proofs

# Unit tests and HTTP/HTTPS/OL checks only (no Rocq needed):
bash scripts/verify-delegation.sh --runtime-only
```

It builds against the outcome-lang commit in `outcome-lang.pin`, which
`tools/outcome-lang.sh` puts at `./outcome-lang` (`OUTCOME_LANG=DIR` takes it
from a clone). When Rocq and OCaml 5 are in different opam switches, name them
with `OL_ROCQ_SWITCH` and `OL_SWITCH`. To run the runtime tests by hand:

```sh
tools/build.sh
tools/build.sh test
python3 tests/delegation_http_checks.py \
  _build/default/coordinator/olcoord.exe \
  _build/default/outcome-lang/runtime/bin/ol.exe
```

---

## Formal Guarantees & Proof Locations

The delegation proofs live in five Rocq modules:
[`theories/Delegation.v`](../theories/Delegation.v),
[`theories/Coordination.v`](../theories/Coordination.v),
[`theories/CoordinationImpl.v`](../theories/CoordinationImpl.v),
[`theories/DelegationProtocol.v`](../theories/DelegationProtocol.v), and
[`theories/DelegationJournal.v`](../theories/DelegationJournal.v).

`Coordination.v` defines the list-based specification; `CoordinationImpl.v`
implements the deployed indexed engine using AVL maps for grants, revocations,
reservations, per-grant budget/use totals, dependent reservations, and
`(principal, request_id)` receipts. `impl_apply_refines` and
`protocol_apply_impl_refines` prove that every raw wire request yields the exact
specification successor state and reply bytes, in `O(log n)` time per request
(times delegation depth; revocation also traverses reservations charged under
the revoked grant) and `O(n log n)` total journal replay time.

Do not edit `delegation/delegation_core.ml` by hand; regenerate it from
[`extraction/ExtractDelegation.v`](../extraction/ExtractDelegation.v).

| Behavior | Executable definitions and principal proof |
| --- | --- |
| Children preserve subject/tenant, narrow exact permissions and expiry, and decrease depth | `Delegation.v`: `check_edge`, `chain_ancestor_restricts` |
| Every ancestor is live and unrevoked | `check_chain_spec`, `revoked_ancestor_rejected`, `expired_ancestor_rejected` |
| A grant can be used only by its authenticated actor | `eligible_spec`, `coord_success_authenticated` |
| Only operator-approved delegation hops are accepted | `coord_issue_uses_allowed_edge`, `coord_apply_edges_immutable` |
| Reachable grants originate at validated configured roots | `coord_init_provenance`, `coord_replay_provenance` |
| Siblings charge the same ancestor budget and use allowance | `coord_step_valid`, `coord_apply_preserves`, `coord_reserve_fits_every_ancestor` |
| Revoking a grant releases pending reservations under it, never a committed effect | `coord_revoke_releases_dependents` |
| Only a root's actor can revoke it (its grantor is a subject name, not a principal) | `coord_revoke_authorized`, `coord_root_revoked_by_actor` |
| A reservation cannot commit after its authority expires or an ancestor is revoked | `coord_commit_pending_authorized` |
| Exact retries do not change authority state; changed payloads conflict | `coord_retry_exact`, `coord_retry_conflict` |
| Committed effects have unique IDs; a denial changes no state at all | `coord_effects_once`, `coord_apply_failure_no_change` |
| Wire credentials are unambiguous and forwarded exactly to the verified authenticator | `protocol_auth_exact`, `duplicate_header_denied` |
| Wire results and errors round-trip through the verified JSON implementation | `protocol_reply_roundtrip`, `oauth_error_roundtrip` |
| Restart replay reconstructs the same state and response sequence | `journal_prepare_replays`, `journal_accept_exact`, `journal_replay_append` |
| A backward host clock cannot lower the authority's persisted time | `journal_time_monotone`, `journal_raise_related` |
| Only fresh authenticated successes that change the state are journaled; replaying the journal rebuilds live state | `journal_handle_changes`, `coord_unrecorded_no_change`, `journal_handle_unrecorded`, `journal_handle_replays`, `protocol_apply_unchanged` |
| The journal keeps only the headers that decide a request, and they decide it alike | `protocol_read_headers_exact`, `journal_handle_answers` |
| Without a configured credential the rest of a request has no effect on the answer | `protocol_unknown_client_ignored` |
| Missing credentials get `401` with a challenge; request framing is linear in body size | `protocol_missing_credential_challenge`, `byte_count_length` |
| The indexed implementation refines the specification request by request | `impl_step_refines`, `impl_apply_refines`, `protocol_apply_impl_refines`, `protocol_init_impl_spec` |
| Client-chosen references are at most 256 bytes, integers at most 64 digits | `protocol_refs_bounded`, `protocol_integers_bounded` |
| Out-of-parent audience/resource reports `invalid_target` only to the parent's actor | `coord_exchange_success` |
| Validated raw genesis and replayed wire history preserve state safety and root provenance | `journal_service_safety` |

---

## Trust Boundary (TCB)

The logical security decisions, command/state semantics, protocol decoding,
JSON serialization, and journal checks are proved and extracted. The thin host
adapter in [`coordinator/olcoord.ml`](../coordinator/olcoord.ml)
remains trusted for faithful I/O and ordering:

- **HTTP framing & TLS**: `olcoord.ml` reuses OL's HTTP parser/sender and
  OpenSSL 3 TLS adapter (`Ol_tls`). Socket framing, TLS handshakes, and header
  normalization precede the proved protocol and are not verified in Rocq.
- **Storage & persistence order**: SQLite stores ordered event fields and
  headers for each fresh authenticated success (as decided by extracted
  `journal_handle`); other requests at most raise the persisted clock floor
  (at most one small write per second). Replay checks do **not** provide
  cryptographic tamper evidence or rollback protection against a maliciously
  modified or truncated database file.
- **Clock, entropy, and platform**: the OS supplies wall time, boot uptime, and
  candidate ID randomness (`H.random_hex`). Extraction, OCaml, Zarith, OpenSSL,
  SQLite, and the OS retain their standard trusted status.
- **Non-goals in v0.1.0**: the proofs do not establish availability under
  overload or partitions, constant-time execution, timing noninterference,
  distributed consensus, exactly-once external effects, or principal/grant
  information-flow tracking across arbitrary OL columns. Exposing `olcoord`
  beyond loopback across machines requires an authenticated encrypted transport
  with its own specified trust boundary.
