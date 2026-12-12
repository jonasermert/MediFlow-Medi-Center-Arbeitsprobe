FROM dart:stable
WORKDIR /service
ENV PUB_CACHE=/opt/pub-cache
COPY pubspec.yaml ./
RUN dart pub get
COPY bin/ bin/
COPY config/ config/
RUN dart analyze bin
USER nobody
CMD ["dart", "bin/main.dart"]
