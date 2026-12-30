# Working rules

Read `docs/PROGRESS.md`, `docs/DECISIONS.md` and the git log before starting. Continue from the next task. Do not redo finished work.

## The test for every decision

Would a stranger watching a silent 15-second clip understand it at once and want it?

## How to work

- Do not ask the human anything. Pick the option that best serves the clip test, record it in `docs/DECISIONS.md`, and continue.
- For each task: write or update the check, build, run it for real, look at a screenshot or recording, fix, commit, push.
- Keep `docs/PROGRESS.md` current so a new thread can resume from it.
- When stuck, try three different approaches. Then cut the scope that hurts the demo least and record it.
- Build only when you need the result, one build at a time.
- If Blood has a bug, make a minimal reproduction, work around it and record it. Do not file issues or open pull requests on other people's repos.
- The README agent owns `README.md` and `docs/brand/`. Everyone else leaves those alone and puts facts for it in `docs/FACTS.md`.
- No time estimates. Order work by dependency.

## Honesty in the product

- Show where an app connects. Never claim to show what it sends.
- Say when data is unavailable, off limits or possibly missed by polling.
- Show a bare IP when the name is unknown. Do not guess an owner.
- Never call an app malicious or "spying".
- Everything stays on the Mac: no telemetry, account or server.
- Never ship fake data as if it were real.

## Hard limits

- This repo is public. Everything pushed can be read by anyone, history included. Releases come from a `v*` tag through GitHub Actions. No posts, package registries or other uploads.
- Spend no money and create no accounts.
- Never use sudo. Never disable SIP, Gatekeeper or other system protection.
- Never bypass a macOS permission prompt. The core lens works without one.
- Do not read, log or commit the contents of the user's files, or credentials.
- Fixtures are synthetic or scrubbed of names, paths and addresses. Screenshots in the repo show only our own test windows.
- Change nothing outside the project folder except the tools the build needs.

## A person uses this Mac

- Before moving the cursor or posting keys, check that there has been no input for 30 seconds. Keep runs short and put the cursor back.
- Do not quit, close or type into the person's apps.
- Processes started from a terminal inherit its permission grants. Test "needs no permission" from a bundle launched with `open`.

## Code and commits

- Blood is pinned in `blood.lock`. Prefer pure Blood. Any C or Objective-C shim is as thin as possible, sits behind a Blood interface, and has its reason in `docs/ARCHITECTURE.md`.
- Strong types, small units, explicit errors, no dead or duplicated code. No TODOs or dead buttons in shipped paths.
- Atomic conventional commits: `<type>(<scope>): <imperative summary>`, 72 characters at most, no emojis, no AI attribution. Never force-push or skip hooks.
- Docs use plain prose: no em dashes, straight quotes, sentence case headings.
