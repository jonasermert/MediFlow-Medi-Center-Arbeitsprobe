import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/accounts.dart';
import '../features/appointments/screen.dart';
import '../features/assistant/screen.dart';
import '../features/dashboard/dashboard.dart';
import '../features/team/handover.dart';
import '../features/patients/screen.dart';
import '../features/sync/sync_overview.dart';
import '../features/team/tasks.dart';
import '../features/waiting_room/screen.dart';

const destinations = [
  ('/', 'Übersicht', Icons.dashboard_outlined),
  ('/patients', 'Patienten', Icons.people_outline),
  ('/queue', 'Wartezimmer', Icons.schedule),
  ('/appointments', 'Termine', Icons.calendar_month_outlined),
  ('/tasks', 'Aufgaben', Icons.checklist),
];

final router = GoRouter(
  routes: [
    GoRoute(path: '/accounts', builder: (_, _) => const AccountsScreen()),
    GoRoute(path: '/assistant', builder: (_, _) => const AssistantScreen()),
    GoRoute(path: '/handover', builder: (_, _) => const HandoverScreen()),
    GoRoute(path: '/sync', builder: (_, _) => const SyncOverviewScreen()),
    ShellRoute(
      builder: (context, state, child) {
        final index = destinations.indexWhere((d) => d.$1 == state.uri.path);
        void select(int value) => context.go(destinations[value].$1);
        final wide = MediaQuery.sizeOf(context).width >= 720;
        return Scaffold(
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  labelBehavior:
                      NavigationDestinationLabelBehavior.onlyShowSelected,
                  selectedIndex: index,
                  onDestinationSelected: select,
                  destinations: [
                    for (final d in destinations)
                      NavigationDestination(icon: Icon(d.$3), label: d.$2),
                  ],
                ),
          body: Row(
            children: [
              if (wide)
                SafeArea(
                  child: NavigationRail(
                    selectedIndex: index,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final d in destinations)
                        NavigationRailDestination(
                          icon: Icon(d.$3),
                          label: Text(d.$2),
                        ),
                    ],
                  ),
                ),
              Expanded(child: child),
            ],
          ),
        );
      },
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Dashboard()),
        GoRoute(path: '/patients', builder: (_, _) => const PatientsScreen()),
        GoRoute(path: '/queue', builder: (_, _) => const WaitingRoom()),
        GoRoute(
          path: '/appointments',
          builder: (_, _) => const AppointmentsScreen(),
        ),
        GoRoute(path: '/tasks', builder: (_, _) => const TasksScreen()),
      ],
    ),
  ],
);
