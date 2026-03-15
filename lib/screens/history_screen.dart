import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme.dart';
import '../models/session_model.dart';
import '../models/punishment_model.dart';
import '../services/database_service.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: HistoryScreenContent(),
    );
  }
}

class HistoryScreenContent extends StatefulWidget {
  const HistoryScreenContent({super.key});

  @override
  State<HistoryScreenContent> createState() => _HistoryScreenContentState();
}

class _HistoryScreenContentState extends State<HistoryScreenContent>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DatabaseService _db = DatabaseService();

  List<DayStats> _weekStats = [];
  TotalStats? _totalStats;
  List<FocusSession> _sessions = [];
  List<PunishmentRecord> _punishments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final weekStats = await _db.getWeekStats();
      final totalStats = await _db.getTotalStats();
      final sessions = await _db.getAllSessions(limit: 50);
      final punishments = await _db.getAllPunishments(limit: 50);

      if (mounted) {
        setState(() {
          _weekStats = weekStats;
          _totalStats = totalStats;
          _sessions = sessions;
          _punishments = punishments;
          _loading = false;
        });
      }
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _buildHeader(),
          TabBar(
            controller: _tabController,
            indicatorColor: AppTheme.primaryBlue,
            indicatorWeight: 2,
            labelColor: AppTheme.primaryBlue,
            unselectedLabelColor: AppTheme.textMuted,
            tabs: const [
              Tab(text: '统计'),
              Tab(text: '会话'),
              Tab(text: '违规'),
            ],
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: AppTheme.primaryBlue),
                  )
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildStatsTab(),
                      _buildSessionsTab(),
                      _buildViolationsTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        children: [
          const Text(
            '历史记录',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textSecondary),
            onPressed: _loadData,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppTheme.primaryBlue,
      backgroundColor: AppTheme.bgCard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_totalStats != null) _buildTotalStatsCards(),
            const SizedBox(height: 24),
            _buildWeeklyChart(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalStatsCards() {
    final stats = _totalStats!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '总体统计',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _BigStatCard(
                value: stats.formattedTotalTime,
                label: '总专注时间',
                icon: Icons.timer,
                color: AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BigStatCard(
                value: '${stats.streakDays}天',
                label: '连续专注',
                icon: Icons.local_fire_department,
                color: AppTheme.warningOrange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _BigStatCard(
                value: '${stats.completedSessions}',
                label: '完成会话',
                icon: Icons.check_circle,
                color: AppTheme.successGreen,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BigStatCard(
                value: '${stats.totalViolations}',
                label: '违规次数',
                icon: Icons.warning,
                color: AppTheme.dangerRed,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeeklyChart() {
    if (_weekStats.isEmpty) return const SizedBox.shrink();

    final maxMinutes = _weekStats
        .map((s) => s.totalStudyMinutes)
        .reduce((a, b) => a > b ? a : b)
        .toDouble();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '最近7天专注',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _weekStats.asMap().entries.map((entry) {
                final stat = entry.value;
                final barHeight = maxMinutes > 0
                    ? (stat.totalStudyMinutes / maxMinutes * 140)
                        .clamp(4.0, 140.0)
                    : 4.0;
                final isToday =
                    stat.date.day == DateTime.now().day &&
                        stat.date.month == DateTime.now().month;
                final dayLabel = DateFormat('E', 'zh_CN').format(stat.date);

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        stat.totalStudyMinutes >= 60
                            ? '${stat.totalStudyMinutes ~/ 60}h'
                            : stat.totalStudyMinutes > 0
                                ? '${stat.totalStudyMinutes}m'
                                : '',
                        style: TextStyle(
                          color: isToday
                              ? AppTheme.primaryBlue
                              : AppTheme.textMuted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: barHeight,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: isToday
                              ? AppTheme.primaryBlue
                              : (stat.totalStudyMinutes > 0
                                  ? AppTheme.primaryBlue.withOpacity(0.4)
                                  : AppTheme.bgSurface),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        dayLabel,
                        style: TextStyle(
                          color: isToday
                              ? AppTheme.primaryBlue
                              : AppTheme.textMuted,
                          fontSize: 11,
                          fontWeight: isToday
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionsTab() {
    if (_sessions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, color: AppTheme.textMuted, size: 48),
            SizedBox(height: 12),
            Text(
              '暂无会话记录',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _sessions.length,
      itemBuilder: (context, index) {
        return _SessionHistoryTile(session: _sessions[index]);
      },
    );
  }

  Widget _buildViolationsTab() {
    if (_punishments.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.verified_user_outlined,
                color: AppTheme.successGreen, size: 48),
            SizedBox(height: 12),
            Text(
              '没有违规记录，很棒！',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _punishments.length,
      itemBuilder: (context, index) {
        return _PunishmentHistoryTile(punishment: _punishments[index]);
      },
    );
  }
}

class _BigStatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _BigStatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionHistoryTile extends StatelessWidget {
  final FocusSession session;

  const _SessionHistoryTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MM-dd HH:mm').format(session.startTime);
    final completed = session.completedNormally;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: completed
              ? AppTheme.successGreen.withOpacity(0.2)
              : AppTheme.dangerRed.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: completed
                  ? AppTheme.successGreen.withOpacity(0.1)
                  : AppTheme.dangerRed.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              completed ? Icons.check_circle : Icons.cancel,
              color: completed ? AppTheme.successGreen : AppTheme.dangerRed,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  completed ? '专注完成' : '提前结束',
                  style: TextStyle(
                    color: completed
                        ? AppTheme.successGreen
                        : AppTheme.dangerRed,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  dateStr,
                  style: const TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${session.actualDurationMinutes}分钟',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                '/${session.durationMinutes}分钟',
                style: const TextStyle(
                  color: AppTheme.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PunishmentHistoryTile extends StatelessWidget {
  final PunishmentRecord punishment;

  const _PunishmentHistoryTile({required this.punishment});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MM-dd HH:mm').format(punishment.timestamp);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: punishment.isEmergency
              ? AppTheme.warningOrange.withOpacity(0.3)
              : AppTheme.dangerRed.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                punishment.type.icon,
                style: const TextStyle(fontSize: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          punishment.type.displayName,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (punishment.isEmergency)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.warningOrange.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              '紧急',
                              style: TextStyle(
                                color: AppTheme.warningOrange,
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Text(
                      dateStr,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${punishment.amount} ${punishment.type.unit}',
                style: const TextStyle(
                  color: AppTheme.dangerRed,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          if (punishment.evidencePath != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(punishment.evidencePath!),
                width: double.infinity,
                height: 160,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 60,
                  color: AppTheme.bgSurface,
                  child: const Center(
                    child: Text(
                      '证据图片不可用',
                      style:
                          TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (punishment.notes.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              punishment.notes,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
