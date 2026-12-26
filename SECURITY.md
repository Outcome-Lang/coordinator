# Security

## Reporting a problem

Please do not open a public issue. Use **Report a vulnerability** in this repository's Security tab: only the maintainers see it. Say what an attacker can do, how to reproduce it, the commit, and the operating system. We aim to answer within 72 hours, and agree with you on when to publish.

A problem in the compiler, the proofs, the server or the Wasm host of [`outcome-lang`](https://github.com/Outcome-Lang) can be reported here as well; say so in the title.

Fixes go to the latest commit of `main` only.

## What the coordinator holds

- The rules of the authority (who may delegate, reserve, commit and revoke) are proved in Rocq and extracted; `scripts/verify-delegation.sh` checks the proofs, the extraction and the audit. [docs/delegation-coordinator.md](docs/delegation-coordinator.md) says exactly what is proved.
- A request without a configured credential is answered before anything of its body is read, and changes nothing.
- Only requests that change the authority are written to the journal.
- It listens on this machine only, on a port no other program can share, and refuses secrets that can be guessed.

## What it does not

- The OCaml host around the proved core (sockets, TLS, SQLite, the command line) is tested, not proved.
- Whoever can read the configuration or the journal's folder has the secrets in it. Keep both readable by the coordinator's user alone.
- A client with the right to delegate or reserve can make the journal grow with real operations. There is no compaction yet.
- A flood of new connections can push out ones that are waiting. Only programs on the same machine can reach the port.
- `--allow-weak-secrets` is for demonstrations.
