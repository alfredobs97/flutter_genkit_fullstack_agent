# Check the app on a device

This page is for coding agents (Claude Code and Antigravity) and for people. It shows how to run Lanyard, use it like a person, and check a change with your own eyes.

[Marionette](https://github.com/leancodepl/marionette_mcp) is an MCP server that lets a coding agent see the running app, tap, type, and read logs. It is a development tool. It is not one of the two agents of the app, and it only starts in debug mode. [Test the app with a coding agent](agentic-testing.md) explains why we use it and what it found.

## Start

You need an iOS simulator or an Android emulator that is already running.

1. Start the demo server from the repository root. It needs no API key.

   ```bash
   fvm dart run server/bin/server.dart --demo
   ```

2. Start the app in a second terminal and keep it running. `fvm flutter devices` shows the device ids.

   ```bash
   cd app
   fvm flutter run -d <device id>
   ```

3. Copy the address after `A Dart VM Service on ... is available at:`.
4. Call the Marionette tool `connect` with `uri` set to that address and `required_ui_libraries` set to `["material_ui"]`. The answer must say `UI integrations: configured`.

The app finds the server by itself: at `localhost` from the iOS simulator, and at `10.0.2.2` from the Android emulator.

The `marionette` server is in `.mcp.json` and `.agents/mcp_config.json`. You do not install anything: `dart run` downloads it the first time. Its version must be the same as `marionette_flutter` in `pubspec.lock`, so update both together.

## Use the tools

| To do this | Use |
|---|---|
| See the screen | `take_screenshots`, `get_interactive_elements` |
| Tap a button, tab, or chip | `tap` with its `text` |
| Tap an icon | `tap` with its tooltip as `text`, for example `Add Slivers Without Tears to favorites` |
| Write in a field | `tap` with `type: TextField`, then `enter_text` with `focused_element: true` |
| Write in a second field on the same screen | `tap` with `coordinates`, then `enter_text` as above |
| Find text further down | `scroll_to` with its `text` |
| Read errors | `get_logs`. It has Flutter errors and `debugPrint`, not the logs of the server |
| Use a system dialog | See [System dialogs](#system-dialogs) |
| Apply a change | `hot_reload`, or `hot_restart` after a change in `main()` |

- If a tap does nothing, look at the start of `get_interactive_elements`. It warns when a system dialog or the lock screen covers the app.
- Icons are found by their tooltip. Give every new icon button a tooltip, not a key for tests.
- After a full stop and start of the app, call `connect` again with the new address.

### System dialogs

Marionette sees the Flutter app. The permission dialog for notifications belongs to the system.

- **Android:** put `adb` on your `PATH`. Call `native_connect` with `platform: android` and `serial`, then `native_tap`. The first time, Marionette installs a small helper on the emulator.
- **iOS:** `native_connect` needs [WebDriverAgent](https://marionette.leancode.co/docs/native/), which you build once. Without it, a person must tap the dialog. It covers `simctl` screenshots until then, but `take_screenshots` still shows the app.

## Journeys

Use a normal phone size. After each journey, check that `get_logs` shows no errors.

| # | Steps | Expected result |
|---|---|---|
| 1 | Tap **Load the sample conference**. Star `Your First Full-Stack Agent` and `Workshop: Testing Widgets for Real`. | Both show "Clash". **My Day** shows both, with "Clashes with" and the name of the other, and counts two clashes. |
| 2 | Tap **Open another conference**, then **Read the sample website**. Answer **All days**. Tap **Use this agenda**. | "Imported 28 sessions over 2 days", then the agenda with two days. |
| 3 | In **Assistant**, send `Plan my day. I like AI and must leave at 15:30`. Choose **Day 1**, then one of the two talks that overlap. | A card says how many talks the assistant added. The badge on **My Day** shows 6. |
| 4 | Tap **Don't allow**. Then send `Remind me 15 minutes before`, tap **Allow**, and allow it in the system dialog. | First "You said no". Then "6 reminders set." |
| 5 | Tap **Undo** in the card of the assistant. | "Not in effect any more". The stars and reminders of that change are gone. |
| 6 | Tap **Under the hood**, then a step with an arrow. | Steps marked SERVER, DEVICE, or YOU. The open step shows its input and output. |
| 7 | Star a talk, add a commitment, and write something in **About me**. Stop the app and open it again. | Everything is still there. The chat is empty, because the app does not store it. |
| 8 | Send `Plan my day`. Stop the server while the question is open, and answer. Start the server and tap **Try again**. | "The agent server is not reachable", with the command to start it. Then the question comes back. |
| 9 | Set large text and dark mode and look at every tab. Set them back. | Text wraps between words, and nothing is cut or covered. |
| 10 | Only on an Android foldable: write half an answer to a question, then run `adb emu posture 3`, `2`, and `1`. | The question and your text are still there in every posture. |

## Useful commands

| To do this | iOS simulator | Android emulator |
|---|---|---|
| Large text | `xcrun simctl ui booted content_size accessibility-large` | `adb shell settings put system font_scale 2` |
| Normal text | `xcrun simctl ui booted content_size large` | `adb shell settings put system font_scale 1` |
| Dark mode | `xcrun simctl ui booted appearance dark` | `adb shell cmd uimode night yes` |
| Light mode | `xcrun simctl ui booted appearance light` | `adb shell cmd uimode night no` |
| Stop the app | `xcrun simctl terminate booted dev.alfredobs97.lanyard` | Go to the home screen, then `adb shell am kill dev.alfredobs97.lanyard` |
| Open the app | `xcrun simctl launch booted dev.alfredobs97.lanyard` | `adb shell am start -n dev.alfredobs97.lanyard/.MainActivity` |
| Count the reminders | No command | `adb shell "dumpsys alarm \| grep -c 'dev.alfredobs97.lanyard}'"` |

With more than one device, use the device id instead of `booted`, and add `-s <device id>` to `adb`.

On Android, also try `font_scale 1.3`. Android does not scale all text sizes equally, so problems can appear there and not at 2.

## What was tested

In December 2026, with the demo server and the current visual style. On iOS we looked at the main screens and dialogs in light and dark. On Android, journeys 1 to 5 ran in light mode only:

| Journey | iOS 27.0 simulator (iPhone 18 Pro) | Android emulator (Pixel Fold, API 37) |
|---|---|---|
| 1, 2, 3 | Passed | Passed, closed like a phone |
| 4 | Passed. A person tapped the system dialog. One reminder arrived on time | Passed. Six reminders were scheduled, but we did not wait for one |
| 5 | Stars passed. Reminders were not set when we tapped **Undo** | Passed |
| 6, 7, 8 | Passed | Not repeated with this style |
| 9 | Passed, up to the largest text of iOS | Passed for the three tabs at 1.3, and for the chat and dialogs at 2, in dark mode |
| 10 | Does not apply | Not repeated with this style |

- **On-screen keyboard:** on iOS we checked the search, a question, and the chat. On Android we checked the import form, a question, the chat, and both dialogs. Nothing was hidden.
- **Before the new style:** journeys 6 to 10 passed on Android, and reminders arrived there, but they can be late.
- **With Gemini:** both agents ran through a script, not through the app. See [Runs with Gemini](concepts.md#runs-with-gemini).
- **Not tested:** physical phones.
