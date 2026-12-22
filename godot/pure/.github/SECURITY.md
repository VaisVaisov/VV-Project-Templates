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

- **Pinned, verified toolchain**: the Godot editor and export templates are
  downloaded at a fixed version and checked against SHA-512 hashes committed in
  `godot.version`; a mismatch aborts the download
- **Test framework pinned by commit**: GUT is fetched at an exact commit SHA
  (tags can be moved, commits cannot) and runs only inside a container with no
  network access
- **GitHub Actions pinned to commit SHAs**, kept current by Dependabot
- **detect-secrets** pre-commit hook
- **Dependabot** for GitHub Actions and the container base images
