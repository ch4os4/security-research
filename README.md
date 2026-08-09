# security-research

Independent web application security research by [ch4os4](https://github.com/ch4os4).

This repository documents vulnerabilities discovered through manual source code
auditing of open-source applications — target selection, static analysis notes,
live reproduction evidence, and coordinated disclosure status. The commit
history mirrors the actual research process (notes → reproduction → report).

## Findings

| # | Project | Vulnerability | Severity | Status | Report |
|---|---------|---------------|----------|--------|--------|
| 1 | itsourcecode St Columban Student Information Management System v1.0 | SQL injection in `/admin/login.php` (`uname` parameter) → admin authentication bypass | Critical (CVSS 9.8) | Disclosed — [VulDB #919813](https://vuldb.com/submit/919813), CVE pending | [report](St-Columban-SIMS/sqli-admin-login-bypass/README.md) |

Further candidates from the same audit (broken access control, UNION-based SQLi,
stored XSS) are documented in the research log and will be reported separately.

## Research Method

1. **Target selection** — prefer recently published, under-audited open-source
   projects; check VulDB/NVD first to avoid duplicate reports.
2. **Static audit** — full source review; every claimed finding is traced
   source→sink with file:line evidence. Negative results (dead code, guarded
   paths) are recorded, not reported.
3. **Live reproduction** — findings are reproduced against a locally deployed
   instance (Docker, era-appropriate stack) before anything is submitted.
4. **Coordinated disclosure** — see [DISCLOSURE_POLICY.md](DISCLOSURE_POLICY.md).

## Contact

Open an issue in this repository, or via my [GitHub profile](https://github.com/ch4os4).
