import 'package:flutter/material.dart';
import 'package:hospital_finding/services/gemini_service.dart';

class SymptomsCheckerScreen extends StatefulWidget {
  const SymptomsCheckerScreen({super.key});

  @override
  State<SymptomsCheckerScreen> createState() => _SymptomsCheckerScreenState();
}

class _SymptomsCheckerScreenState extends State<SymptomsCheckerScreen> {
  final _controller = TextEditingController();
  final _service = GeminiService();
  String? _result;
  bool _loading = false;
  String? _validationMessage;

  bool _hasMedicalContext(String text) {
    final t = text.toLowerCase();
    const hints = [
      'symptom', 'pain', 'ache', 'fever', 'cough', 'cold', 'flu', 'sore',
      'throat', 'headache', 'migraine', 'nausea', 'vomit', 'diarrhea',
      'rash', 'allergy', 'infection', 'injury', 'wound', 'bleed', 'blood',
      'pressure', 'diabetic', 'diabetes', 'breath', 'shortness', 'chest',
      'dizziness', 'fatigue', 'hospital', 'clinic', 'doctor', 'nurse',
      'medicine', 'medication', 'treatment', 'health', 'medical'
    ];
    return hints.any((h) => t.contains(h));
  }

  Future<void> _analyze() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe your symptoms.')),
      );
      return;
    }
    // If the text may not be medical, warn but still proceed.
    if (!_hasMedicalContext(text)) {
      setState(() {
        _validationMessage = 'This looks non-medical. I will try, but I may refuse and ask for health-related symptoms.';
      });
    } else {
      setState(() {
        _validationMessage = null;
      });
    }
    setState(() {
      _loading = true;
      _result = null;
    });
    try {
      final r = await _service.analyzeSymptoms(text);
      setState(() => _result = r);
    } catch (e) {
      setState(() => _result = 'Unable to analyze symptoms right now. Please try again later.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Symptoms Checker'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Describe your symptoms below. The AI provides general guidance only and is not a diagnosis.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                minLines: 4,
                maxLines: 8,
                decoration: const InputDecoration(
                  labelText: 'Your symptoms',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (_validationMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _validationMessage!,
                    style: const TextStyle(fontSize: 12, color: Colors.redAccent),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _analyze,
                  icon: const Icon(Icons.medical_information_outlined),
                  label: _loading ? const Text('Analyzing...') : const Text('Check'),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : (_result == null
                          ? const Text('Your AI guidance will appear here.')
                          : SingleChildScrollView(child: Text(_result!))),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}