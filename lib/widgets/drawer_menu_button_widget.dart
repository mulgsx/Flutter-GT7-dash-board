import 'package:material_ui/material_ui.dart';

/// AppBar 左上に置く、Drawer を開くメニューボタン
/// Menu button for the AppBar that opens the Scaffold's drawer.
class DrawerMenuButton extends StatelessWidget {
  const DrawerMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Builder(
        // Scaffold.of(context) は Scaffold より内側の context が必要なため Builder で包む
        // Builder provides a context below the Scaffold so Scaffold.of(context) can find it
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
    );
  }
}
