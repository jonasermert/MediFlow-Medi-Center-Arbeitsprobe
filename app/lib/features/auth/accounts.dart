import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/auth/accounts.dart';
import '../../data/auth/session.dart';

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.canManageAccounts) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: Text('Nur für die angemeldete Praxisleitung.'),
        ),
      );
    }
    void edit([ManagedAccount? account]) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => _AccountForm(account: account)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Konten und Rechte'),
        actions: [
          IconButton(
            tooltip: 'Neu laden',
            onPressed: () => ref.invalidate(accountsProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ref
              .watch(accountsProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(accountsProvider),
                    child: const Text('Konten erneut laden'),
                  ),
                ),
                data: (items) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    FilledButton.icon(
                      onPressed: () => edit(),
                      icon: const Icon(Icons.person_add_outlined),
                      label: const Text('Konto anlegen'),
                    ),
                    const SizedBox(height: 16),
                    for (final account in items)
                      Card.filled(
                        child: ListTile(
                          title: Text(account.username),
                          subtitle: Text(
                            '${account.role.label} · ${account.site?.label ?? "Beide Standorte"}\n'
                            '${account.active ? "Aktiv" : "Deaktiviert"}'
                            '${account.username == session.grant!.username ? " · Eigenes Konto" : ""}',
                          ),
                          trailing: account.username == session.grant!.username
                              ? null
                              : const Icon(Icons.edit_outlined),
                          onTap: account.username == session.grant!.username
                              ? null
                              : () => edit(account),
                        ),
                      ),
                  ],
                ),
              ),
        ),
      ),
    );
  }
}

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm({this.account});
  final ManagedAccount? account;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  final _form = GlobalKey<FormState>();
  final _secret = TextEditingController();
  late String _name = widget.account?.username ?? '';
  late Role _role = widget.account?.role ?? Role.guest;
  late Site _site = widget.account?.site ?? Site.center;
  late bool _active = widget.account?.active ?? true;
  bool _saving = false;
  bool _stale = false;
  String? _error;

  @override
  void dispose() {
    _secret.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _stale || !_form.currentState!.validate()) return;
    if (!ref.read(sessionProvider).canManageAccounts) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(directoryProvider).save((
        username: _name,
        role: _role,
        site: _role == Role.manager ? null : _site,
        active: _active,
        revision: widget.account?.revision ?? 0,
      ), password: widget.account == null ? _secret.text : null);
      if (!mounted) return;
      ref.invalidate(accountsProvider);
      Navigator.of(context).pop();
    } on AccountConflict catch (e) {
      if (!mounted) return;
      ref.invalidate(accountsProvider);
      setState(() {
        _stale = !e.duplicate;
        _error = e.duplicate
            ? 'Dieser Name ist bereits vergeben.'
            : 'Das Konto wurde geändert. Bitte zurückgehen und neu öffnen.';
      });
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Speichern fehlgeschlagen. Bitte die Konten neu laden.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(sessionProvider).canManageAccounts) {
      return const SizedBox.shrink();
    }
    final create = widget.account == null;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(create ? 'Konto anlegen' : _name)),
        body: SafeArea(
          child: Form(
            key: _form,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (create) ...[
                      TextFormField(
                        enabled: !_saving,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'Kontoname',
                          helperText: '3–32 Zeichen, a–z, 0–9, _ oder -',
                        ),
                        onChanged: (value) => _name = value.trim(),
                        validator: (_) =>
                            RegExp(r'^[a-z][a-z0-9_-]{2,31}$').hasMatch(_name)
                            ? null
                            : 'Mit einem Kleinbuchstaben beginnen.',
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        enabled: !_saving,
                        controller: _secret,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: const InputDecoration(
                          labelText: 'Demo-Passwort',
                          helperText:
                              'Mindestens 12 Zeichen, höchstens 72 Byte',
                          helperMaxLines: 3,
                        ),
                        validator: (text) =>
                            text == null ||
                                text.trim().length < 12 ||
                                utf8.encode(text).length > 72 ||
                                text.contains('\x00')
                            ? 'Bitte Passwortlänge prüfen.'
                            : null,
                      ),
                    ],
                    const SizedBox(height: 16),
                    DropdownButtonFormField<Role>(
                      initialValue: _role,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Rolle'),
                      items: [
                        for (final role in Role.values)
                          DropdownMenuItem(
                            value: role,
                            child: Text(role.label),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (role) => setState(() => _role = role!),
                    ),
                    const SizedBox(height: 16),
                    if (_role == Role.manager)
                      const Text(
                        'Zugriff auf beide Standorte und die Kontoverwaltung.',
                      )
                    else
                      DropdownButtonFormField<Site>(
                        initialValue: _site,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Standort',
                        ),
                        items: [
                          for (final site in Site.values)
                            DropdownMenuItem(
                              value: site,
                              child: Text(site.label),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (site) => setState(() => _site = site!),
                      ),
                    if (!create) ...[
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Konto aktiv'),
                        value: _active,
                        onChanged: _saving
                            ? null
                            : (active) => setState(() => _active = active),
                      ),
                      Text(
                        _active
                            ? 'Speichern beendet laufende Sitzungen dieses Kontos.'
                            : 'Das Konto wird abgemeldet. Eine neue Anmeldung ist erst nach der Aktivierung möglich.',
                      ),
                    ],
                    if (_error != null)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving || _stale ? null : _save,
                      child: Text(
                        _saving
                            ? 'Speichert …'
                            : _active
                            ? 'Speichern'
                            : 'Konto deaktivieren',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
