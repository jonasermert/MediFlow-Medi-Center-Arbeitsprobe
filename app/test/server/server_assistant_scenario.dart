import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediflow/data/assistant/assistant_api.dart';
import 'package:mediflow/data/auth/session.dart';

import 'session_fixture.dart';

void main() {
  test(
    'the same question follows the current site on the real server',
    () async {
      final desk = ProviderContainer();
      addTearDown(desk.dispose);
      await signInDemo(desk, 'leitung');
      const question = 'Wann wird die Post abgeholt?';
      for (final (site, id, time) in [
        (Site.center, 'M-02', '13:30'),
        (Site.north, 'N-02', '14:30'),
      ]) {
        desk.read(sessionProvider.notifier).switchSite(site);
        final reply = await desk.read(assistantApiProvider)(site, question);
        expect(reply.mode, AnswerMode.search);
        expect(reply.sources.single.id, id);
        expect(reply.sources.single.quotes.join(' '), contains(time));
        expect(reply.sources.single.site, site);
      }
      final answer = await desk.read(assistantApiProvider)(
        Site.north,
        'Wo ist der Bahnhof?',
      );
      expect(answer.mode, AnswerMode.none);
      expect(answer.sources, isEmpty);
    },
  );
}
