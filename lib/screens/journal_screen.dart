import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../theme.dart';
import '../models/journal_model.dart';
import '../services/database_service.dart';
import '../services/cloud_service.dart';

class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: JournalScreenContent(),
    );
  }
}

class JournalScreenContent extends StatefulWidget {
  const JournalScreenContent({super.key});

  @override
  State<JournalScreenContent> createState() => _JournalScreenContentState();
}

class _JournalScreenContentState extends State<JournalScreenContent> {
  final DatabaseService _db = DatabaseService();
  final CloudService _cloud = CloudService();
  List<JournalEntry> _entries = [];
  JournalEntry? _todayEntry;
  bool _loading = true;

  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _reviewController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _contentController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    setState(() => _loading = true);
    try {
      final today = DateTime.now();
      final todayEntry = await _db.getJournalForDay(today);
      final all = await _db.getAllJournals(limit: 30);

      if (mounted) {
        setState(() {
          _todayEntry = todayEntry;
          _entries = all.where((e) {
            final eDate = e.date;
            final t = today;
            return !(eDate.year == t.year &&
                eDate.month == t.month &&
                eDate.day == t.day);
          }).toList();
          _loading = false;

          if (todayEntry != null) {
            _contentController.text = todayEntry.content;
            _reviewController.text = todayEntry.dailyReview ?? '';
          }
        });
      }
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveEntry() async {
    setState(() => _isSaving = true);

    try {
      final today = DateTime.now();
      final stats = await _db.getTodayStats();

      if (_todayEntry == null) {
        // Create new entry
        final entry = JournalEntry(
          id: const Uuid().v4(),
          date: today,
          content: _contentController.text,
          studyMinutes: stats.totalStudyMinutes,
          dailyReview:
              _reviewController.text.isEmpty ? null : _reviewController.text,
        );
        await _db.insertJournal(entry);
        _cloud.syncJournal(entry);
        setState(() => _todayEntry = entry);
      } else {
        // Update existing entry
        final updated = _todayEntry!.copyWith(
          content: _contentController.text,
          studyMinutes: stats.totalStudyMinutes,
          dailyReview: _reviewController.text.isEmpty
              ? null
              : _reviewController.text,
        );
        await _db.updateJournal(updated);
        _cloud.syncJournal(updated);
        setState(() => _todayEntry = updated);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('日记已保存'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
    setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryBlue),
            )
          : RefreshIndicator(
              onRefresh: _loadEntries,
              color: AppTheme.primaryBlue,
              backgroundColor: AppTheme.bgCard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 20),
                    _buildTodayJournal(),
                    const SizedBox(height: 28),
                    _buildPastEntries(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
    final now = DateTime.now();
    final dateStr = DateFormat('yyyy年MM月dd日 EEEE', 'zh_CN').format(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '学习日记',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          dateStr,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildTodayJournal() {
    final now = DateTime.now();
    final showDailyReview = now.hour >= 20;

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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.edit_note,
                    color: AppTheme.primaryBlue, size: 18),
              ),
              const SizedBox(width: 10),
              const Text(
                '今日记录',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (_todayEntry != null)
                const Icon(Icons.cloud_done,
                    color: AppTheme.textMuted, size: 16),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            '今天学了什么？有什么收获或思考？',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contentController,
            maxLines: 6,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              height: 1.6,
            ),
            decoration: InputDecoration(
              hintText: '在这里记录今天的学习内容、心得体会...',
              hintStyle: const TextStyle(color: AppTheme.textMuted),
              filled: true,
              fillColor: AppTheme.bgSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppTheme.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                    color: AppTheme.primaryBlue, width: 2),
              ),
            ),
          ),
          if (showDailyReview) ...[
            const SizedBox(height: 16),
            const Divider(color: AppTheme.borderColor),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.accentCyan.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.star_border,
                      color: AppTheme.accentCyan, size: 18),
                ),
                const SizedBox(width: 10),
                const Text(
                  '每日回顾',
                  style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.accentCyan.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    '晚间提示',
                    style: TextStyle(
                      color: AppTheme.accentCyan,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              '今天总体表现如何？明天有什么计划？',
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _reviewController,
              maxLines: 4,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                height: 1.6,
              ),
              decoration: InputDecoration(
                hintText: '今天的专注度评分？哪里做得好？哪里还需改进？明天的目标是什么？',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                filled: true,
                fillColor: AppTheme.bgSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppTheme.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppTheme.borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                      color: AppTheme.accentCyan, width: 2),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveEntry,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('保存日记'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPastEntries() {
    if (_entries.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: const Center(
          child: Column(
            children: [
              Icon(Icons.history_edu, color: AppTheme.textMuted, size: 36),
              SizedBox(height: 8),
              Text(
                '暂无历史日记',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '历史日记',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        ..._entries.map((entry) => _JournalEntryTile(entry: entry)),
      ],
    );
  }
}

class _JournalEntryTile extends StatelessWidget {
  final JournalEntry entry;

  const _JournalEntryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MM月dd日 EEEE', 'zh_CN').format(entry.date);
    final studyHours = entry.studyMinutes ~/ 60;
    final studyMins = entry.studyMinutes % 60;
    final studyStr = studyHours > 0
        ? '$studyHours小时$studyMins分钟'
        : '$studyMins分钟';

    return GestureDetector(
      onTap: () => _showDetail(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  dateStr,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '专注 $studyStr',
                    style: const TextStyle(
                      color: AppTheme.primaryBlue,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            if (entry.content.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                entry.content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
            if (entry.dailyReview != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.star, color: AppTheme.accentCyan, size: 12),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      entry.dailyReview!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    final dateStr =
        DateFormat('yyyy年MM月dd日 EEEE', 'zh_CN').format(entry.date);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                dateStr,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '专注时间：${entry.studyMinutes ~/ 60}小时${entry.studyMinutes % 60}分钟',
                style: const TextStyle(
                  color: AppTheme.primaryBlue,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              if (entry.content.isNotEmpty) ...[
                const Text(
                  '今日记录',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  entry.content,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    height: 1.7,
                  ),
                ),
              ],
              if (entry.dailyReview != null) ...[
                const SizedBox(height: 20),
                const Divider(color: AppTheme.borderColor),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(Icons.star,
                        color: AppTheme.accentCyan, size: 16),
                    SizedBox(width: 6),
                    Text(
                      '每日回顾',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  entry.dailyReview!,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    height: 1.7,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
