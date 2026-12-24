# The server alone. Build it from the root of the repository, because the server
# needs packages/conference_contract. See docs/deployment.md.

# Keep the version in step with .fvmrc: Flutter 3.50.4 has Dart 3.14.4.
FROM dart:3.14.4 AS build
WORKDIR /src
COPY . .
# The app is part of the workspace, but it needs Flutter and is not in the image.
RUN sed -i '/^  - app$/d' pubspec.yaml && dart pub get
RUN dart compile exe server/bin/server.dart -o /server

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /server /app/bin/server
EXPOSE 8080
# Arguments go to the server, for example --demo.
ENTRYPOINT ["/app/bin/server"]
