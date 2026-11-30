import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'data/claude_session_repository.dart';
import 'data/claude_bridge_service.dart';
import 'domain/agent_session.dart';
import 'ui/dashboard_view_model.dart';

void main() => runApp(const SignalApp());

class SignalApp extends StatefulWidget {
  const SignalApp({super.key});
  @override
  State<SignalApp> createState() => _SignalAppState();
}

class _SignalAppState extends State<SignalApp> {
  late final DashboardViewModel model;
  @override
  void initState() {
    super.initState();
    model = DashboardViewModel(ClaudeSessionRepository(ClaudeBridgeService()))
      ..refresh();
  }

  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'HankenGrotesk',
      splashFactory: NoSplash.splashFactory,
    ),
    home: Desk(model: model),
  );
}

class Desk extends StatelessWidget {
  const Desk({super.key, required this.model});
  final DashboardViewModel model;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff090b0c),
    body: AnimatedBuilder(
      animation: model,
      builder: (context, _) {
        final all = uniqueProjects(model.sessions);
        final attention = all
            .where((s) => s.state == AttentionState.needsAttention)
            .toList();
        final moving = all
            .where((s) => s.state == AttentionState.working)
            .toList();
        final settled = all
            .where(
              (s) =>
                  s.state != AttentionState.working &&
                  s.state != AttentionState.needsAttention,
            )
            .toList();
        return SafeArea(
          child: Row(
            children: [
              const Rail(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
                  child: Column(
                    children: [
                      Header(
                        total: all.length,
                        ready: attention.length,
                        busy: model.loading,
                        onRefresh: model.refresh,
                        onNew: () => showNewSession(context, model),
                      ),
                      const SizedBox(height: 8),
                      ProjectRail(
                        sessions: settled,
                        onOpen: (session) => showSession(context, session),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Field(
                          working: moving,
                          attention: attention,
                          total: settled.length,
                          onOpen: (session) => showSession(context, session),
                        ),
                      ),
                      Footer(total: all.length),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class Rail extends StatelessWidget {
  const Rail({super.key});
  @override
  Widget build(BuildContext c) => Container(
    width: 46,
    margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
    decoration: BoxDecoration(
      color: const Color(0xff111516),
      border: Border.all(color: const Color(0xff202526)),
      borderRadius: BorderRadius.circular(15),
    ),
    child: const Column(
      children: [
        SizedBox(height: 11),
        Mark(),
        SizedBox(height: 24),
        RailIcon(LucideIcons.layoutDashboard, true),
        SizedBox(height: 6),
        RailIcon(LucideIcons.folder, false),
        SizedBox(height: 6),
        RailIcon(LucideIcons.history, false),
        Spacer(),
        RailIcon(LucideIcons.slidersHorizontal, false),
        SizedBox(height: 12),
      ],
    ),
  );
}

class Mark extends StatelessWidget {
  const Mark({super.key});
  @override
  Widget build(BuildContext c) => Container(
    width: 27,
    height: 27,
    decoration: BoxDecoration(
      color: const Color(0xffe7ff98),
      borderRadius: BorderRadius.circular(9),
    ),
    child: const Center(
      child: Text(
        'S',
        style: TextStyle(
          color: Color(0xff182321),
          fontSize: 14,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );
}

class RailIcon extends StatelessWidget {
  const RailIcon(this.icon, this.on, {super.key});
  final IconData icon;
  final bool on;
  @override
  Widget build(BuildContext c) => Container(
    width: 28,
    height: 28,
    decoration: BoxDecoration(
      color: on ? const Color(0xff252b2c) : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Icon(
      icon,
      color: on ? const Color(0xffe7ff98) : const Color(0xff93a39e),
      size: 15,
    ),
  );
}

class Header extends StatelessWidget {
  const Header({
    super.key,
    required this.total,
    required this.ready,
    required this.busy,
    required this.onRefresh,
    required this.onNew,
  });
  final int total, ready;
  final bool busy;
  final VoidCallback onRefresh;
  final VoidCallback onNew;
  @override
  Widget build(BuildContext c) => SizedBox(
    height: 40,
    child: Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Your work, in motion',
                style: TextStyle(
                  color: Color(0xfff0f2ed),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.8,
                ),
              ),
              SizedBox(height: 1),
              Text(
                'A quiet desk for work already in motion.',
                style: TextStyle(color: Color(0xff737a79), fontSize: 10),
              ),
            ],
          ),
        ),
        ready > 0
            ? NeedNote(ready)
            : Text(
                total == 0 ? 'Listening locally' : 'All clear for now',
                style: const TextStyle(
                  color: Color(0xff878e8d),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onNew,
          borderRadius: BorderRadius.circular(9),
          child: Ink(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xffdcefa4),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              LucideIcons.plus,
              size: 16,
              color: Color(0xff17201d),
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: busy ? null : onRefresh,
          borderRadius: BorderRadius.circular(9),
          child: Ink(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: const Color(0xff181c1d),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              busy ? LucideIcons.ellipsis : LucideIcons.rotateCw,
              color: const Color(0xffc1c8c5),
            ),
          ),
        ),
      ],
    ),
  );
}

class NeedNote extends StatelessWidget {
  const NeedNote(this.count, {super.key});
  final int count;
  @override
  Widget build(BuildContext c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xfff6d98d),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Row(
      children: [
        const Icon(LucideIcons.hand, size: 14, color: Color(0xff55411a)),
        const SizedBox(width: 6),
        Text(
          '$count thread${count == 1 ? '' : 's'} need you',
          style: const TextStyle(
            color: Color(0xff55411a),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class ProjectRail extends StatelessWidget {
  const ProjectRail({super.key, required this.sessions, required this.onOpen});
  final List<AgentSession> sessions;
  final ValueChanged<AgentSession> onOpen;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 34,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: sessions.length,
      padding: EdgeInsets.zero,
      separatorBuilder: (_, _) => const SizedBox(width: 6),
      itemBuilder: (_, index) {
        final session = sessions[index];
        final color = stateColor(session.state);
        return InkWell(
          onTap: () => onOpen(session),
          borderRadius: BorderRadius.circular(8),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: const Color(0xff121617),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: .72)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Dot(color, 5),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Text(
                    session.project,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xffd9dfdb),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class Field extends StatelessWidget {
  const Field({
    super.key,
    required this.working,
    required this.attention,
    required this.total,
    required this.onOpen,
  });
  final List<AgentSession> working;
  final List<AgentSession> attention;
  final int total;
  final ValueChanged<AgentSession> onOpen;
  @override
  Widget build(BuildContext c) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0xff101415),
      border: Border.all(color: const Color(0xff222829)),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: Grain())),
        const Positioned(left: 20, top: 18, child: CanvasLabel()),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 56, 18, 18),
          child: Row(
            children: [
              Expanded(
                child: SessionLane(
                  title: 'WORKING NOW',
                  color: const Color(0xffe7bd62),
                  icon: LucideIcons.loaderCircle,
                  sessions: working,
                  onOpen: onOpen,
                  empty: 'Nothing is actively running',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: SessionLane(
                  title: 'NEEDS YOUR ATTENTION',
                  color: const Color(0xffef6767),
                  icon: LucideIcons.circleAlert,
                  sessions: attention,
                  onOpen: onOpen,
                  empty: 'Nothing needs you right now',
                  attention: true,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: 18,
          bottom: 16,
          child: Text(
            '$total settled projects',
            style: const TextStyle(
              color: Color(0xff69716f),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class SessionLane extends StatelessWidget {
  const SessionLane({
    super.key,
    required this.title,
    required this.color,
    required this.icon,
    required this.sessions,
    required this.onOpen,
    required this.empty,
    this.attention = false,
  });
  final String title, empty;
  final Color color;
  final IconData icon;
  final List<AgentSession> sessions;
  final ValueChanged<AgentSession> onOpen;
  final bool attention;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              color: color,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            sessions.length.toString(),
            style: const TextStyle(color: Color(0xff77817e), fontSize: 10),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Expanded(
        child: sessions.isEmpty
            ? Align(
                alignment: Alignment.topLeft,
                child: Text(
                  empty,
                  style: const TextStyle(
                    color: Color(0xff69716f),
                    fontSize: 11,
                  ),
                ),
              )
            : ListView.separated(
                itemCount: sessions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, index) => attention
                    ? AttentionCard(
                        session: sessions[index],
                        onOpen: () => onOpen(sessions[index]),
                      )
                    : WorkCard(
                        session: sessions[index],
                        onOpen: () => onOpen(sessions[index]),
                      ),
              ),
      ),
    ],
  );
}

class WorkCard extends StatelessWidget {
  const WorkCard({super.key, required this.session, required this.onOpen});
  final AgentSession session;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onOpen,
    borderRadius: BorderRadius.circular(12),
    child: Ink(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xff1b1a15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xffe7bd62).withValues(alpha: .65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Dot(Color(0xffe7bd62), 6),
              const SizedBox(width: 6),
              const Text(
                'WORKING',
                style: TextStyle(
                  color: Color(0xffe7bd62),
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              Text(
                when(session.updatedAt),
                style: const TextStyle(color: Color(0xff9b967f), fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            session.project,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xfff1eee4),
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            session.activity,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xffbcb7a2), fontSize: 11),
          ),
        ],
      ),
    ),
  );
}

class AttentionQueue extends StatelessWidget {
  const AttentionQueue({
    super.key,
    required this.sessions,
    required this.onOpen,
  });
  final List<AgentSession> sessions;
  final ValueChanged<AgentSession> onOpen;

  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xff101415),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 58, 20, 20),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: sessions.length,
            separatorBuilder: (_, _) => const SizedBox(height: 9),
            itemBuilder: (_, index) => AttentionCard(
              session: sessions[index],
              onOpen: () => onOpen(sessions[index]),
            ),
          ),
        ),
      ),
    ),
  );
}

class AttentionCard extends StatelessWidget {
  const AttentionCard({super.key, required this.session, required this.onOpen});
  final AgentSession session;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onOpen,
    borderRadius: BorderRadius.circular(14),
    child: Ink(
      padding: const EdgeInsets.fromLTRB(16, 13, 13, 13),
      decoration: BoxDecoration(
        color: const Color(0xff1d1516),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xffef6767).withValues(alpha: .72),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.circleAlert,
            size: 16,
            color: Color(0xffef6767),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.project,
                  style: const TextStyle(
                    color: Color(0xfff1eeee),
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  session.activity,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xffb5a5a5),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Text(
            when(session.updatedAt),
            style: const TextStyle(color: Color(0xffb5a5a5), fontSize: 10),
          ),
          const SizedBox(width: 8),
          const Icon(
            LucideIcons.chevronRight,
            size: 15,
            color: Color(0xffef6767),
          ),
        ],
      ),
    ),
  );
}

class CanvasLabel extends StatelessWidget {
  const CanvasLabel({super.key});
  @override
  Widget build(BuildContext c) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'ATTENTION FIELD',
        style: TextStyle(
          color: Color(0xff858f8c),
          fontSize: 8,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.35,
        ),
      ),
      SizedBox(height: 3),
      Text(
        'What wants a glance',
        style: TextStyle(color: Color(0xffaab2af), fontSize: 11),
      ),
    ],
  );
}

class Pose {
  const Pose(this.x, this.y, this.r);
  final double x, y, r;
}

const poses = [
  Pose(.055, .22, -.025),
  Pose(.66, .19, .022),
  Pose(.08, .64, .018),
  Pose(.65, .67, -.018),
  Pose(.385, .76, .008),
];

class FloatCard extends StatelessWidget {
  const FloatCard(this.s, this.p, this.size, {super.key});
  final AgentSession s;
  final Pose p;
  final Size size;
  @override
  Widget build(BuildContext c) => Positioned(
    left: size.width * p.x,
    top: size.height * p.y,
    child: Transform.rotate(
      angle: p.r,
      child: SizedBox(width: 180, child: SmallCard(s)),
    ),
  );
}

class HeroCard extends StatelessWidget {
  const HeroCard(this.s, {super.key, required this.onOpen});
  final AgentSession s;
  final ValueChanged<AgentSession> onOpen;
  @override
  Widget build(BuildContext c) {
    final completed = s.state == AttentionState.completed;
    final accent = completed
        ? const Color(0xff6fd28d)
        : const Color(0xffe7bd62);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xff191e1f),
        border: Border.all(color: const Color(0xff303839)),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Dot(accent, 8),
              const SizedBox(width: 7),
              Text(
                (completed ? 'Completed' : 'Working').toUpperCase(),
                style: TextStyle(
                  color: accent,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              const Spacer(),
              Text(
                when(s.updatedAt),
                style: const TextStyle(color: Color(0xff87908e), fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            s.project,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xfff4f5ef),
              fontSize: 25,
              fontWeight: FontWeight.w700,
              height: 1.02,
              letterSpacing: -1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.activity,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xffc1cdc7),
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  path(s.projectPath),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xff8fa19a),
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => onOpen(s),
                borderRadius: BorderRadius.circular(9),
                child: Ink(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    completed ? 'Inspect' : 'See progress',
                    style: const TextStyle(
                      color: Color(0xff21302d),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SmallCard extends StatelessWidget {
  const SmallCard(this.s, {super.key});
  final AgentSession s;
  @override
  Widget build(BuildContext c) {
    final on = s.state == AttentionState.working;
    final accent = on ? const Color(0xff5d8b77) : const Color(0xffa9824c);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xff171c1d).withValues(alpha: .94),
        border: Border.all(
          color: const Color(0xff30393a).withValues(alpha: .8),
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Dot(accent, 7),
              const SizedBox(width: 7),
              Text(
                on ? 'Moving' : 'Settled',
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                when(s.updatedAt),
                style: const TextStyle(color: Color(0xff88928d), fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            s.project,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xffe2e6e2),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: -.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s.activity,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xff8e9794), fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class Dot extends StatelessWidget {
  const Dot(this.color, this.size, {super.key});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext c) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class Empty extends StatelessWidget {
  const Empty({super.key});
  @override
  Widget build(BuildContext c) => const Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      EmptyIcon(),
      SizedBox(height: 18),
      Text(
        'Your desk is quiet',
        style: TextStyle(
          color: Color(0xff2b3b36),
          fontSize: 23,
          fontWeight: FontWeight.w700,
          letterSpacing: -.6,
        ),
      ),
      SizedBox(height: 8),
      Text(
        'When a Claude thread moves, it will appear here.',
        style: TextStyle(color: Color(0xff77837d), fontSize: 14),
      ),
    ],
  );
}

class EmptyIcon extends StatelessWidget {
  const EmptyIcon({super.key});
  @override
  Widget build(BuildContext c) => Container(
    width: 64,
    height: 64,
    decoration: BoxDecoration(
      color: const Color(0xffeff4e5),
      borderRadius: BorderRadius.circular(22),
    ),
    child: const Icon(LucideIcons.radar, color: Color(0xff567364), size: 29),
  );
}

class Footer extends StatelessWidget {
  const Footer({super.key, required this.total});
  final int total;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 7, 2, 0),
    child: Row(
      children: [
        const Icon(LucideIcons.lockKeyhole, size: 11, color: Color(0xff69716f)),
        const SizedBox(width: 5),
        const Text(
          'Watching local Claude transcripts only',
          style: TextStyle(color: Color(0xff69716f), fontSize: 10),
        ),
        const Spacer(),
        Text(
          '$total visible thread${total == 1 ? '' : 's'}',
          style: const TextStyle(color: Color(0xff69716f), fontSize: 10),
        ),
      ],
    ),
  );
}

class Grain extends CustomPainter {
  const Grain();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xff6a756f).withValues(alpha: .18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = -1; i < 7; i++) {
      final line = Path()
        ..moveTo(size.width * i / 6, 0)
        ..quadraticBezierTo(
          size.width * (i + 1.9) / 6,
          size.height * .56,
          size.width * (i + .7) / 6,
          size.height,
        );
      canvas.drawPath(line, p);
    }
    canvas.drawCircle(
      Offset(size.width * .5, size.height * .49),
      math.min(size.width, size.height) * .29,
      Paint()..color = const Color(0xff1b2221).withValues(alpha: .68),
    );
  }

  @override
  bool shouldRepaint(CustomPainter old) => false;
}

String when(DateTime d) {
  final m = DateTime.now().difference(d).inMinutes.abs();
  if (m < 1) return 'just now';
  if (m < 60) return '${m}m ago';
  return '${m ~/ 60}h ago';
}

String path(String raw) {
  final p = raw.split('/').where((s) => s.isNotEmpty).toList();
  return p.length < 2
      ? raw
      : '…/${p.skip(math.max(0, p.length - 2)).join('/')}';
}

List<AgentSession> uniqueProjects(List<AgentSession> sessions) {
  final projects = <String, AgentSession>{};
  for (final session in sessions) {
    final existing = projects[session.projectPath];
    if (existing == null ||
        _statePriority(session) > _statePriority(existing)) {
      projects[session.projectPath] = session;
    }
  }
  return projects.values.toList();
}

int _statePriority(AgentSession session) => switch (session.state) {
  AttentionState.needsAttention => 4,
  AttentionState.working => 3,
  AttentionState.completed => 2,
  AttentionState.quiet => 1,
};

Color stateColor(AttentionState state) => switch (state) {
  AttentionState.needsAttention => const Color(0xffef6767),
  AttentionState.completed => const Color(0xff6fd28d),
  AttentionState.working => const Color(0xffe7bd62),
  AttentionState.quiet => const Color(0xff69716f),
};

void showSession(BuildContext context, AgentSession session) {
  final color = stateColor(session.state);
  showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: const Color(0xff151a1b),
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: color.withValues(alpha: .7)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Dot(color, 7),
                  const SizedBox(width: 8),
                  Text(
                    session.state.name.toUpperCase(),
                    style: TextStyle(
                      color: color,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    iconSize: 16,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(LucideIcons.x),
                    color: const Color(0xffa7b0ad),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                session.project,
                style: const TextStyle(
                  color: Color(0xfff2f4ef),
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                session.activity,
                style: const TextStyle(
                  color: Color(0xffbcc5c1),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              _InspectorLine(label: 'Workspace', value: session.projectPath),
              const SizedBox(height: 8),
              _InspectorLine(label: 'Last event', value: session.event),
              const SizedBox(height: 8),
              _InspectorLine(label: 'Updated', value: when(session.updatedAt)),
              const SizedBox(height: 20),
              const Text(
                'This observer can inspect local Claude history. Opening or sending into an existing Claude Desktop SSH thread needs the control bridge.',
                style: TextStyle(
                  color: Color(0xff77817e),
                  fontSize: 11,
                  height: 1.35,
                ),
              ),
              if (session.sessionId != null) ...[
                const SizedBox(height: 16),
                _LogButton(sessionId: session.sessionId!),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _LogButton extends StatefulWidget {
  const _LogButton({required this.sessionId});
  final String sessionId;
  @override
  State<_LogButton> createState() => _LogButtonState();
}

class _LogButtonState extends State<_LogButton> {
  String? output;
  bool loading = false;
  Future<void> load() async {
    setState(() => loading = true);
    final logs = await ClaudeBridgeService().logs(widget.sessionId);
    if (mounted) {
      setState(() {
        output = logs;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      InkWell(
        onTap: loading ? null : load,
        borderRadius: BorderRadius.circular(8),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xff222a29),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            loading ? 'Loading log…' : 'Load live log',
            style: const TextStyle(
              color: Color(0xffdcefa4),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      if (output != null) ...[
        const SizedBox(height: 10),
        Container(
          constraints: const BoxConstraints(maxHeight: 180),
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xff0b0d0e),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              output!,
              style: const TextStyle(
                color: Color(0xffb7c0bb),
                fontSize: 10,
                height: 1.35,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

void showNewSession(BuildContext context, DashboardViewModel model) {
  final directory = TextEditingController();
  final name = TextEditingController();
  final prompt = TextEditingController();
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xff151a1b),
      title: const Text(
        'New managed session',
        style: TextStyle(color: Color(0xfff2f4ef), fontSize: 18),
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BridgeField(controller: directory, label: 'Remote project path'),
            const SizedBox(height: 10),
            _BridgeField(controller: name, label: 'Session name'),
            const SizedBox(height: 10),
            _BridgeField(controller: prompt, label: 'Instruction', lines: 4),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            if (directory.text.trim().isEmpty || prompt.text.trim().isEmpty) {
              return;
            }
            await ClaudeBridgeService().startBackgroundSession(
              workingDirectory: directory.text.trim(),
              name: name.text.trim().isEmpty
                  ? 'Signal session'
                  : name.text.trim(),
              prompt: prompt.text.trim(),
            );
            if (dialogContext.mounted) Navigator.pop(dialogContext);
            await model.refresh();
          },
          child: const Text('Start session'),
        ),
      ],
    ),
  );
}

class _BridgeField extends StatelessWidget {
  const _BridgeField({
    required this.controller,
    required this.label,
    this.lines = 1,
  });
  final TextEditingController controller;
  final String label;
  final int lines;
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    maxLines: lines,
    style: const TextStyle(color: Color(0xffedf1ed), fontSize: 12),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xff9da7a2), fontSize: 11),
      filled: true,
      fillColor: const Color(0xff0e1213),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}

class _InspectorLine extends StatelessWidget {
  const _InspectorLine({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 78,
        child: Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Color(0xff7b8582),
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: .9,
          ),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(color: Color(0xffccd4cf), fontSize: 11),
        ),
      ),
    ],
  );
}
