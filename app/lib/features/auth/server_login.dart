import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/sync/demo_http.dart';
import '../../data/auth/session.dart';
import '../presentation/screen.dart';
import '../sync/system_status.dart';

class ServerLogin extends ConsumerStatefulWidget {
  const ServerLogin({super.key});

  @override
  ConsumerState<ServerLogin> createState() => _ServerLoginState();
}

class _ServerLoginState extends ConsumerState<ServerLogin> {
  final _name = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_name.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Bitte Benutzername und Passwort eingeben.');
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await ref
          .read(sessionProvider.notifier)
          .authenticate(_name.text, _password.text);
    } on AccessDenied {
      _error = 'Anmeldung fehlgeschlagen. Bitte Zugangsdaten prüfen.';
    } catch (_) {
      _error = 'Keine Verbindung zur Praxis. Bitte erneut versuchen.';
    } finally {
      if (mounted) {
        _password.clear();
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notice = ref.watch(sessionProvider).notice;
    final message = _error ?? notice;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/mediflow.png',
                        width: 64,
                        height: 64,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'MediFlow',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text('Praxiszugang · Server-Demo'),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _name,
                    enabled: !_busy,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Benutzername',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _password,
                    enabled: !_busy,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: 'Passwort',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: TextStyle(
                          color: _error == null
                              ? theme.colorScheme.primary
                              : theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              semanticsLabel: 'Anmeldung läuft',
                            ),
                          )
                        : const Text('Anmelden'),
                  ),
                  const SizedBox(height: 8),
                  PresentationButton(enabled: !_busy),
                  const SizedBox(height: 12),
                  const Text(
                    'Dein Demokonto bestimmt Rolle und Standort. Die Sitzung endet nach 30 Minuten.',
                  ),
                  StatusFooter(enabled: !_busy),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
