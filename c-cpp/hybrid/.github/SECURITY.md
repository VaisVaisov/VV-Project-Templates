# Security Policy

## Reporting a Vulnerability

**Do not report security vulnerabilities through public GitHub issues.**

To report a security issue:
1. If private vulnerability reporting is enabled for this repository, open the
   [Security tab](../../security) and click **"Report a vulnerability"**
2. Otherwise open an issue titled "Security contact request" with no details;
   a maintainer will reply with a private way to send the report

### Response Timeline

- **Acknowledgement**: within 48 hours
- **Fix**: within 30 days for critical issues

## Security Measures in This Template

- **Sanitizers** (ASan, UBSan, TSan) and **valgrind** in CI
- **clang-tidy** and **cppcheck** static analysis
- **GitHub Actions pinned to commit SHAs**, kept current by Dependabot
- **detect-secrets** pre-commit hook
- Python tests on 3.12 to 3.15
