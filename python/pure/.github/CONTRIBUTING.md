# Contributing

Thank you for contributing to this Python project template!

## Getting Started

Everything runs through `make` (`make help` lists every command). You need
`make`, `git` and Docker; Python and the tools live in the build container.

```sh
git clone <your-fork>
cd <project>
make hooks      # install the git hooks (once, needs pre-commit and uv)
make test
```

## Workflow

1. Create a branch: `git checkout -b feat/my-feature`
2. Make changes, write tests (`test/python/test_*.py`)
3. Run the checks locally:
   ```sh
   make lint
   make cov
   ```
4. Commit using [Conventional Commits](https://www.conventionalcommits.org/)
5. Open a Pull Request

## Commit Convention

```
feat: add new feature
fix: fix a bug
docs: update documentation
test: add or update tests
refactor: refactor code
chore: maintenance tasks
```

## Code Style

`ruff` (linting and formatting) and `mypy` (type checking). `make fmt` formats
the code, `make lint` runs every check (the same hooks CI runs).

## Questions

Open an [Issue](../../issues).
