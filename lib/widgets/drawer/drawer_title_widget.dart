import 'package:material_ui/material_ui.dart';

import '../../config/app_strings.dart';

/// Drawer 上部のタイトルと区切り線 / Title and divider at the top of the drawer
class DrawerTitle extends StatelessWidget {
  const DrawerTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 16.0, bottom: 8.0),
          child: Text(
            AppStrings.menu,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        Divider(),
      ],
    );
  }
}
