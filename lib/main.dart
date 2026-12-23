import 'package:material_ui/material_ui.dart';

import 'core/di/app_composition_root.dart';
import 'presentation/widgets/island_shell_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final compositionRoot = AppCompositionRoot.create();
  await compositionRoot.initialize();
  runApp(TopIslandApp(root: compositionRoot));
}

/// Корневой виджет приложения Top Island.
class TopIslandApp extends StatelessWidget {
  const TopIslandApp({
    super.key,
    required this.root,
  });

  final AppCompositionRoot root;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Top Island',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Segoe UI',
        scaffoldBackgroundColor: Colors.transparent,
        canvasColor: Colors.transparent,
      ),
      home: IslandShellPage(root: root),
    );
  }
}
