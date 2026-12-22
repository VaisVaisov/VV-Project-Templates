# Contributing

Thank you for contributing to this project!

## Getting Started

Everything runs through `make` (`make help` lists every command). You need
`make`, `git` and Docker; nothing else is installed on your machine: the editor
is a pinned binary downloaded into your user cache, the rest runs in a container.

```sh
git clone <your-fork>
cd <project>
make hooks      # install the git hooks (once)
make edit       # open the pinned Godot editor
```

## Workflow

1. Create a branch: `git checkout -b feat/my-feature`
2. Make changes, write tests (`test/test_*.gd`, [GUT](https://github.com/bitwes/Gut))
3. Run the checks locally:
   ```sh
   make lint
   make test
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

GDScript is linted and formatted by [gdtoolkit](https://github.com/Scony/godot-gdscript-toolkit)
(`gdlint`, `gdformat`): tabs, typed code, `snake_case`. `make fmt` formats the
code, `make lint` runs every check (the same hooks CI runs).

## Assets

Keep large binary files out of Git history unless you really need them there:
files over 5 MB are rejected by a pre-commit hook. See `.gitattributes` for how
to enable Git LFS.

## Questions

Open an [Issue](../../issues).
