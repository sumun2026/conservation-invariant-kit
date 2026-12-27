# Contributing

Thanks for looking at the kit. It's deliberately small — keep changes in that spirit.

## Dev setup

```bash
forge build
forge test                      # worked example — must pass
forge test --profile demo       # buggy negative control — must FAIL on C2
forge fmt --check               # formatting gate
```

No external dependencies: the cheatcode interface and assertions are vendored in `src/`. Please don't add a `forge-std` dependency — running on a bare checkout is a feature.

## Ground rules

- **Keep the three invariants honest.** C1/C2/C3 in `test/ConservationInvariant.sol` are the whole contract of the kit. If you add one, document precisely what class of bug it catches and add a negative control under `demo/` that it fails on.
- **Every new invariant needs a failing demo.** A check no buggy fixture can trip is probably vacuous. The `demo` profile exists to prove the kit bites.
- **Adapters are examples, not core.** New reference adapters for other protocol shapes are welcome under `test/example/`; keep them small and heavily commented.
- `forge fmt` before you push; CI gates on it.

## Scope

This is a conservation harness only. Proposals that turn it into a general-purpose fuzzing framework are out of scope — there are better tools for that. The value here is that it's one file to read and one adapter to write.
