import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme.dart';
import '../providers/session_provider.dart';
import '../providers/settings_provider.dart';
import '../models/punishment_model.dart';
import 'punishment_screen.dart';

class ActiveSessionScreen extends StatefulWidget {
  const ActiveSessionScreen({super.key});

  @override
  State<ActiveSessionScreen> createState() => _ActiveSessionScreenState();
}

class _ActiveSessionScreenState extends State<ActiveSessionScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final TextEditingController _notesController = TextEditingController();
  bool _showNotes = false;

  final List<String> _motivationalQuotes = [
    '专注是通往成功的最短路径',
    '每一分钟的专注，都是对未来的投资',
    '保持专注，胜利就在眼前',
    '坚持住，你正在变得更好',
    '深度专注是一种超能力',
    '成功的秘诀：一次只做一件事',
    '你的努力，时间都看见了',
    '静下来，让大脑全速运转',
    '干扰是成长的敌人，专注是进步的朋友',
    '不是无聊，是在专注',
  ];

  String get _randomQuote {
    final random = Random();
    return _motivationalQuotes[random.nextInt(_motivationalQuotes.length)];
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<SessionProvider>();
      if (provider.currentSession?.notes != null) {
        _notesController.text = provider.currentSession!.notes!;
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    final provider = context.read<SessionProvider>();
    if (!provider.hasActiveSession) return true;

    // Show dialog preventing accidental exit
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('退出专注'),
        content: const Text('你确定要退出吗？退出需要完成惩罚。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('继续专注'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
                foregroundColor: AppTheme.dangerRed),
            child: const Text('退出（需惩罚）'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _handleEarlyExit({bool isEmergency = false}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(isEmergency ? '紧急解锁' : '提前结束'),
        content: Consumer<SettingsProvider>(
          builder: (context, settings, _) {
            final amount = isEmergency
                ? (settings.defaultPunishmentAmount *
                        settings.emergencyMultiplier)
                    .round()
                : settings.defaultPunishmentAmount;
            final typeName = settings.defaultPunishmentType.displayName;
            final unit = settings.defaultPunishmentType.unit;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEmergency
                      ? '紧急解锁将执行一半惩罚：'
                      : '提前结束将执行完整惩罚：',
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.dangerRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppTheme.dangerRed.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Text(
                        settings.defaultPunishmentType.icon,
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            typeName,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '$amount $unit',
                            style: const TextStyle(
                              color: AppTheme.dangerRed,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('我要继续坚持'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style:
                TextButton.styleFrom(foregroundColor: AppTheme.dangerRed),
            child: Text(isEmergency ? '确认紧急解锁' : '确认提前结束'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<SessionProvider>();
    final sessionId = provider.currentSession?.id ?? '';

    await provider.endSessionEarly(isEmergency: isEmergency);

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PunishmentScreen(
          isEmergency: isEmergency,
          sessionId: sessionId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: AppTheme.bgDark,
        body: Consumer<SessionProvider>(
          builder: (context, provider, _) {
            if (!provider.hasActiveSession &&
                provider.currentSession == null) {
              return const Center(
                child: Text(
                  '没有进行中的专注会话',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              );
            }

            final session = provider.currentSession;
            final progress = session != null
                ? 1.0 -
                    (provider.remainingSeconds /
                        (session.durationMinutes * 60))
                : 0.0;

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    _buildTopBar(provider),
                    const Spacer(flex: 1),
                    _buildTimerDisplay(provider, progress),
                    const Spacer(flex: 1),
                    _buildMotivationalQuote(),
                    const SizedBox(height: 20),
                    if (_showNotes) _buildNotesInput(provider),
                    const SizedBox(height: 20),
                    _buildActionButtons(),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(SessionProvider provider) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppTheme.successGreen.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: AppTheme.successGreen.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: AppTheme.successGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                '专注中',
                style: TextStyle(
                  color: AppTheme.successGreen,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        IconButton(
          icon: Icon(
            _showNotes ? Icons.edit_off : Icons.edit_note,
            color: AppTheme.textSecondary,
          ),
          onPressed: () => setState(() => _showNotes = !_showNotes),
          tooltip: '记录笔记',
        ),
      ],
    );
  }

  Widget _buildTimerDisplay(SessionProvider provider, double progress) {
    final session = provider.currentSession;
    final total = (session?.durationMinutes ?? 25) * 60;
    final elapsed = total - provider.remainingSeconds;

    return Column(
      children: [
        const Text(
          '保持专注',
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 16,
            letterSpacing: 3,
          ),
        ),
        const SizedBox(height: 24),
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: child,
            );
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 240,
                height: 240,
                child: CircularProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  strokeWidth: 8,
                  backgroundColor: AppTheme.bgSurface,
                  color: AppTheme.primaryBlue,
                  strokeCap: StrokeCap.round,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    provider.formattedRemainingTime,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Text(
                    '剩余时间',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _TimeInfo(
                label: '已专注',
                value: '${(elapsed / 60).floor()}分钟'),
            Container(
              width: 1,
              height: 30,
              color: AppTheme.borderColor,
              margin: const EdgeInsets.symmetric(horizontal: 24),
            ),
            _TimeInfo(
              label: '目标',
              value: '${session?.durationMinutes ?? 0}分钟',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMotivationalQuote() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.format_quote,
            color: AppTheme.primaryBlue,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _randomQuote,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesInput(SessionProvider provider) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: TextField(
        controller: _notesController,
        maxLines: 3,
        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
        decoration: const InputDecoration(
          hintText: '记录你的想法和学习内容...',
          hintStyle: TextStyle(color: AppTheme.textMuted),
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(16),
        ),
        onChanged: (value) {
          provider.updateSessionNotes(value);
        },
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _handleEarlyExit(isEmergency: false),
            icon: const Icon(Icons.exit_to_app, size: 18),
            label: const Text('提前结束（需完成惩罚）'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.warningOrange,
              side:
                  BorderSide(color: AppTheme.warningOrange.withOpacity(0.5)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _handleEarlyExit(isEmergency: true),
            icon: const Icon(Icons.emergency, size: 18),
            label: const Text('紧急解锁（惩罚减半）'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.dangerRed,
              side: BorderSide(color: AppTheme.dangerRed.withOpacity(0.5)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class _TimeInfo extends StatelessWidget {
  final String label;
  final String value;

  const _TimeInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
