import 'package:material_ui/material_ui.dart';

/// Main screen. It will display the list of habits with their heatmaps.
class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tsigo')),
      body: const Center(child: Text('Todavía no hay hábitos')),
    );
  }
}
