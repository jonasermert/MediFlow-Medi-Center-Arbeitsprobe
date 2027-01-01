import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/auth/session.dart';
import '../presentation/screen.dart';
import 'server_login.dart';
import '../sync/system_status.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginState();
}

class _LoginState extends ConsumerState<LoginScreen> {
  Site site = Site.center;
  Role role = Role.reception;
  @override
  Widget build(BuildContext context) {
    if (ref.watch(serverModeProvider)) return const ServerLogin();
    final theme = Theme.of(context);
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
                        "assets/mediflow.png",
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
                  const Text('Praxisorganisation · Lokale Demo'),
                  const SizedBox(height: 32),
                  DropdownButtonFormField<Site>(
                    initialValue: site,
                    decoration: const InputDecoration(labelText: 'Standort'),
                    items: [
                      for (final s in Site.values)
                        DropdownMenuItem(value: s, child: Text(s.label)),
                    ],
                    onChanged: (s) => setState(() => site = s!),
                  ),
                  const SizedBox(height: 20),
                  SegmentedButton<Role>(
                    segments: [
                      for (final r in const [Role.reception, Role.guest])
                        ButtonSegment(value: r, label: Text(r.label)),
                    ],
                    selected: {role},
                    onSelectionChanged: (v) => setState(() => role = v.first),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    role == Role.guest
                        ? 'Nur ansehen'
                        : 'Ansehen und bearbeiten',
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () =>
                        ref.read(sessionProvider.notifier).login(site, role),
                    child: const Text('Demo starten'),
                  ),
                  const SizedBox(height: 8),
                  const PresentationButton(),
                  const SizedBox(height: 12),
                  const Text(
                    'Nur erfundene Daten verwenden. Die Rollenwahl ist keine sichere Anmeldung.',
                  ),
                  const StatusFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
