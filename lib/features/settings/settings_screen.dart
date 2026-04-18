import 'package:flutter/material.dart';

import '../../core/services/ai_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _ai = AiService();
  final _hostCtrl = TextEditingController();
  bool? _healthy;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _loadHost();
  }

  Future<void> _loadHost() async {
    final host = await _ai.getHost();
    _hostCtrl.text = host;
  }

  Future<void> _saveHost() async {
    await _ai.setHost(_hostCtrl.text.trim());
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Host saved')));
  }

  Future<void> _checkHealth() async {
    await _saveHost();
    setState(() { _checking = true; _healthy = null; });
    final ok = await _ai.healthCheck();
    if (mounted) setState(() { _healthy = ok; _checking = false; });
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('AI Server (LM Studio)', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Enter the IP address of the PC running LM Studio on your WiFi.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _hostCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'LM Studio IP',
                      hintText: '192.168.1.100',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _checking ? null : _checkHealth,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(56, 56)),
                  child: _checking
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Test'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_healthy != null)
              Row(children: [
                Icon(
                  _healthy! ? Icons.circle : Icons.circle,
                  color: _healthy! ? Colors.green : Colors.red,
                  size: 14,
                ),
                const SizedBox(width: 8),
                Text(_healthy! ? 'Connected — LM Studio is running' : 'Not reachable — check IP and LM Studio'),
              ]),
          ],
        ),
      ),
    );
  }
}
