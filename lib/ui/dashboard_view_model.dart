import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/claude_session_repository.dart';
import '../domain/agent_session.dart';

class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel(this._repository) {
    _timer = Timer.periodic(const Duration(seconds: 12), (_) => refresh());
  }
  final ClaudeSessionRepository _repository;
  late final Timer _timer;
  List<AgentSession> sessions = const [];
  bool loading = false;
  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    notifyListeners();
    sessions = await _repository.read();
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }
}
