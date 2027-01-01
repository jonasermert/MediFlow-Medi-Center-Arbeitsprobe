FROM dart:stable AS review
WORKDIR /review
COPY bin/handbook.dart bin/handbook.dart
COPY tool/handbook/handbook_edit.dart tool/handbook/handbook_edit.dart
COPY editorial/versions.json editorial/versions.json
COPY knowledge/handbook.json knowledge/handbook.json
RUN dart tool/handbook/handbook_edit.dart check

FROM dart:stable
WORKDIR /service
ENV PUB_CACHE=/opt/pub-cache
COPY pubspec.yaml pubspec.lock ./
RUN dart pub get --enforce-lockfile && chmod -R a+rX /opt/pub-cache
COPY bin/ bin/
COPY config/ config/
COPY --from=review /review/knowledge/handbook.json knowledge/handbook.json
RUN dart analyze bin
USER nobody
CMD ["dart", "bin/main.dart"]
