---
name: typescript-react-house-style
description: Use when writing, editing, refactoring, testing or reviewing TypeScript or React front-end code, or working with npm, tsc, Biome, Vite, Vitest, Testing Library or Tailwind CSS.
---

# TypeScript and React House Style

These are the user's own rules for every front end built with TypeScript, React 19, Vite, Vitest with Testing Library, Biome, Tailwind 4 and npm. For how the tools work, use the vendor skills (`vite`, `vitest`), checking `package.json` first when the project pins an older major version; where they conflict with these rules, these win.

**Precedence:** the project's `AGENTS.md` / `CLAUDE.md` / `GEMINI.md` > the project's conventions skill > this skill > vendor skills.

The rules cover code, not visual design: colours, layout and look come from the brief or the project. They bind new and changed code; do not rewrite untouched code only to make it match.

## Toolchain

| Job | Tool | Command |
|---|---|---|
| Install from the lockfile | npm | `npm ci` |
| Types | tsc | `npx --no -- tsc --noEmit` (`npx --no -- tsc -b --noEmit` when `tsconfig.json` uses `references`) |
| Lint, format, import order | Biome | `npx --no -- biome check <paths>` (`--write` applies formatting and safe fixes) |
| Tests | Vitest | `npx --no -- vitest run <test files>` |

- These commands are for a narrowed run. After editing, chain them into **one single command** so formatting, safe lint fixes, type checking and targeted tests finish in one turn instead of separate rounds:
  `npx --no -- biome check --write <files> && npx --no -- tsc --noEmit && npx --no -- vitest run <tests>` (use `tsc -b --noEmit` when `tsconfig.json` has `references`, and your shell's fail-fast chaining).
- For the whole project use the scripts in `package.json` (`npm run <script>`): they carry the project's own flags.
- Only npm. Never pnpm, yarn or bun, and never a second lockfile.
- **Dependencies need the user's approval.** Never run `npm install <package>`, `npm update` or `npm audit fix` on your own, and never edit the dependencies in `package.json` or anything in `package-lock.json` by hand. If a task seems to need a package, stop and say which one and why.
- Always `npx --no -- <tool>`, and only for tools the project already has:
  - `--no` refuses to download. In a shell without a terminal, plain `npx <name>` downloads and runs a package it does not find locally, without asking.
  - the `--` keeps the tool's own flags. Without it npx can swallow them and run the tool bare.
- Run every tool so that it exits: `vitest run`, never bare `vitest`, `--watch` or a dev server, unless the task is to run one.
- Vite strips types without checking them, so a passing test run or Vite build says nothing about types. `tsc` checks the whole project: given file names it ignores `tsconfig.json`, and when `tsconfig.json` uses project `references` (such as `"files": []` referencing `tsconfig.app.json`), plain `tsc --noEmit` checks zero files — use the project's typecheck script or `npx --no -- tsc -b --noEmit`.
- Fix lint and type errors by changing the code. Where one must be silenced:
  - silence one rule on one line, with the reason: `// biome-ignore lint/suspicious/noExplicitAny: <reason>`;
  - same for types: `// @ts-expect-error <reason>`, never `@ts-ignore`;
  - never `biome-ignore-all`, a `biome-ignore-start` range, or a bare `biome-ignore lint`;
  - never loosen `tsconfig.json` or `biome.json` to make an error go away.
- `npx --no -- biome explain <rule>` prints a rule's documentation for the installed version.
- Formatting is whatever `biome.json` says. Do not hand-format against it, and do not add ESLint or Prettier.
- Keep functions under the project's complexity limit by extracting named helpers, components or hooks, not by silencing the rule.

## TypeScript

- No `any`: take `unknown` and narrow it. No non-null `!`.
- `as` only where you know something the compiler cannot, with a comment saying why it is safe. `as const` and `satisfies` need no comment.
- Never cast data from outside the program (a response body, `JSON.parse`, storage, the URL, a `postMessage` payload) to the type you hope it has. Check it at the boundary, or go through the project's typed client.
- Import types with `import type`.
- No `enum`, `namespace` or constructor parameter properties: use a union of literals or an `as const` object.
- Model alternatives as a discriminated union and handle every member. A `default` branch asserts `never`; it does not swallow members added later.

## Code

- Build only the scoped change. No speculative abstractions, options, props, wrappers or extension points for later phases.
- Plain functions and plain objects; a class only where an API demands one.
- Compile a regex once, as a module constant, with a comment showing what real text it matches.
- Leave no `console.log` in the diff.

## React 19

- Function components and Hooks only. A class only for an error boundary, which cannot be a function.
- Components and Hooks are pure: no side effects during render, and never mutate props, state or a value already passed to JSX.
- Define every component at the top level of a module, never inside another component.
- `ref` is an ordinary prop: no `forwardRef`. Provide context with `<SomeContext value={…}>`, not `<SomeContext.Provider>`. No `propTypes` or `defaultProps`: use types and default parameters.
- Keep the minimum of state. Compute what can be computed from props and state during render; do not store it and do not sync it with an Effect. Do not copy props into state. To reset a subtree's state, give it a different `key`.
- An Effect synchronises with something outside React. Logic caused by a user action belongs in the event handler.
- An Effect that subscribes, starts a timer or fetches returns a cleanup, and a fetch ignores a response that arrives after a newer request. Where the project has a data layer, use it instead of fetching in an Effect.
- Never silence the Effect dependency rule (`useExhaustiveDependencies`); restructure the Effect. `useEffectEvent` is for logic that is an event fired from an Effect, not for hiding a dependency.
- A list `key` is a stable id from the data, never the array index or a random value.
- Memoisation: where the project builds with React Compiler, write no `useMemo`, `useCallback` or `memo`, except to pin a value an Effect depends on. Elsewhere add one only for a stated reason: a measured slow render, or a reference something depends on staying the same.

## Tailwind 4

- Configuration lives in CSS: `@import "tailwindcss";`, tokens in `@theme`, custom utilities with `@utility`. No `@tailwind` directives and no new `tailwind.config.js`.
- A class name is a complete, static string. Never build one by concatenation or interpolation (`"text-" + color`); map the condition to whole class names.
- Use the project's theme tokens. Do not invent colours, sizes or one-off arbitrary values the brief did not ask for.
- Write the v4 name for what you mean; several v3 names are gone or now mean something else:
  - opacity is a modifier: `bg-black/50`, not `bg-opacity-50`;
  - `shrink-*` and `grow-*`, not `flex-shrink-*` and `flex-grow-*`;
  - the shadow, blur and rounded scales moved one step: v3 `shadow-sm` is `shadow-xs`, and v3 bare `shadow` is `shadow-sm`;
  - v3 `outline-none` is `outline-hidden`, and v3 bare `ring` is `ring-3`;
  - the important mark goes last: `flex!`, not `!flex`;
  - a CSS variable goes in parentheses: `bg-(--brand)`, not `bg-[--brand]`.

## Markup

- A control that acts is a `<button>` with an explicit `type`; navigation is an `<a href>`. Never a clickable `div` or `span`.
- Every form control has a label: `<label htmlFor>`, a wrapping `<label>`, or `aria-label` where no visible label fits.
- Fix Biome's `a11y` findings in the markup; do not suppress them.

## Security

- Everything in the bundle is public. Never put a secret, private key or privileged token in front-end code or in a `VITE_*` variable; Vite builds those into the bundle. A call that needs a secret goes through a server. Keep `.env*.local` out of git.
- React escapes text in JSX. `dangerouslySetInnerHTML`, and `innerHTML` through a ref, take only markup that is a constant or has been sanitised, with a comment saying which.
- A URL that comes from data goes into `href`, `src` or `window.open` only after `new URL` parses it and its scheme is on an allowlist (`http:`, `https:`).
- No `eval`, no `new Function`, no string argument to `setTimeout` or `setInterval`.
- Do not keep session tokens in `localStorage` or `sessionStorage`: any injected script can read them. Prefer an `HttpOnly` cookie set by the server. Where tokens live is a design decision; if the brief does not settle it, stop and ask.
- A `message` event handler compares `event.origin` exactly with the origin it expects, and `postMessage` names its target origin, never `*`.
- Never write tokens, passwords or personal data to the console or into an error message.

## Comments

- A comment says *why*, or what the real-world input looks like. It never repeats what the next line does. Write plain English in full sentences.
- No commented-out code. No TODO without the condition that resolves it.

## Errors

- Catch only what you can handle. No empty `catch`; one that neither rethrows nor reports the failure to the user or the caller needs a stated reason. Narrow the caught value before using it: it is `unknown`.
- Every promise is awaited, returned, or has its rejection handled.
- No silent fallbacks. Returning a default on failure (`?? fallback`, `catch { return [] }`) must be deliberate, commented and tested.
- Error messages name the input that failed.

## Tests

- `describe("<unit>")`, then `it("<does what> when <condition>")`. One behaviour per test.
- Import `describe`, `it`, `expect` and `vi` from `vitest`; do not turn on globals. With globals off Testing Library does not unmount between tests by itself: the setup file must call `cleanup()` in `afterEach`.
- Test a component through what the user perceives: `render` it, then query `screen`.
  - Prefer `getByRole` with a `name`, then `getByLabelText`, then `getByText`. Use `getByTestId` only when nothing a user perceives identifies the element.
  - `findBy*` waits for something to appear; `queryBy*` is only for asserting that something is absent.
- Interact through `const user = userEvent.setup()`, created before `render`, and `await` every call. Use `fireEvent` only for an event user-event cannot produce. With fake timers, pass `{ advanceTimers: vi.advanceTimersByTime }` to `setup`.
- Assert on rendered output and observable effects (the request sent, the callback called), not on state, Hook calls or other internals.
- Mock at the boundary: the network, the clock, browser storage. Do not mock the module under test, React, or the project's own components. `vi.mock` goes at the top level of the file only.
- No network in tests. Undo what a test changes: fake timers, stubbed globals, storage.
- Logic that needs no DOM gets a plain unit test without rendering.
- Use small inline samples of real-world input. Keep large fixtures as files.
- A bug fix comes with a test that fails without the fix.

## Done means verified, at the right layer

Every claim of "works" or "passes" quotes fresh exit codes and summary lines; "should pass" is not evidence. Check in layers so nothing runs twice:

| When | What | Who |
|---|---|---|
| While working | Run in one chained command after edits: `npx --no -- biome check --write <files> && <typecheck> && npx --no -- vitest run <tests>` (use `biome check <files>` without `--write` when read-only) | Whoever writes the code |
| Before a commit | The project's full gate, **once**: the command its `AGENTS.md` names, otherwise its `package.json` scripts for types, Biome, tests and the production build | Whoever commits |
| After a push | CI runs the full gate again | CI |

Reviewing a change means reading its diff, and the code around a hunk only where the hunk depends on it, not the whole files again.

## Git and outward actions

- Subagents never run git write or history commands. The main agent commits only after the user confirms.
- Commit messages follow Conventional Commits, `type(scope): summary`, and carry no AI attribution: no `Co-Authored-By: Claude`, no "Generated with" lines.
- Never put secrets, tokens or credentials in code, tests, logs or commits.
