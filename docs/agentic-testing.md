# Test the app with a coding agent

A coding agent can read your code and run your tests, but it cannot see your app. It does not notice a title that is cut or a button that does nothing.

[Marionette MCP](https://marionette.leancode.co/docs/) closes that gap. It lets the agent see the running app, tap, type, read logs, and hot reload. This page explains how we used it to build Lanyard. For the steps and commands, see [Check the app on a device](verification.md).

## Two kinds of agent

- **The agents in the product:** the importer and the planner, built with Genkit. People who use Lanyard talk to them.
- **The coding agent:** Claude Code or Antigravity. It writes the code, and Marionette is one of its tools.

This page is about the second one. Its loop:

```mermaid
flowchart LR
    A[Change the code] --> B[Hot reload]
    B --> C[Look and use the app]
    C --> D[Read the logs]
    D --> E{Problem?}
    E -- Yes --> F[Fix it] --> B
    E -- No --> G[Add a test]
```

## What each tool is for

| Tool | Good for |
|---|---|
| Widget and integration tests | Checking known behaviour again after every change |
| `dart` MCP server | Analysis, packages, runtime errors, and the widget tree |
| `marionette` MCP server | Using the app like a person, and finding what nobody thought to test |

Marionette does not replace tests. An agent may take a different path each time, so it is not for CI. For every bug it finds, add a test that fails without the fix.

## How it is set up here

**1. The app opens the door, only in debug mode.** This is a shortened part of [`main.dart`](../app/lib/main.dart):

```dart
if (kDebugMode) {
  MarionetteBinding.ensureInitialized(
    MarionetteConfiguration(logCollector: logs).withMaterialUi(),
  );
} else {
  WidgetsFlutterBinding.ensureInitialized();
}
```

The full code also sends `debugPrint` messages and Flutter errors to the logs that the agent reads.

`kDebugMode` is always false in a release build, so the compiler removes that branch. We searched the compiled code of an Android release build and found no trace of Marionette.

**2. The coding agent gets the MCP server.** This entry is in `.mcp.json` for Claude Code and in `.agents/mcp_config.json` for Antigravity:

```json
"marionette": {
  "command": "fvm",
  "args": ["dart", "run", "marionette_mcp@1.1.0"]
}
```

**3. The coding agent gets instructions.** Two official skills in `.claude/skills/` explain how to set up Marionette and how to drive an app. [AGENTS.md](../AGENTS.md) asks the agent to check every visible change in the running app.

## What it found in Lanyard

In December 2026, a coding agent used the app on an Android emulator and an iOS simulator, with the demo server. It imported a conference, planned a day, refused and allowed reminders, stopped the server during a request, and changed the text size.

All tests passed before this session. The agent still found four problems:

| What it saw | Cause | Fix | Test |
|---|---|---|---|
| Android, larger text: "08:30" and "Assistant" broke in the middle | Android 14 and later make big text grow less than small text. We used the scale of a big font to calculate widths | `labelScaleOf` in `layout.dart` | `keeps times and titles on one line with the text of Android` |
| Android: the data in **Under the hood** floated in the centre | `ExpansionTile` centres its content by default | `expandedAlignment: Alignment.topLeft` | `the log shows input and output from the left edge` |
| iOS, normal text: the title "Open another confere…" was cut | The title did not fit on that phone | A `FittedBox` makes it smaller | `shows the whole title of the import on a phone` |
| Android: after a refusal, the demo planner said "The person said no." to that same person | The demo script repeated a note meant for the agent. The fake device in the tests did not send it | The script leaves the note out, and the fake device now sends it | `decides alone after a skip and accepts a refusal` |

Each test failed before its fix and passed after it. Two bugs hid behind tests that were simpler than reality: in text scaling, and in the fake device.

### The second session

The app then got a new visual style, and the agent used it again. The old tests passed, but it found four new problems:

- On a phone, the import page did not cover the area behind the status bar.
- After scrolling up in the chat, a new message left the next question out of view.
- With large text, the round corners of buttons cut the letters.
- With the largest text, words broke in the middle: "Reg-istr-atio-n".

Each one now has a test in `app_test.dart` that failed before the fix.

## What it did not do

- **iOS permission dialog.** It belongs to the system. Marionette can reach it with WebDriverAgent, which we did not install. In the second session a person tapped it, and then a reminder arrived.
- **A run from an editor.** The coding agent called the MCP server through a small script (over stdio), not from Claude Code or Antigravity.
- **Every bug.** A crash in the import dialog was found by a different agent that reviewed the code and tried to break it. Marionette did not find it.

These methods complete each other: tests protect what you know, a review questions the code, and Marionette shows what a person sees.

## Try it yourself

Start a simulator or an emulator, open this repository in Claude Code or Antigravity, and approve the MCP servers. Demo mode needs no API key. The journeys are tested, but we have not run these exact prompts from an editor yet.

**Follow a journey:**

> Start the demo server and run the app on the open simulator. Connect with Marionette and do journeys 1 to 3 of docs/verification.md. Show me a screenshot after each one, and tell me if the logs have errors.

Expect two starred talks that clash, an imported two-day agenda, and a planned day with six stars.

**Look for problems:**

> Run the app in demo mode with large text (docs/verification.md has the commands). Look at every tab with Marionette and list what is cut or hard to read. Do not change code. Set the text size back at the end.

Expect a list. Check it yourself, because an agent can miss things or be wrong.

## Make your app easy to drive

- **Name your controls.** Give icon buttons a tooltip and custom controls a semantic label. Agents and screen readers find them by name.
- **Have a demo mode.** When answers are predictable, a strange result is a bug.
- **Show the state.** "6 reminders set." is easier to check than a silent success.
- **Log errors.** Check once, with an error you cause, that `get_logs` shows it. Our first setup missed Flutter errors, so its empty logs proved nothing.

## Learn more

Marionette docs: [set up](https://marionette.leancode.co/docs/configure/), [drive an app](https://marionette.leancode.co/docs/drive/), [system dialogs](https://marionette.leancode.co/docs/native/), and [source code](https://github.com/leancodepl/marionette_mcp). See also the [Dart and Flutter MCP server](https://docs.flutter.dev/ai/mcp-server).
