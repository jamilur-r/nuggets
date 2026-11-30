enum AttentionState { working, needsAttention, completed, quiet }

class AgentSession {
  const AgentSession({
    required this.projectPath,
    required this.updatedAt,
    required this.event,
    required this.activity,
    required this.state,
    this.sessionId,
    this.sessionName,
  });
  final String projectPath;
  final DateTime updatedAt;
  final String event;
  final String activity;
  final AttentionState state;
  final String? sessionId;
  final String? sessionName;
  String get project =>
      projectPath.split('/').where((part) => part.isNotEmpty).lastOrNull ??
      'Untitled';
}

extension _LastOrNull<T> on Iterable<T> {
  T? get lastOrNull => isEmpty ? null : last;
}
