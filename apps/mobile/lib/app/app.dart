import 'package:flutter/material.dart';

import '../ui/core/theme/theme.dart';
import 'router.dart';

class NubCalApp extends StatefulWidget {
  const NubCalApp({super.key});

  @override
  State<NubCalApp> createState() => _NubCalAppState();
}

class _NubCalAppState extends State<NubCalApp> {
  late final _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'NubCal',
    debugShowCheckedModeBanner: false,
    theme: nubCalTheme(),
    routerConfig: _router,
  );
}
