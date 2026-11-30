import 'dart:convert';
import 'dart:io';

class RemoteClaudeSession {
  const RemoteClaudeSession({
    required this.id,
    required this.name,
    required this.cwd,
    required this.status,
    required this.startedAt,
  });
  final String id, name, cwd, status;
  final DateTime startedAt;
  bool get isWorking => status == 'busy';
}

class ClaudeBridgeService {
  /// Configure these at build time; neither value is stored in the source tree.
  static const _host = String.fromEnvironment('NUGGETS_SSH_HOST');
  static const _runtime = String.fromEnvironment('NUGGETS_CLAUDE_CLI');
  static const _configurationError =
      'The remote bridge is not configured. Set NUGGETS_SSH_HOST and '
      'NUGGETS_CLAUDE_CLI when building or running Nuggets.';

  bool get isConfigured => _host.isNotEmpty && _runtime.isNotEmpty;

  Future<List<RemoteClaudeSession>> listSessions() async {
    if (!isConfigured) return const [];
    final result = await Process.run('ssh', [
      '-o',
      'BatchMode=yes',
      '-o',
      'ConnectTimeout=4',
      _host,
      '$_runtime agents --json',
    ]);
    if (result.exitCode != 0) return const [];
    final raw = jsonDecode('${result.stdout}');
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) {
          final started = item['startedAt'];
          return RemoteClaudeSession(
            id: '${item['sessionId'] ?? ''}',
            name: '${item['name'] ?? 'Untitled session'}',
            cwd: '${item['cwd'] ?? ''}',
            status: '${item['status'] ?? 'idle'}',
            startedAt: DateTime.fromMillisecondsSinceEpoch(
              started is num ? started.toInt() : 0,
            ),
          );
        })
        .where((session) => session.id.isNotEmpty)
        .toList();
  }

  Future<String> logs(String id) async {
    if (!isConfigured) throw StateError(_configurationError);
    final result = await Process.run('ssh', [
      '-o',
      'BatchMode=yes',
      _host,
      '$_runtime logs ${_quote(id)}',
    ]);
    return ('${result.stdout}${result.stderr}').trim();
  }

  Future<String> startBackgroundSession({
    required String workingDirectory,
    required String prompt,
    required String name,
  }) async {
    if (!isConfigured) throw StateError(_configurationError);
    final command =
        'cd ${_quote(workingDirectory)} && $_runtime --bg -n '
        '${_quote(name)} -p ${_quote(prompt)}';
    final result = await Process.run('ssh', [
      '-o',
      'BatchMode=yes',
      _host,
      command,
    ]);
    if (result.exitCode != 0) {
      throw ProcessException(
        'ssh',
        const [],
        '${result.stderr}',
        result.exitCode,
      );
    }
    return '${result.stdout}'.trim();
  }

  String _quote(String value) => "'" + value.replaceAll("'", "'\\''") + "'";
}
