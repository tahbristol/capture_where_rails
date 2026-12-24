# captureWHERE (Rails) — notes for Claude

A mobile-first web app for saving where you are: tap **Save location**, it reverse-geocodes
your coordinates into a street address and stores it (with an optional note). Each location is a
postcard; a map shows them all. This is the Ruby on Rails version of the Flask app
[capture_where_new](https://github.com/tahbristol/capture_where_new) — same features and design,
separate database.

Read `README.md` for how to run, test and deploy. This file covers conventions and gotchas that
aren't obvious from the code.

## Stack

- **Rails** (see `Gemfile`), **Ruby** (see `.ruby-version`), Puma in **single mode**.
- **Propshaft** + **importmap** for assets; **Turbo** + **Stimulus** (controllers in
  `app/javascript/controllers`); **Leaflet** vendored in `vendor/`.
- **SQLite** in development and test, **Postgres** (Neon) in production.
- No Node build step for the app itself. Node is only needed for the browser tests.

## Workflow

- **Branch and open a PR for every change; never merge without being told to.** Push with
  `git push -u origin <branch>`.
- `bin/setup` — install gems, create the dev DB, start the app at <http://localhost:3000>.
- `bin/ci` — the full gate: `bin/setup`, RuboCop, bundler-audit, importmap audit, Brakeman,
  `bin/rails test`, then the browser tests (`bin/cypress`). Run it before pushing. Steps are
  defined in `config/ci.rb`.
- `bin/rails test` — Rails tests (`test/`). To run them on Postgres, point `DATABASE_URL` at an
  **empty, disposable** database (its contents are erased).
- `bin/cypress` — browser tests in `cypress/e2e` (needs `npm install` first; Node 22+). It boots
  its own copy of the app on port 5100 with a throwaway SQLite DB, fakes OpenStreetMap, and never
  touches dev data. Keep tests passing and add coverage for new behaviour.

## Architecture

- **Auth** (`app/controllers/concerns/authentication.rb`): `has_secure_password`, DB-backed
  `Session` records, `session_id` in a signed, `HttpOnly`, `SameSite=Lax` cookie. Controllers
  require login by default; opt out with `allow_anonymous`. `Current.session` / `Current.user`
  (`app/models/current.rb`) hold the request's identity.
- **Locations** belong to a user and are always scoped through `Current.user` — never look one up
  by bare id across users (this is what keeps them private). See `app/models/location.rb` for
  validation (lat/long ranges, note ≤ 255 chars, null bytes stripped).
- **Reverse geocoding** (`app/models/reverse_geocoder.rb`): calls OpenStreetMap's Nominatim.
  Overridable with the `NOMINATIM_URL` env var (used by the browser tests). It enforces OSM's
  **one-request-per-second** policy with an in-process mutex, so the app **must run as a single
  process**. Errors are rescued and turned into user-safe messages; coordinates are never logged.
- **Errors**: failed requests route to `ErrorsController` (see `config/routes.rb` and
  `exceptions_app` in `config/application.rb`), giving friendly pages instead of stack traces.

## Security model (keep it intact)

- **CSP** (`config/initializers/content_security_policy.rb`) is strict: `default-src 'self'`,
  nonce-based `script-src`/`style-src`, no `unsafe-inline`. Don't add inline scripts/styles or
  external origins without a deliberate reason; the only external origin is
  `tile.openstreetmap.org` for map images.
- **Rate limits** via Rails `rate_limit` (in `LocationsController`, `UsersController`,
  `SessionsController`), counted by `client_ip`. They use an **in-memory** store, so they reset on
  restart and rely on the single process. `client_ip` reads `CLIENT_IP_HEADER` when set
  (`CF-Connecting-IP` on Render) — see `ApplicationController`.
- All visitors are forced to HTTPS; the host proxy must send `X-Forwarded-Proto`.
- Output is HTML-escaped by default (ERB) — rely on that, don't `html_safe` user input.

## Deploy

`render.yaml` defines a free Render web service backed by a free Neon Postgres DB. Secrets
(`SECRET_KEY_BASE`, `DATABASE_URL`) live only in Render env vars — **never commit secrets**.
`main` auto-deploys. See the README's "Deploy it for free" and "Production settings".

## Conventions

- Match the existing style; RuboCop (`bin/rubocop`, rails-omakase) and Brakeman must stay clean.
- Keep the Flask and Rails versions feature- and design-aligned where practical.
- Don't put any model/assistant identifier in commits, PRs, code comments or other committed files.
