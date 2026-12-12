FROM dart:stable
WORKDIR /service
ENV PUB_CACHE=/opt/pub-cache
COPY pubspec.yaml ./
RUN dart pub get && chmod -R a+rX /opt/pub-cache
COPY bin/ bin/
COPY config/ config/
COPY knowledge/handbook.json knowledge/handbook.json
RUN dart analyze bin
USER nobody
CMD ["dart", "bin/main.dart"]
