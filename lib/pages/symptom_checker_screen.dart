import 'package:flutter/material.dart';

class SymptomCheckerScreen extends StatelessWidget {
  const SymptomCheckerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Symptom Checker")),
      body: Center(child: Text("AI-Powered Symptom Checker")),
    );
  }
}