# The example: a retry that makes a second order

An invented bookshop-orders service, the same one the explorer's example uses. It is here to show the trace format
and to test the tools. The five source files are only as long as the trace needs; they are not a project that runs.

| Path | What |
|---|---|
| `src/orders/` | the code the trace points into |
| `docs/traces/retry-second-order.trace.json` | the data: what a session of `/pipeline:trace` writes |
| `docs/traces/retry-second-order.md` | the reading, written from the data by `trace-build.mjs` |
| `docs/traces/README.md` | the list of the folder's traces, written by `trace-build.mjs` |

Build it again from this folder's parent:

```
node tools/trace-build.mjs example/docs/traces --repo example
node tools/trace-check.mjs --repo example
```

`kit-check/verify-pipeline.sh` rebuilds it and fails when the result differs from the committed files.
