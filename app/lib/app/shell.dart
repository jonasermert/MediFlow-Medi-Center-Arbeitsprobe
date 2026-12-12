import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/dashboard.dart';
import '../features/patients/screen.dart';
import '../features/waiting_room/screen.dart';

const destinations = [
  ('/', 'Übersicht', Icons.dashboard_outlined),
  ('/patients', 'Patienten', Icons.people_outline),
  ('/queue', 'Wartezimmer', Icons.schedule),
];

final router = GoRouter(
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        final index = destinations.indexWhere((d) => d.$1 == state.uri.path);
        void select(int value) => context.go(destinations[value].$1);
        final wide = MediaQuery.sizeOf(context).width >= 720;
        return Scaffold(
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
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
      ],
    ),
  ],
);
