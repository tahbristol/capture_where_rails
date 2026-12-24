# captureWHERE on Rails

A mobile-first web app for quickly saving where you are. Tap **Save location** and it looks up
the street address for your coordinates and stores it, with an optional note, so you can look
something up about the place later. Each saved location is a postcard, and a map shows them all.

This is a Ruby on Rails version of
[capture_where_new](https://github.com/tahbristol/capture_where_new), which uses Flask. It has the
same features and design, but its own database: accounts and saved locations aren't shared.

## Run it locally

You need the Ruby version in `.ruby-version`.

```bash
bin/setup
```

This installs the gems, creates a SQLite database and starts the app at <http://localhost:3000>.
Browsers only share location with `localhost` or HTTPS sites.

## Check your changes

```bash
bin/ci
```

This runs all the tests, the style check and the security scans. To run the tests on Postgres, set
`DATABASE_URL` to an **empty, disposable** database (its contents are erased) and run
`bin/rails test`.

### Browser tests

[Cypress](https://www.cypress.io) uses the app in a real browser, as a visitor would. You need
[Node.js](https://nodejs.org) 22 or later. Install Cypress once:

```bash
npm install
```

Then run every browser test:

```bash
bin/cypress
```

Or choose tests and watch them run:

```bash
bin/cypress open
```

The tests are in `cypress/e2e`. `bin/cypress` starts its own copy of the app with an empty database,
so your development data is safe. Address lookups, map images and the visitor's position are faked,
so the tests never contact OpenStreetMap.

## Production settings

| Variable | Required | Purpose |
| --- | --- | --- |
| `SECRET_KEY_BASE` | yes | Signs and encrypts cookies. Use `bin/rails secret` and keep it private. |
| `DATABASE_URL` | yes | Postgres connection string. |
| `CLIENT_IP_HEADER` | no | Header holding the visitor's IP address, for rate limits (`CF-Connecting-IP` on Render). Only set it if your host always overwrites that header. |
| `NOMINATIM_URL` | no | Address lookup service. Defaults to OpenStreetMap's. |
| `RAILS_MAX_THREADS` | no | Requests handled at once. Defaults to 3. |

The app sends all visitors to HTTPS, so the host's proxy must set `X-Forwarded-Proto`.

Run a **single process** (leave Puma's `WEB_CONCURRENCY` at `0`). Rate limits and the spacing of
address lookups are counted in memory, separately for each process.

## Deploy it for free

`render.yaml` describes a free [Render](https://render.com) web service, for use with a free
[Neon](https://neon.tech) Postgres database.

1. In Neon, create a project in **AWS US West 2 (Oregon)**. Click **Connect**, turn **Connection
   pooling** off, and copy the connection string.
2. In Render, choose **New > Blueprint** and pick this repository. Paste the connection string as
   `DATABASE_URL`.

## Maps and addresses

- Addresses come from OpenStreetMap's public Nominatim service, which is free and needs no key. Its
  [usage policy](https://operations.osmfoundation.org/policies/nominatim/) allows light use only: at
  most one lookup a second for the whole app. For heavier use, set `NOMINATIM_URL`
  to your own server, or change `app/models/reverse_geocoder.rb` to use a paid provider.
- The map and the stamps use OpenStreetMap's free tiles, under its
  [tile usage policy](https://operations.osmfoundation.org/policies/tiles/).
- [Leaflet](https://leafletjs.com) is bundled in `vendor/`. The fonts, Zilla Slab and Libre Franklin,
  are bundled in `app/assets/fonts` under the SIL Open Font License.
