# TODO

## 0.13

- Remove deprecated `atomic T` views (replaced by `imut T` + `atomic` properties in `0.12.2`), migrate public stdlib `atomic` signatures to `imut`, and update `shared T` error hint to point to `imut T`.

## Unscheduled

- `valk.http`: Find a way to implement WebSockets over HTTP/2 (RFC 8441) without reducing server performance.
