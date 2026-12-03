import 'package:flutter/material.dart';
import 'screens/home_feed_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RemoteJobsApp());
}

class RemoteJobsApp extends StatelessWidget {
  const RemoteJobsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Entry Remote Jobs USA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const HomeFeedScreen(),
    );
  }
}
