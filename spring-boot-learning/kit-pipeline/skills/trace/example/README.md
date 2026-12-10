# The example: a retry that makes a second order, and a rate limit

An invented bookshop-orders service, the same one the explorer's example uses. It is here to show the trace format
and to test the tools. The five source files are only as long as the traces need; they are not a project that runs,
so neither trace's command has been run, and each page says so in its first line.

| Path | What |
|---|---|
| `src/orders/` | the code the traces point into |
| `docs/traces/retry-second-order.trace.json` | a `bug` trace, marked `spine`: what a session of `/pipeline:trace` writes |
| `docs/traces/limit-orders-per-customer.trace.json` | a `change` trace, as `/implement` writes one with a pull request: three steps of its own, and three that link to the steps of the first trace that show those lines |
| `docs/traces/*.md` | the reading of each, written from the data by `trace-build.mjs` |
| `docs/traces/README.md` | the folder's traces in the order to read them, written by `trace-build.mjs` |

Build it again from this folder's parent:

```
node tools/trace-build.mjs example/docs/traces --repo example
node tools/trace-check.mjs --repo example
node tools/trace-check.mjs --repo example --repeats
```

`kit-check/verify-pipeline.sh` rebuilds it and fails when the result differs from the committed files.
