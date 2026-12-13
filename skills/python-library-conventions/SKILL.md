---
name: python-library-conventions
description: Use when creating, packaging, versioning or releasing a Python library that other projects depend on, or when changing its public API or its output. Covers src layout, uv_build, py.typed, __all__, optional extras, SemVer, changelog and deprecation, which version bump an output change needs, golden-file regression tests, fixture licensing, and consuming a private library as a pinned git dependency.
---

# Python Library Conventions

A library is code other projects import, so every change can break someone else's build or output. These conventions follow the PyPA packaging guide, the Scientific Python Development Guide, uv's docs, SemVer and Keep a Changelog (sources at the end). Apply them together with the `python-house-style` skill.

## Layout

```text
<repo>/
├── pyproject.toml
├── uv.lock
├── README.md          # what it does, install, the public API, the output contract
├── CHANGELOG.md
├── .gitattributes     # keep golden files byte-exact
├── src/<package>/
│   ├── __init__.py    # the public API: imports + __all__ + __version__
│   ├── py.typed       # empty marker: ship type hints (PEP 561)
│   └── _*.py          # everything else is private
└── tests/
    ├── conftest.py
    ├── test_public_api.py
    ├── test_*.py      # unit tests on small inline inputs
    └── goldens/       # whole-document regression cases
```

Use the src layout. It forces tests to import the installed package rather than the working copy, so packaging mistakes surface in tests.

## pyproject.toml

- **Build backend:** keep the `uv_build` table that `uv init --lib` writes, including its upper version bound. Switch to hatchling only for build scripts or a non-standard layout.
- **Python version:** `requires-python = ">=3.X"` with no upper cap.
- **License:** an SPDX expression, e.g. `license = "MIT"`, or `"LicenseRef-Proprietary"` for private code, with no license classifiers.
- **Private libraries** add the classifier `"Private :: Do Not Upload"`; PyPI rejects any upload that carries it.
- **Runtime dependencies** go in `[project] dependencies`, with lower bounds only.
- **Dev tools** go in `[dependency-groups] dev`.
- **Heavy or rarely needed dependencies** go in an extra, e.g. `[project.optional-dependencies] svg = ["pymupdf>=1.24"]`.
  - Import them lazily inside the function that needs them.
  - On `ImportError`, raise an error that names the extra to install.
  - The package must still import and work without the extra.
- **pytest:**

  ```toml
  [tool.pytest.ini_options]
  addopts = ["-ra", "--strict-markers", "--strict-config"]
  xfail_strict = true
  filterwarnings = ["error"]
  testpaths = ["tests"]
  ```

## Public API

- The public API is exactly what `__init__.py` lists in `__all__`. Everything else lives in `_`-prefixed modules and may change freely.
- `tests/test_public_api.py` asserts that `__all__` equals the agreed list, so an accidental export fails a test.
- Every public name has type hints and a docstring.
- For a library that produces text or data, the **output format is part of the API**. The README documents it: which structures appear and how they are marked.
- Changing a public name, a signature or the output format needs the user's confirmation first: other projects depend on them.

## Versions

- Follow SemVer: `MAJOR.MINOR.PATCH`.
- While the API is still settling, stay on `0.y.z`. There, a minor bump may break things, and the changelog must say so.
- The git tag `vX.Y.Z` equals `project.version` in `pyproject.toml`. Bump them in one release commit, together with the changelog.
- Which bump an output change needs, for libraries that produce text or data:

| Change | Example | Bump |
|---|---|---|
| Output was wrong, now right | a dropped table cell now appears | patch |
| Output gets better, same structure | cleaner spacing, a new element handled | minor |
| Structure consumers parse changes | a marker, heading level or field renamed or removed | major (minor in 0.y, flagged **Breaking**) |

- Every output change gets a changelog entry, with a short before → after example when it is not obvious.

## Changelog

Follow Keep a Changelog:
- an `## [Unreleased]` section at the top;
- entries under Added / Changed / Deprecated / Removed / Fixed / Security;
- a release renames Unreleased to `## [X.Y.Z] - YYYY-MM-DD`.

## Deprecation

- Before removing or renaming a public name, keep it for at least one minor release.
- During that release it emits a deprecation warning: `warnings.warn("use new_name", DeprecationWarning, stacklevel=2)`, or `@warnings.deprecated` on Python 3.13+.
- Record it under Deprecated.

## Golden-file regression tests

For converters and other libraries whose output is a whole document, pandoc and docling keep real input/expected-output pairs and compare them on every run.

- **Layout:** `tests/goldens/<case>/input.<ext>` and `tests/goldens/<case>/expected.<ext>`, one directory per real document.
- **Comparing:** one parametrised test converts each input and compares it byte for byte with `expected`. On a mismatch it shows a unified diff.
- **Regenerating:**
  - only on purpose, through a pytest option such as `--update-goldens` defined in `conftest.py`;
  - the option refuses to run when the `CI` environment variable is set;
  - a test fails on any case directory that is missing either file.
- **Reviewing:** a changed golden *is* the change in behaviour. Show the golden diff in the review and explain every changed line; never regenerate just to turn tests green.
- **Byte-exact:** `.gitattributes` marks `tests/goldens/** -text` so line endings stay exact on Windows.
- **Unit tests too:** goldens catch unexpected changes; unit tests pin intended behaviour. Each behaviour fixed still gets a small inline unit test.

## Fixture provenance and licensing

- `tests/goldens/SOURCES.md` lists each case: where it came from (URL, id, version), its license, the retrieval date, and whether it was trimmed.
- Commit only documents whose license allows redistribution: CC BY, CC BY-SA, CC0 or public domain.
- Documents under other licenses stay out of git. Example: arXiv's default non-exclusive license allows arXiv to distribute, not you. Test them locally if needed, and say so in `SOURCES.md`.
- Trim large inputs to the parts that exercise the converter.

## Consuming a private library

- **Pin it in each consumer's `pyproject.toml`:**

  ```toml
  [tool.uv.sources]
  <package> = { git = "https://github.com/<org>/<repo>", tag = "vX.Y.Z" }
  ```

- **Upgrading:** change the tag, run `uv lock`, then run the consumer's full checks.
- **Locally,** git credentials come from `gh auth login`. uv never stores them in `pyproject.toml` or `uv.lock`.
- **CI:**
  - The default `GITHUB_TOKEN` cannot read another repository.
  - Use a fine-grained personal access token with Contents: read, limited to the library's repository and given an expiry, stored as a repository secret.
  - Before `uv sync --locked`, run `gh auth login --with-token` with that secret, then `gh auth setup-git`.
  - Creating and storing that token needs the user.

## Sources

- PyPA, src layout vs flat layout: https://packaging.python.org/en/latest/discussions/src-layout-vs-flat-layout/
- PyPA, writing pyproject.toml: https://packaging.python.org/en/latest/guides/writing-pyproject-toml/
- Scientific Python, packaging and pytest guides: https://learn.scientific-python.org/development/guides/
- Typing spec, distributing type information: https://typing.python.org/en/latest/spec/distributing.html
- uv, build backend, git dependencies, private repos in GitHub Actions: https://docs.astral.sh/uv/concepts/build-backend/ · https://docs.astral.sh/uv/concepts/projects/dependencies/#git · https://docs.astral.sh/uv/guides/integration/github/#private-repos
- SemVer: https://semver.org/ · Keep a Changelog: https://keepachangelog.com/en/1.1.0/ · PEP 702: https://peps.python.org/pep-0702/
- Golden tests: pandoc https://github.com/jgm/pandoc/blob/main/CONTRIBUTING.md · docling https://github.com/docling-project/docling/blob/main/CONTRIBUTING.md
- arXiv licenses: https://info.arxiv.org/help/license/index.html
