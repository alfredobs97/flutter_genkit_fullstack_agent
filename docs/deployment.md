# Deploy the server

The server is ready for a container host such as Google Cloud Run. Only `server/` and `packages/conference_contract/` go into the image. The Flutter app stays out, although it is in the same repository.

> [!WARNING]
> The server has no login. On a public address, anyone can use your Gemini quota and make the server read websites. Add [authentication](concepts.md#authenticate-requests) first, or deploy only `--demo`, which has no key and calls no model.

## Build the image

Run this from the root of the repository, not from `server/`. The contract is outside `server/`, and Docker only sees the folder that you give it.

```bash
docker build --platform linux/amd64 -t lanyard-server .
docker run --rm -p 8080:8080 lanyard-server --demo
```

Two files do the work:

- [`.dockerignore`](../.dockerignore) lets only the server and the packages in. It also keeps `.env` out.
- [`Dockerfile`](../Dockerfile) takes `app` out of the workspace, because the app needs Flutter and the image has only Dart. Then it compiles the server to one file.

## Configuration

A container has no `.env` file, so use environment variables.

| Variable | On a server |
|---|---|
| `GEMINI_API_KEY` | Required without `--demo`. Keep it in a secret store, not in the image |
| `GEMINI_MODEL` | Optional, as on your computer |
| `ALLOWED_ORIGINS` | The addresses of your web app, with commas between them, for example `https://lanyard.example`. Without it, any website can call the server from a browser. Mobile apps ignore it |
| `PORT` | Cloud Run sets it |

## Cloud Run

This deploys the demo. `--source .` builds the `Dockerfile` in Google Cloud, so you do not need Docker.

```bash
gcloud run deploy lanyard-server --source . --region europe-west1 \
  --args=--demo --max-instances 1 --allow-unauthenticated
```

With Gemini, store the key in Secret Manager. Leave out `--allow-unauthenticated` until the server has a login:

```bash
gcloud run deploy lanyard-server --source . --region europe-west1 \
  --set-secrets GEMINI_API_KEY=gemini-api-key:1 --max-instances 2 \
  --no-allow-unauthenticated
```

Then only callers with a Google identity that you choose can use it. The app does not send one, so it cannot connect to this service yet.

Point the app to a public service with its address:

```bash
fvm flutter run --dart-define=SERVER_URL=https://<your service>.run.app
```

## Good to know

- **It stores nothing**, so every instance can answer every request. Each one remembers on its own which models have no quota.
- **It stops in order.** After `SIGTERM` it takes no new requests, finishes the open ones, and ends. Cloud Run waits 10 seconds, and a long import can need more.
- **It refuses requests over 8 MB**, when they say their length.
- **The demo cannot read its sample website** on a public address, because it only accepts local ones. **Load the sample conference** works.
- **Not tested:** we compiled and ran the server with the steps of the `Dockerfile`, but on macOS. We did not build the image or deploy it.
