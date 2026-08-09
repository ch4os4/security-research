# 2026-08-09 — Target Selection & Static Audit: St Columban SIMS v1.0

## 1. Target selection (duplicate-avoidance log)

Evaluated itsourcecode.com free PHP projects. Rejected targets:

| Candidate | Rejection reason |
|---|---|
| Loan Management System — reflected XSS in `navbar.php` (`page`) | Duplicate: matching submission already in the VulDB queue (submit #765785 covers this vector family) |
| Agri-Trading Online Shopping System | Already covered: CVE-2025-6489, CVE-2026-2865, CVE-2025-7193, more queued |
| Car Driving School Management System | Already covered: CVE-2024-7669, CVE-2024-7676, et al. |
| University Management System / School Management System | Already covered: CVE-2026-3412, CVE-2026-3411, CVE-2026-0544, et al. |

**Selected: St Columban Student Information Management System v1.0** — no existing
VulDB/NVD entries for this product name (checked 2026-08-09).
Source: `columbans.zip` from the [vendor page](https://itsourcecode.com/free-projects/php-project/st-columban-student-information-management-system/).

## 2. Target profile

- 113 PHP files, 2014-era stack. DB layer is the **deprecated `ext/mysql` API**
  (`mysql_connect` / `mysql_query`, `includes/database.php:26,45`) → requires PHP < 7.0.
- No prepared statements anywhere. The only sanitizer, `Database::escape_value()`
  (`includes/database.php:114-125`), is applied exclusively inside the generic
  `create()`/`update()` model methods — never on login queries, `WHERE`-clause IDs,
  or ad-hoc `setQuery("...{$var}...")` calls.
- MySQL errors are captured but not displayed → SQLi exploitation is UNION/blind,
  not error-based. ext/mysql does not allow stacked queries.

## 3. Auth model (key structural finding)

- Session checks exist exactly once per area: `confirm_logged_in()` /
  `studconfirm_logged_in()` (`includes/session.php:12-33`). On failure they emit only
  a client-side JS redirect — **execution continues and the full protected page is
  rendered**. Any HTTP client that ignores in-body JS gets the complete response.
- Every `admin/modules/*/controller.php` has **no session check at all**;
  `checkAdmin()` is commented out in all 9 module `index.php` files and the function
  does not even exist.
- Role checks (`ACCOUNT_TYPE`) only hide menu items in templates; no server-side
  action is role-gated.
- Student login never verifies the password: `Student::Authenticatestudent($uname)`
  (`includes/student.php:25-46`) queries by `IDNO` only.
- Net effect: effectively the entire admin surface is reachable unauthenticated.

## 4. Findings (static analysis, pending live verification)

| ID | Finding | Location | Auth needed | Status |
|----|---------|----------|-------------|--------|
| F1 | SQLi → admin auth bypass | `admin/login.php:50` → `includes/member.php:35` | none | **VERIFIED live 2026-08-09** → [report](../St-Columban-SIMS/sqli-admin-login-bypass/README.md) |
| F2 | Student portal: no password check + SQLi on `IDNO` | `login.php:67` → `includes/student.php:27` | none | candidate |
| F3 | Missing authorization: unauth admin creation / password reset | `admin/modules/user/controller.php:20-114` | none | candidate |
| F4 | Blind SQLi (time-based) | `admin/modules/student/controller.php:394-401` | none | candidate |
| F5 | UNION SQLi with visible output (dumps `useraccounts`) | `studentsubject.php:97-100` via `/index.php?page=4` | none | candidate |
| F6 | Stored XSS, unauth write → admin panel render | write `admin/modules/student/controller.php:212`, render `admin/modules/student/list.php:36` | none | candidate |
| F7 | DB dump exposed in webroot | `GET /columbandb.sql` | none | candidate |
| F8 | Reflected XSS (attr & JS-string contexts) | `admin/modules/student/assignsubj.php:4`, `admin/modules/inst_front/grades.php:10`, `studentsubject.php:19`→`includes/functions.php:16` | none | candidate |

## 5. Negative results (verified, will NOT be reported)

- **File upload**: `includes/photos.php:68` `move_uploaded_file` — the Photo class is
  never instantiated anywhere; dead code. Not a live vulnerability.
- Several `admin/*.php` pages (`studentgrades.php`, `viewStudent.php`, …) require
  `header.php`/`footer.php`, which do not exist in the tree — direct requests fatal
  before any sink executes. Their `$_GET` reflections are latent, not exploitable.

## 6. Live verification (2026-08-09)

F1 reproduced end-to-end on Docker `php:5.6-apache` + `mysql:5.7`:

- Baseline (valid username + wrong password) → rejected as expected.
- `uname=' OR 1=1 LIMIT 1-- -` → session authenticated as the seeded
  Administrator (`ACCOUNT_ID=1`, Janno Palacios); dashboard renders with full
  admin menu. Transcripts: `St-Columban-SIMS/sqli-admin-login-bypass/evidence/`.
- Environment notes: ext/mysql needed `docker-php-ext-install mysql` on
  `php:5.6-apache`; the app also depends on output buffering (it prints before
  `session_start()`), enabled via `php.ini-production`.

**Bonus finding during verification:** the shared seed hash
`7110eda4d09e062aa5e4a390b0a572ac0d2c0220` cracks to `sha1("1234")` — 6 of 8
seeded accounts. (Static pass had flagged the hash as uncracked; re-checked with
a wider trivial-candidate list during repro.)

## 7. Disclosure (2026-08-10)

- F1 submitted to VulDB: [submission #919813](https://vuldb.com/submit/919813),
  CVE ID requested. Moderation queue notice cites ~6 weeks.
- Vendor notification: skipped per researcher decision (2026-08-10); vendor has no
  security contact, VulDB coordination covers vendor notification for this class.
- F3 / F5 / F6 follow as separate submissions.
