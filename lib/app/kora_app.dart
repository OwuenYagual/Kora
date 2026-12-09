import 'package:flutter/widgets.dart';

class KoraApp extends StatelessWidget {
  const KoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFF5F4393),
      supportedLocales: const [Locale('es')],
      debugShowCheckedModeBanner: false,
      builder: (context, child) => const SizedBox.expand(),
    );
  }
}
