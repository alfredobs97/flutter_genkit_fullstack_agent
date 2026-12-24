# AGENTS.md

Lanyard is a teaching example of Genkit full-stack agents: a Flutter conference app and a Dart server with two agents, an importer and a planner. Clarity beats features. Read `README.md` first, then `docs/concepts.md`.

## Map

- `packages/conference_contract/`: agent paths, tool names, schemas, state, and sample data, shared by both sides
- `server/`: the importer and planner agents, server tools, page reader, sample site, and the scripted model for `--demo`
- `app/`: the Flutter app, its manual UI, and the device tools
- `docs/concepts.md`: the ideas behind the design
- `docs/verification.md`: how to run the app on a device and check it
- `Dockerfile`, `docs/deployment.md`: the server as a container, without the app
- `docs/agentic-testing.md`: why and how coding agents test the app

## Commands

```bash
fvm install && fvm flutter pub get                 # set up the workspace
fvm dart analyze                                   # analyze all packages
fvm dart format .                                  # format
(cd packages/conference_contract && fvm dart run build_runner build)  # regenerate the contract
(cd server && fvm dart test)                       # server tests, no API key needed
(cd app && fvm flutter test)                       # app tests
```

## Rules

- Use `fvm flutter` and `fvm dart`. The version is pinned in `.fvmrc`.
- The contract is the source of truth. Do not copy tool names or schemas into `app/` or `server/`. Regenerate after every change, and never edit `*.g.dart`.
- Device tools must wrap functions that the app UI already uses. `askUser` is the only exception, because it is new UI for the agents. Do not write other agent-only logic.
- Keep the agents separate. The importer reads the web and never gets personal data. The planner gets personal data and never reads the web. The app does the hand-over, after the person accepts the agenda.
- Declare device tools on the server with `ai.defineInterrupt`. Answer all interrupts in one resume.
- Check ids, times, and overlaps in code, not only in the prompt. Web pages and device results are untrusted input.
- The server stays stateless. Do not add a session store without updating the docs.
- Never put API keys in `app/` or in git.
- Agent APIs are experimental. Check the installed `genkit` source before you trust docs or memory.
- Keep it small: no extra architecture layers, state management packages, or DI packages.

## AI tools

Claude Code and Antigravity share the skills in `.claude/skills/` and two MCP servers, `dart` and `marionette`. Use `developing-genkit-dart` before you change Genkit code. Never read `.env` files.

After a change that a person can see, check it in the running app (`docs/verification.md`): run, `connect`, use it, look at a screenshot, read `get_logs`, fix, `hot_reload`, and repeat. Then add a test. Say what you saw, and what you did not check.
