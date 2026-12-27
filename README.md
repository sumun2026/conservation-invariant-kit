# Conservation Invariant Kit

A small, dependency-free [Foundry](https://getfoundry.sh) kit for stress-testing **mint-against-reservation** protocols with stateful invariants. You write one ~60-line adapter over your target; the kit then fuzzes arbitrary sequences of buy-in / exit / re-enter / warp and checks, after **every** step, that reserved quota and pooled principal are conserved.

It found no bug in the protocol it was distilled from — which is the point: it turns "I read the accounting and it looks fine" into "125,000 random sequences couldn't break it," and it fails loudly the moment an exit releases the wrong amount.

## The pattern it targets

A *mint-against-reservation* system is any protocol that, when a user deposits principal, reserves a global quota proportional to it (mintable supply, a credit line, a backing allowance), releases part of that quota as positions shrink, and holds the real principal in a pool. Examples: a 10×-profit mint pool reserved per buy-in, an over-collateralized credit line, a backing-ratio vault.

If your protocol has a "reserve on the way in, release on the way out, pay principal from a pool" shape, this kit fits.

## The three invariants

Checked after every fuzzed action (see `test/ConservationInvariant.sol`):

| | Property | What a break means |
|---|---|---|
| **C1** | `held == reserved` | The global quota ledger and the system's own reservation accumulator diverged — a buy-in over-reserved, or an exit released a different amount on each side. |
| **C2** | `sum(positions) + sidecar == reserved` | The reservation no longer decomposes into live positions plus the sidecar bucket — quota was created from nothing, double-counted, or leaked. |
| **C3** | `poolBalance >= principalOwed` | The pool holds less than the principal it still owes — someone can exit with more than they put in, or principal is stranded. The direct *theft / permanent-lock of principal* guard. |

`sidecar` is any reservation the system holds but doesn't attribute to a live position — most commonly a penalty bucket a partial exit moves reservation into. Return `0` if your design has none.

## Quickstart

```bash
forge test                      # the worked example — expected PASS
forge test --profile heavy      # heavier sweep: 500 runs x 250 depth
forge test --profile demo       # the buggy negative control — expected FAIL on C2
```

No `forge install` needed: the kit vendors the tiny cheatcode interface and assertion helpers it uses (`src/Vm.sol`, `src/Asserts.sol`), so a bare checkout runs.

## Using it on your protocol

1. **Write an adapter** implementing `src/IReserveSystem.sol`. Copy `test/example/MiniMarketAdapter.sol` and point it at your contracts. You implement:
   - six read probes: `held`, `reserved`, `sumPositionReserved`, `sidecarReserved`, `poolBalance`, `principalOwed`;
   - three drivers: `enter`, `exit`, `warp`. Each maps a raw fuzz seed to a valid actor/option/amount, performs the action (pranking as the actor), and **swallows reverts** so the sequence continues.
2. **Write a test** that extends `ConservationInvariant`, deploys your target in `setUp`, builds your adapter, and calls `_initConservation(adapter)` last. Copy `test/example/Example.t.sol`.
3. Run `forge test`. Tune `runs`/`depth` in `foundry.toml`.

That's the whole integration. The invariants, the handler, and the target wiring are all reused unchanged.

### Sizing exits so they actually happen

The single most common reason a conservation harness "passes" while proving nothing: exits never succeed, so you only ever test deposits. The reference adapter reads the chosen position's own principal and bounds the exit amount to it (`_b(fractionSeed, 1, pp)`), so a real fraction of real positions gets withdrawn. Check the census line Forge prints (`enter`/`exit`/`warp` call counts) — if `exit` reverts or stays near zero, your sizing is wrong, not your protocol.

## What's in here

```
src/
  IReserveSystem.sol      the adapter interface you implement
  Vm.sol  Asserts.sol     vendored, so there are no dependencies
test/
  ConservationInvariant.sol   the reusable base (C1/C2/C3 + target wiring)
  ConservationHandler.sol     the generic fuzz driver
  example/                    a correct mini-market + reference adapter + passing test
demo/
  MiniMarketBuggy.sol  BuggyDemo.t.sol   same market with a one-line exit bug; FAILS on C2
```

## Scope & honesty

This is a *conservation* harness. It proves nothing about oracle manipulation, access control, reentrancy, or liveness — only that reserved quota and pooled principal stay balanced across arbitrary interleavings. Treat a green run as "the accounting is conservative," not "the protocol is safe." A passing invariant is evidence, not a proof: it means the fuzzer didn't find a counterexample within the runs you gave it.

## License

MIT — see [LICENSE](./LICENSE).
