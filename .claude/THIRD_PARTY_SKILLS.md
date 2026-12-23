# Third-party skills

The folders in `.claude/skills/` are unmodified copies of official skills. `skills-lock.json` records the source and commit of each one. The full licence texts are in `third_party_licenses/`.

| Skills | Source | Licence |
|---|---|---|
| `developing-genkit-dart` | [google/skills](https://github.com/google/skills) | Apache-2.0 |
| `flutter-add-widget-test`, `flutter-build-responsive-layout`, `flutter-fix-layout-issues` | [flutter/agent-plugins](https://github.com/flutter/agent-plugins) | BSD-3-Clause |
| `dart-run-static-analysis`, `dart-use-pattern-matching` | [dart-lang/skills](https://github.com/dart-lang/skills) | BSD-3-Clause |
| `marionette-flutter-drive-app`, `marionette-flutter-setup` | [leancodepl/marionette_mcp](https://github.com/leancodepl/marionette_mcp) | Apache-2.0 |

Claude Code reads this folder directly. Antigravity reads the same folder through `.agents/skills.json`, so there is only one copy.

To update, run this from the repository root and review the diff before you commit. Skills are instructions that your agent will follow.

```bash
npx skills update --project
```
