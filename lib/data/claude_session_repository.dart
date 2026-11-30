import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../domain/agent_session.dart';
import 'claude_bridge_service.dart';

class ClaudeSessionRepository {
  ClaudeSessionRepository(this._bridge);
  final ClaudeBridgeService _bridge;

  Future<List<AgentSession>> read() async {
    final home = Platform.environment['HOME'];
    if (home == null) return const [];
    final root = Directory('$home/.claude/projects');
    if (!await root.exists()) return const [];
    final files = await root
        .list(recursive: true)
        .where(
          (item) =>
              item is File &&
              item.path.endsWith('.jsonl') &&
              !item.path.contains('/subagents/') &&
              !item.path.split('/').last.startsWith('agent-'),
        )
        .cast<File>()
        .toList();
    final entries = <AgentSession>[];
    for (final file in files) {
      final entry = await _fromFile(file);
      if (entry != null) entries.add(entry);
    }
    final remote = await _bridge.listSessions();
    final remoteById = {for (final session in remote) session.id: session};
    final merged = entries.map((entry) {
      final remoteSession = remoteById[entry.sessionId];
      if (remoteSession == null) return entry;
      return AgentSession(
        projectPath: remoteSession.cwd,
        updatedAt: entry.updatedAt,
        event: entry.event,
        activity: entry.state == AttentionState.needsAttention
            ? entry.activity
            : (remoteSession.isWorking
                  ? 'Claude is actively working'
                  : entry.activity),
        state: entry.state == AttentionState.needsAttention
            ? AttentionState.needsAttention
            : (remoteSession.isWorking ? AttentionState.working : entry.state),
        sessionId: entry.sessionId,
        sessionName: remoteSession.name,
      );
    }).toList();
    merged.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return merged.take(30).toList();
  }

  Future<AgentSession?> _fromFile(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final tail = bytes.length > 98304
          ? Uint8List.sublistView(bytes, bytes.length - 98304)
          : bytes;
      Map<String, dynamic>? latest;
      for (final line
          in const LineSplitter()
              .convert(utf8.decode(tail, allowMalformed: true))
              .reversed) {
        try {
          final parsed = jsonDecode(line);
          if (parsed is Map<String, dynamic>) {
            latest = parsed;
            break;
          }
        } catch (_) {}
      }
      if (latest == null) return null;
      final type = '${latest['type'] ?? 'activity'}';
      final updated =
          DateTime.tryParse('${latest['timestamp'] ?? ''}') ??
          await file.lastModified();
      final cwd = '${latest['cwd'] ?? file.parent.path}';
      if (cwd.contains('/Applications/ccdeck.app/Contents/Resources/deck') ||
          file.path.contains(
            '/-Applications-ccdeck-app-Contents-Resources-deck/',
          )) {
        return null;
      }
      final age = DateTime.now().difference(updated).abs();
      final rawTail = utf8.decode(tail, allowMalformed: true);
      final waitingOnQuestion = _hasUnansweredQuestion(rawTail);
      final state = waitingOnQuestion
          ? AttentionState.needsAttention
          : (type == 'api-request' && age < const Duration(minutes: 3)
                ? AttentionState.working
                : (_requiresAttention(latest)
                      ? AttentionState.needsAttention
                      : (type == 'assistant' || type == 'system'
                            ? AttentionState.completed
                            : AttentionState.quiet)));
      return AgentSession(
        projectPath: cwd,
        updatedAt: updated,
        event: type,
        activity: waitingOnQuestion
            ? 'Claude is waiting for your decision'
            : _activity(latest, type),
        state: state,
        sessionId: file.uri.pathSegments.last.replaceFirst('.jsonl', ''),
      );
    } catch (_) {
      return null;
    }
  }

  String _activity(Map<String, dynamic> event, String type) {
    final message = event['message'];
    final content = message is Map ? message['content'] : null;
    if (content is List) {
      for (final part in content) {
        if (part is Map && part['type'] == 'tool_use') {
          return 'Using ${part['name'] ?? 'a tool'}';
        }
      }
    }
    return switch (type) {
      'api-request' => 'Thinking through the next step',
      'assistant' => 'A response is ready to review',
      'system' => 'The last turn reached a stopping point',
      _ => 'Latest activity recorded',
    };
  }

  bool _requiresAttention(Map<String, dynamic> event) {
    final raw = jsonEncode(event).toLowerCase();
    return raw.contains('[needs-attention]') ||
        raw.contains('needs_attention') ||
        raw.contains('awaiting_user_decision');
  }

  bool _hasUnansweredQuestion(String tail) {
    final ask = tail.lastIndexOf('"name":"AskUserQuestion"');
    if (ask == -1) return false;
    final answer = tail.lastIndexOf('"type":"tool_result"');
    return answer < ask;
  }
}
