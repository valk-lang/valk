# TODO

## 0.12.0

- `valk.http`: consolidate `Request.form()` / `RequestView.form()` with `parse_form()` — make `.form(max_fields: uint (HTTP_MAX_FORM_FIELDS))` return `Map[String] !FormParseError` (with zero-alloc limit pre-scan and error reporting on malformed or oversized bodies) and remove `.parse_form()`.
- `valk.http`: consolidate `Request.json()` / `RequestView.json()` with `parse_json()` — make `.json()` return `json.Value !json.ParseError` and remove `.parse_json()`.
