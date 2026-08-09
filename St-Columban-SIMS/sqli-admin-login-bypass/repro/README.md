# Reproduction Environment

Era-appropriate stack — the application relies on the `ext/mysql` API, removed
in PHP 7.0, so PHP 5.6 is required.

## Stack

- Web: `php:5.6-apache` + `docker-php-ext-install mysql`, using
  `php.ini-production` (output buffering ON — the app emits output before
  `session_start()` and depends on buffering; see `Dockerfile.web`)
- DB: `mysql:5.7`, empty root password, database `columbandb`
- Both attached to a user-defined Docker network; the app reaches MySQL by
  container name.

## One local-only change to vendor source

`includes/config.php` — `DB_SERVER` changed from `localhost` to the MySQL
container hostname (`columban-mysql`). No other modification; the vulnerable
code path is untouched.

## Steps

1. Extract the vendor `columbans.zip` next to this directory's scripts.
2. `bash repro-up.sh` — creates the network, starts MySQL, imports
   `columbans/columbandb.sql`, starts Apache on `:8080`.
3. `bash poc-capture.sh <output-dir>` — runs the 3-step PoC (baseline rejection
   → SQLi login bypass → authenticated dashboard access) and writes full
   request/response transcripts.
4. Browser-level screenshots: open `attack-poc.html` in any browser (it
   auto-submits the SQLi login and lands on the admin dashboard), or headless:
   `chrome --headless=new --virtual-time-budget=12000 --screenshot=out.png
   file:///path/to/attack-poc.html`.

Captured transcripts from the 2026-08-09 run are in [`../evidence/`](../evidence/).
