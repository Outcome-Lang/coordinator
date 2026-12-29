# outcome-lang-coordinator

Verified delegation & authority coordinator (`olcoord`), its Rocq mechanized proofs (`Delegation.v`, `Coordination.v`, `CoordinationImpl.v`, `DelegationJournal.v`, `DelegationProtocol.v`), extracted OCaml core (`delegation/`), and HTTP/SQLite coordinator service extracted from [`outcome-lang`](https://github.com/Outcome-Lang/outcome-lang) at commit `cc5247a`.

## Layout

| Path | Contents |
| --- | --- |
| `theories/` | Rocq 9.0 delegation, authority, budget, revocation, and journal proofs |
| `extraction/` | `ExtractDelegation.v` and `DelegationAssumptions.v` (zero `Admitted`, zero axioms) |
| `delegation/` | Extracted standalone `delegation_core` OCaml library |
| `delegation_test/` | Unit tests for delegation grants, coordination, and implementation |
| `coordinator/` | `olcoord` loopback HTTPS/HTTP + SQLite authority coordinator daemon |
| `coordinator_test/` | Replay/journal integrity checks |
| `tests/delegation_http_checks.py` | End-to-end HTTP and HTTPS integration tests against `olcoord` and `ol` |
| `tests/first_journal/` | A journal written by the first release, which must keep replaying (test values only) |
| `examples/delegation/` | Multi-client delegated budget OL examples (`client_a.ol`, `client_b.ol`) |
| `outcome-lang.pin`, `tools/` | The outcome-lang commit this is built against, and the scripts that fetch it and build |
| `scripts/verify-delegation.sh` | Proofs, re-extraction, assumption audit, and integration test script |
| `docs/delegation-coordinator.md` | Quickstart, API specification, and theorem map |

## Building

```sh
tools/build.sh                       # olcoord and ol, against the pinned outcome-lang
bash scripts/verify-delegation.sh    # proofs, extraction, assumption audit and every test
```

Both fetch the outcome-lang commit named in `outcome-lang.pin` to `./outcome-lang` (`OUTCOME_LANG=DIR` takes it from a clone in `DIR`; while outcome-lang is private, one of the two needs access to it). `theories/DelegationProtocol.v` is proved over its theories (`Types.v`, `Expr.v`, `Protocol.v`, `Json.v`, `Platform.v`), and `coordinator/olcoord.ml` uses its `Olc.Server`, `Olc.Storage`, `Olc.Ol_tls`, `Olc.Ol_platform` and `Olart.version`.

Building needs OCaml 5 with dune, zarith, sqlite3 and digestif; the proofs need Rocq 9.0; the tests need Python 3 and openssl.

## License

MIT — see [LICENSE](LICENSE).
