// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'core/app_info.dart';

void main() {
  runApp(const KuranApp());
}

class KuranApp extends StatelessWidget {
  const KuranApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: AppInfo.appName,
      debugShowCheckedModeBanner: false,
      home: _BootstrapScreen(),
    );
  }
}

class _BootstrapScreen extends StatelessWidget {
  const _BootstrapScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Center(
          child: Text('Merhaba'),
        ),
      ),
    );
  }
}
