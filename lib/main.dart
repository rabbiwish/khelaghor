import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui/home.dart';
import 'ui/kit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  if (!kIsWeb) SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  runApp(const KhelaGhor());
}

class KhelaGhor extends StatelessWidget {
  const KhelaGhor({super.key, this.home});
  final Widget? home;
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'খেলাঘর',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Siliguri',
          colorScheme: ColorScheme.fromSeed(seedColor: desk, surface: paper, onSurface: ink),
          scaffoldBackgroundColor: desk,
          textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 16.5, height: 1.55, color: ink), bodyLarge: TextStyle(fontSize: 17, color: ink)),
        ),
        builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
          child: child!,
        ),
        home: home ?? const Home(),
      );
}
