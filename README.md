<div align="center">

<img src="docs/images/icon.webp" width="96" alt="The Lanyard icon">

# Lanyard

**A full-stack AI agent with Flutter and [Genkit](https://genkit.dev), in Dart from end to end.**

The agent runs on a server. When it needs your phone, it uses the same functions as your buttons.

![Flutter 3.50](https://img.shields.io/badge/Flutter-3.50-027DFD?logo=flutter&logoColor=white)
![Genkit for Dart 1.0](https://img.shields.io/badge/Genkit_Dart-1.0_experimental-F9C74F)
![Runs without an API key](https://img.shields.io/badge/API_key-optional-A3F7B5)
[![MIT licence](https://img.shields.io/badge/licence-MIT-B8B8FF)](LICENSE)

[Try it](#try-it-in-chrome-without-a-key) · [How it works](#the-main-idea) · [The code in four steps](#the-code-in-four-steps) · [Concepts](docs/concepts.md)

</div>

![Lanyard on a wide screen: a grid of rooms and times, with the starred talks marked, next to the assistant asking for permission to set reminders](docs/images/desktop.png)

## What it does

Lanyard plans your day at a conference. You can do everything by hand, or ask for it.

<table>
<tr>
<th width="25%">1. Import</th>
<th width="25%">2. Decide</th>
<th width="25%">3. Approve</th>
<th width="25%">4. Go</th>
</tr>
<tr>
<td><img src="docs/images/step_import.webp" width="100%" alt="The importer has read two pages of a website and asks which day to import"></td>
<td><img src="docs/images/step_ask.webp" width="100%" alt="The assistant shows two talks that overlap and asks which one you prefer"></td>
<td><img src="docs/images/step_approve.webp" width="100%" alt="The assistant asks for permission to set reminders for six talks"></td>
<td><img src="docs/images/step_my_day.webp" width="100%" alt="My Day shows six saved talks, no clashes, and six reminders"></td>
</tr>
<tr>
<td valign="top">An agent reads the website of a conference and finds the agenda.</td>
<td valign="top">Another agent plans your day. When two good talks clash, it asks you.</td>
<td valign="top">It stars talks at once, with Undo. Reminders need your permission.</td>
<td valign="top">The plan is in the app, next to what you added by hand.</td>
</tr>
</table>

*All the images show demo mode: the model is scripted, and the agents and tools are real.*

## Try it in Chrome without a key

You need [FVM](https://fvm.app/documentation/getting-started/installation) and Chrome.

```bash
git clone https://github.com/alfredobs97/flutter_genkit_fullstack_agent.git
cd flutter_genkit_fullstack_agent
fvm install
fvm flutter pub get
fvm dart run server/bin/server.dart --demo
```

In a second terminal:

```bash
cd app
fvm flutter run -d chrome
```

Tap **Load the sample conference**, open the assistant, and write `Plan my day`.

> [!WARNING]
> This is an educational project, not a product. There is no hosted backend and no login, so run it on your own computer. If you want to deploy the server, read [this](docs/deployment.md) first. The Genkit agents API is **experimental**: this code was written for `genkit` 1.0.3, and a minor release can break it.

New to these ideas? Read the [concepts guide](docs/concepts.md).

## The main idea

**Do not rewrite your app for AI. Expose what it already does.**

When an agent needs something from the device, the app calls the same Dart function that a button calls. The agent is one more user of the app.

| What you do in the UI | Shared code in `ConferenceStore` | Device tool | Type |
|---|---|---|---|
| See your interests, stars, and commitments | `aboutMe`, `favoriteTalkIds`, `commitments` | `readMyDay` | Sense: runs at once |
| Tap the star on a talk | `updateFavorites(add:, remove:)` | `updateFavorites` | Act: runs at once, with Undo |
| Tap **Remind me** | `scheduleReminders(talkIds, minutesBefore:)` | `scheduleReminders` | Approve: asks first |
| Answer a question in the chat | None. This is new UI | `askUser` | Ask: waits for you |

The server **declares** these tools, and the app **runs** them.

## Why use an agent here?

Filtering by room, starring a talk, and finding overlaps are normal code, and they stay normal code. An agent helps with the parts that are hard to write as rules:

- **Every conference site is different**, and the agenda is often on another page.
- **Goals are vague.** "I'm new to Flutter, I like AI, and I want to meet people" is not a filter.
- **Good talks clash.** Sometimes the right step is to ask you.
- **The work needs both sides.** Websites are read on the server. Your commitments are on the device.

With one conference and a clean JSON feed, a few `if` statements would be faster, cheaper, and predictable. See [when not to use an agent](docs/concepts.md#when-not-to-use-an-agent).

## Architecture

- The **importer** reads the website and publishes the agenda. It has no tool to read your personal data.
- The **planner** plans the day with you. It has no tool to read websites.
- The **app** connects them. It shows you the imported agenda, stores it when you accept it, and starts the planner with it.

```mermaid
flowchart LR
    person([Person])
    subgraph phone["Flutter app"]
        ui["Manual UI and chat"]
        fns["App functions<br/>agenda, favorites,<br/>commitments, reminders"]
        saved[("Local storage")]
    end
    subgraph server["Dart server, stores nothing"]
        importer["Importer agent<br/>fetchPage, publishAgenda"]
        planner["Planner agent<br/>getAgenda, proposePlan"]
    end
    site["Conference website"]
    model["Gemini, or the demo script"]

    person <--> ui
    ui <--> fns
    fns <--> saved
    importer -- "reads" --> site
    ui -- "website address" --> importer
    importer -- "agenda" --> fns
    fns -- "agenda, results of device tools" --> planner
    planner -- "plan, requests for device tools" --> fns
    importer <--> model
    planner <--> model
```

The guide explains [why there are two agents](docs/concepts.md#why-two-agents) and shows [the import step by step](docs/concepts.md#how-one-importer-handles-many-websites).

### One planning request

This is a typical path. The model chooses the steps, so yours can be different.

```mermaid
sequenceDiagram
    actor P as Person
    participant A as Flutter app
    participant S as Planner agent
    participant M as Model

    P->>A: Plan my day. I must leave at 15:30
    A->>S: sendStream with the message and the stored agenda
    S->>M: History and tools
    M-->>S: Call getAgenda and readMyDay
    Note over S: getAgenda runs on the server.<br/>readMyDay is an interrupt, so the turn pauses
    S-->>A: Response with an interrupt
    A->>A: Read interests, favorites, commitments
    A->>S: resumeStream with the result
    opt Two good talks clash
        M-->>S: Call askUser
        S-->>A: Response with an interrupt
        A->>P: Which one do you prefer?
        P-->>A: Choose, type, or skip
        A->>S: resumeStream with the answer
    end
    M-->>S: Call proposePlan
    Note over S: Code checks ids and overlaps.<br/>If there are problems, the model tries again
    M-->>S: Call updateFavorites and scheduleReminders
    S-->>A: Plan as state, and two interrupts
    A->>A: Star the talks and offer Undo
    A->>P: Allow these reminders?
    P-->>A: Allow or deny
    A->>S: resumeStream with both results
    M-->>S: Short summary
    S-->>A: Final text and session
```

No connection stays open while you decide. Each resume is a new request.

## Run it

### Without a server

The manual app needs no server. From `app/`, run `fvm flutter run` and tap **Load the sample conference**. You can search, filter, star talks, add commitments, and set reminders.

The project has Android, iOS, macOS, and web targets. **Reminders need Android, iOS, or macOS.** On the web, the app says that it cannot schedule them, and the agent receives that answer too.

### With the demo server

`--demo` replaces only the model. The agents, tools, checks, questions, and approvals are the real ones. The script imports only the sample website and understands a few English phrases:

| Say this | Before you say it |
|---|---|
| `Plan my day` or `I must leave at 15:30` | Load a conference |
| `Show me a rejected plan` | Load a conference |
| `Which talks are about testing?` | Load a conference |
| `Remove keynote` | Have the keynote in your plan or your stars |
| `Remind me 15 minutes before` | Have a plan or some stars |

Then open the **Assistant** and tap its **Under the hood** button to see each step and who did it: the server, the device, or you.

![The Under the hood log: each step of the planner, labelled Server, Device or You](docs/images/under_the_hood.png)

### With Gemini

[Add your key](#bring-your-own-api-key), then run the same command without `--demo`, from the repo root:

```bash
fvm dart run server/bin/server.dart
```

In VS Code or Antigravity, open the repo root and choose **App + demo server** or **App + Gemini server** in Run and Debug.

### Connect the app to the server

| Where the app runs | Server address | What to do |
|---|---|---|
| Web, macOS, iOS simulator | `http://localhost:8080` | Nothing |
| Android emulator | `http://10.0.2.2:8080` | Nothing |
| Physical phone | `http://<LAN IP of your computer>:8080` | Pass `SERVER_URL` |

For a phone, use the same Wi-Fi network and find your computer's IP address (on macOS: `ipconfig getifaddr en0`). Then, from `app/`:

```bash
fvm flutter run --dart-define=SERVER_URL=http://192.168.1.20:8080
```

If it does not connect, check your firewall. On iOS, also accept the local network permission.

### Import a website

Start with **Read the sample website**. The server hosts it, and its agenda is not on the first page. With Gemini, you can also paste a real address and tap **Read the agenda**. If a conference is already open, use **Open another conference** first. Nothing is stored until you tap **Use this agenda**.

| Conference | Why try it |
|---|---|
| `https://flutterconf.es/2026` | Small. Only the morning is in the HTML, because the afternoon tab needs JavaScript |
| `https://2026.djangocon.us/schedule/` | Several days, with exact times |
| `https://io.google/2026/` | **Expected to fail.** The page needs JavaScript, and the importer should say so |

In December 2026 we imported the first two with Gemini. DjangoCon gave all 79 sessions with the right times, and FlutterConf gave the 8 of the morning. We did not run Google I/O with Gemini. The guide has [the results](docs/concepts.md#runs-with-gemini) and [more sites](docs/concepts.md#survey-of-real-websites). Compare the result with the website before you rely on it.

## Bring your own API key

1. Create a key in [Google AI Studio](https://aistudio.google.com/apikey) ([official guide](https://ai.google.dev/gemini-api/docs/api-key)).
2. Copy `server/.env.example` to `server/.env` and write your key there. Git ignores `.env`, and the server reads it by itself.

| Variable | Default | Use |
|---|---|---|
| `GEMINI_API_KEY` | None | Required, except with `--demo` |
| `GEMINI_MODEL` | Four models, see below | One model, or several with commas between them, in order |
| `PORT` | `8080` | Another port. Change `SERVER_URL` to match |
| `ALLOWED_ORIGINS` | `*` | The websites that can call the server from a browser, with commas between them |

- **Why on the server?** Anyone who has your app can extract a key from it, even one passed with `--dart-define`.
- **Which model answers?** The first one that can: `gemini-4-hydrogen`, `gemini-helium`, `gemini-3.8-flash`, then `gemini-3.5-flash-lite`. All had a free tier in December 2026. When one has no quota left, is overloaded, or says nothing for 45 seconds, [the next one takes over](docs/concepts.md#several-models-in-a-chain). The server log shows which one answered.
- **What are the free limits?** Google shows those of your project only in [AI Studio](https://aistudio.google.com/rate-limit). Flash-Lite usually has the largest quota, so it is the last resort. To save quota from the start, set `GEMINI_MODEL=gemini-3.5-flash-lite`.
- **How many requests?** In our runs, an import took 3 to 8 model calls and a plan 4 or 5. Each one counts towards your quota.
- **What does it cost?** Usage goes to your Google account and may cost money. One request can need several model calls. Check the [official pricing](https://ai.google.dev/gemini-api/docs/pricing).
- **What is sent to Gemini?** The text of the pages that the importer reads, your chat, the agenda, the plan, and the results of the device tools. That includes the interests, favorites, and commitments from `readMyDay`. Read the [Gemini API terms](https://ai.google.dev/gemini-api/terms), and do not enter anything sensitive.
- **Another provider?** Change the plugin, the model, and the key check in [`server/bin/server.dart`](server/bin/server.dart), for example to [`genkit_anthropic`](https://pub.dev/packages/genkit_anthropic) or [`genkit_openai`](https://pub.dev/packages/genkit_openai). The app does not change.

### Things to ask Gemini

These need a real model and the sample conference. The second column is what the agent is designed to do. We ran the first and the last one: see [what happened](docs/concepts.md#runs-with-gemini).

| Say this | What to look for |
|---|---|
| "I must leave at 15:30 and I want to meet people." | Two wishes that compete: the best session for meeting people starts at 15:20 |
| "I want the testing workshop and the talk about prompt injection." | They overlap. The planner should say so or ask |
| "Swap the 11:50 talk for something easier." | It changes the plan it already has |
| "Add a talk about Rust at noon." | It should refuse, because no such talk exists |

## The code in four steps

### 1. Define: an agent is a prompt, tools, and typed state

From [`planner_agent.dart`](server/lib/src/planner/planner_agent.dart):

```dart
ai.defineAgent(
  name: 'planner',
  description: 'Plans a conference day with the person.',
  model: model,
  system: _system,
  tools: [...definePlannerTools(ai), askUser, ...definePersonalTools(ai)],
  use: [retry()],
  // No `store` here either: the app keeps the conversation and the state.
  stateSchema: PlannerState.$schema,
  // Model calls in one request. Every device tool starts a new request.
  maxTurns: 10,
);
```

And [`server.dart`](server/lib/src/server.dart) gives each agent an address:

```dart
final router = GenkitRouter()
  ..addAgent(importer, path: importerAgentPath)
  ..addAgent(planner, path: plannerAgentPath);
```

### 2. Declare: the server describes a tool it cannot run

From [`device_tools.dart`](server/lib/src/device_tools.dart). There is no function body:

```dart
ai.defineInterrupt(
  name: DeviceTools.updateFavorites,
  description:
      'Star or unstar talks in the app. Runs at once and the person can undo '
      'it.',
  inputSchema: UpdateFavoritesInput.$schema,
  outputSchema: UpdateFavoritesOutput.$schema,
),
```

### 3. Execute: the app calls a function it already has

The star button, from [`star_button.dart`](app/lib/ui/programme/star_button.dart):

```dart
void toggleStar(ConferenceStore store, Talk talk) => store.isFavorite(talk.id)
    ? store.updateFavorites(remove: [talk.id])
    : store.updateFavorites(add: [talk.id]);
```

The device tool, from [`device_tool_runner.dart`](app/lib/agent/device_tool_runner.dart):

```dart
Map<String, dynamic> _updateFavorites(UpdateFavoritesInput input) {
  final change = store.updateFavorites(add: input.add, remove: input.remove);
  if (change.added.isNotEmpty || change.removed.isNotEmpty) {
    show(FavoritesUpdate(change));
  }
  return UpdateFavoritesOutput(
    favoriteTalkIds: store.favoriteTalkIds.toList(),
    unknownIds: change.unknown.toList(),
  ).toJson();
}
```

### 4. Resume: the app sends the results back

From [`agent_runner.dart`](app/lib/agent/agent_runner.dart). This loop is the center of the pattern:

```dart
var response = await _listen(chat, chat.sendStream(text: message), run);

for (var round = 0; response.interrupts.isNotEmpty; round++) {
  if (round == maxRounds) throw const _TooManyRounds();
  // One response can hold several interrupts. Answer all of them at once.
  final answers = <ToolResponsePart>[];
  for (final interrupt in response.interrupts) {
    _log(Actor.server, 'Paused, needs ${interrupt.name}');
    final output = await _device.run(interrupt.name, interrupt.input);
    _stopIfCancelled(run);
    answers.add(interrupt.respond(output));
  }
  // The stream can lose its last chunks and leave the state of `chat`
  // behind, so continue from the state of the response instead.
  chat = _agent.chat(state: response.raw.state);
  response = await _listen(chat, chat.resumeStream(respond: answers), run);
}
```

## Where to look first

1. [`device_tools.dart` in the contract](packages/conference_contract/lib/src/device_tools.dart): what the two sides agree on.
2. [`conference_store.dart`](app/lib/data/conference_store.dart): a normal Flutter store. It never calls an agent. It only stores the plan that one proposes.
3. [`device_tool_runner.dart`](app/lib/agent/device_tool_runner.dart): the small layer between the two.
4. [`agent_runner.dart`](app/lib/agent/agent_runner.dart): the loop. [`agents.dart`](app/lib/agent/agents.dart): the hand-over.
5. [`importer_agent.dart`](server/lib/src/importer/importer_agent.dart) and [`planner_agent.dart`](server/lib/src/planner/planner_agent.dart): the prompts.
6. [`server.dart`](server/lib/src/server.dart): how both agents are served over HTTP.

```text
.
├── Dockerfile                      The server and the contract, without the app
├── packages/conference_contract/   Shared tool names, schemas, state, and sample data
├── server/
│   ├── bin/server.dart             Entry point: key, model, port
│   ├── lib/src/
│   │   ├── server.dart             Serves both agents and the sample website
│   │   ├── device_tools.dart       Tools declared here, run by the app
│   │   ├── model_chain.dart        Tries the next model when one cannot answer
│   │   ├── importer/
│   │   │   ├── importer_agent.dart The agent that reads websites
│   │   │   └── importer_tools.dart fetchPage and publishAgenda
│   │   ├── planner/
│   │   │   ├── planner_agent.dart  The agent that plans the day
│   │   │   ├── planner_tools.dart  getAgenda and proposePlan
│   │   │   └── plan_checker.dart   Finds overlaps in a plan, in code
│   │   ├── web/
│   │   │   ├── page_fetcher.dart   Downloads public pages safely
│   │   │   └── page_text.dart      Turns HTML and JSON into compact text
│   │   └── demo/                   Scripted model for --demo; skip it when learning
│   └── test/                       Tests, no key needed
├── app/lib/
│   ├── data/                       What the app can do, with or without an agent
│   ├── agent/                      The hand-over, the loop, and the device tools
│   └── ui/
│       ├── home/                   Arranges the panes for each window size
│       ├── programme/              The agenda, My Day, and the talks
│       ├── assistant/              The chat, its cards, and Under the hood
│       ├── import/                 From a web address to an agenda
│       └── design/                 Theme, layout, and shared widgets
└── docs/                           The ideas behind the design, and how to check the app
```

| Phone | Open foldable |
|---|---|
| <img src="docs/images/phone.png" width="260" alt="The agenda as a grid with a colour per room, and stars on the talks of the day"> | <img src="docs/images/foldable.webp" width="520" alt="The agenda on the left of the hinge and the assistant on the right"> |

*Demo mode: scripted model, real agents and tools.* Flutter reports folds and hinges only on Android. Elsewhere, the layout adapts to the window size.

## Limitations

- **Few runs with Gemini.** We tried [three websites and one day](docs/concepts.md#runs-with-gemini) mostly with one model, and not from the app itself. Demo mode and the tests use scripted models.
- **No JavaScript rendering**, and 400 sessions at most per conference.
- **No login or rate limits.**
- **Android reminders can be late**, by up to an hour. Lanyard does not ask for the permission for exact alarms.
- **The model can be wrong.** Code checks ids, dates, and overlaps, not whether a talk was read correctly.
- **Web pages are untrusted.** Two agents reduce the damage of a hostile page but do not remove it.
- **Respect other people's websites.** Check their terms, and do not republish their content.

The guide explains [each limit](docs/concepts.md#current-limits).

## Code with an AI agent

The repository is set up for Claude Code (2.1.277 or later) and Antigravity. Open the root folder, trust it, and approve the `dart` and `marionette` MCP servers if you are asked. Both share the rules in [AGENTS.md](AGENTS.md), the MCP servers, and a few official skills ([sources and licences](.claude/THIRD_PARTY_SKILLS.md)).

With [Marionette](https://github.com/leancodepl/marionette_mcp), your coding agent can also use the running app in debug mode: see the screen, tap, type, and read logs. Read [how we used it to find bugs that the tests missed](docs/agentic-testing.md), with prompts to try. [Check the app on a device](docs/verification.md) has the steps and journeys.

## Learn more

- [Concepts](docs/concepts.md): the ideas behind full-stack agents
- [Test the app with a coding agent](docs/agentic-testing.md): Marionette MCP, a real case, and tips for your own app
- [Check the app on a device](docs/verification.md): the practical checklist
- [Deploy the server](docs/deployment.md): the container, without the app

## License

[MIT](LICENSE)
