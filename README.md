# outcome-lang-coordinator

Verified delegation & authority coordinator (`olcoord`), its Rocq mechanized proofs (`Delegation.v`, `Coordination.v`, `CoordinationImpl.v`, `DelegationJournal.v`, `DelegationProtocol.v`), extracted OCaml core (`delegation/`), and HTTP/SQLite coordinator service extracted from [`outcome-lang`](https://github.com/outcome-lang/outcome-lang) at commit `cc5247a`.

## Layout

| Path | Contents |
| --- | --- |
| `theories/` | Rocq 9.0 delegation, authority, budget, revocation, and journal proofs |
| `extraction/` | `ExtractDelegation.v` and `DelegationAssumptions.v` (zero `Admitted`, zero axioms) |
| `delegation/` | Extracted standalone `delegation_core` OCaml library |
| `delegation_test/` | Unit tests for delegation grants, coordination, and implementation |
| `coordinator/` | `olcoord` loopback HTTPS/HTTP + SQLite authority coordinator daemon |
| `coordinator_test/` | Replay/journal integrity checks |
| `tests/delegation_http_checks.py` | End-to-end HTTP integration tests against `olcoord` and `ol` |
| `examples/delegation/` | Multi-client delegated budget OL examples (`client_a.ol`, `client_b.ol`) |
| `scripts/verify-delegation.sh` | Re-extraction, assumption audit, and integration test script |
| `docs/delegation-coordinator.md` | Quickstart, API specification, and theorem map |

## Status

Extracted cleanly from `outcome-lang@cc5247a`. `theories/DelegationProtocol.v` imports base types from `outcome-lang/theories` (`Types.v`, `Order.v`, `Crypto.v`, `Json.v`), and `coordinator/olcoord.ml` uses `Olc.Ol_tls`, `Olc.Ol_platform`, and `Olart.version` from `outcome-lang`.

## License

MIT — see [LICENSE](LICENSE).
