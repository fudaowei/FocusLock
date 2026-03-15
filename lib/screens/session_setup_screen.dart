import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme.dart';
import '../models/session_model.dart';
import '../models/punishment_model.dart';
import '../providers/session_provider.dart';
import '../providers/settings_provider.dart';
import '../services/app_lock_service.dart';
import 'active_session_screen.dart';

class SessionSetupScreen extends StatefulWidget {
  const SessionSetupScreen({super.key});

  @override
  State<SessionSetupScreen> createState() => _SessionSetupScreenState();
}

class _SessionSetupScreenState extends State<SessionSetupScreen> {
  double _durationMinutes = 25;
  LockLevel _lockLevel = LockLevel.full;
  List<String> _selectedPackages = [];
  PunishmentType _punishmentType = PunishmentType.pushups;
  bool _loadingApps = false;
  List<AppInfo> _installedApps = [];
  bool _isStarting = false;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsProvider>();
    _selectedPackages = List.from(settings.whitelistPackages);
    _punishmentType = settings.defaultPunishmentType;
  }

  Future<void> _loadInstalledApps() async {
    if (_installedApps.isNotEmpty) return;
    setState(() => _loadingApps = true);
    final apps = await AppLockService().getInstalledApps();
    if (mounted) {
      setState(() {
        _installedApps = apps;
        _loadingApps = false;
      });
    }
  }

  Future<void> _startSession() async {
    if (_isStarting) return;
    setState(() => _isStarting = true);

    final provider = context.read<SessionProvider>();
    final success = await provider.startSession(
      durationMinutes: _durationMinutes.round(),
      lockLevel: _lockLevel,
      whitelistPackages: _lockLevel == LockLevel.whitelist
          ? _selectedPackages
          : [],
      punishmentType: _punishmentType,
    );

    if (!mounted) return;
    setState(() => _isStarting = false);

    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const ActiveSessionScreen(),
          fullscreenDialog: true,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('启动失败，请重试')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgDark,
      appBar: AppBar(
        title: const Text('设置专注'),
        backgroundColor: AppTheme.bgDark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDurationSection(),
            const SizedBox(height: 24),
            _buildLockLevelSection(),
            if (_lockLevel == LockLevel.whitelist) ...[
              const SizedBox(height: 20),
              _buildWhitelistSection(),
            ],
            const SizedBox(height: 24),
            _buildPunishmentSection(),
            const SizedBox(height: 32),
            _buildStartButton(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationSection() {
    return _SectionCard(
      title: '专注时长',
      icon: Icons.timer_outlined,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${_durationMinutes.round()}',
                style: const TextStyle(
                  color: AppTheme.primaryBlue,
                  fontSize: 56,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                ' 分钟',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          Slider(
            value: _durationMinutes,
            min: 5,
            max: 120,
            divisions: 23,
            label: '${_durationMinutes.round()}分钟',
            onChanged: (value) => setState(() => _durationMinutes = value),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('5分钟',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              Row(
                children: [25, 45, 60, 90].map((m) {
                  final selected = _durationMinutes.round() == m;
                  return GestureDetector(
                    onTap: () => setState(() => _durationMinutes = m.toDouble()),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.primaryBlue
                            : AppTheme.bgSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? AppTheme.primaryBlue
                              : AppTheme.borderColor,
                        ),
                      ),
                      child: Text(
                        '$m',
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const Text('120分钟',
                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLockLevelSection() {
    return _SectionCard(
      title: '锁定级别',
      icon: Icons.lock_outlined,
      child: Column(
        children: [
          _LockLevelTile(
            title: '完全锁定',
            subtitle: '除了电话和微信，所有应用均被锁定',
            icon: Icons.lock,
            iconColor: AppTheme.dangerRed,
            selected: _lockLevel == LockLevel.full,
            onTap: () => setState(() {
              _lockLevel = LockLevel.full;
            }),
          ),
          const SizedBox(height: 10),
          _LockLevelTile(
            title: '白名单模式',
            subtitle: '只允许访问你指定的应用',
            icon: Icons.playlist_add_check,
            iconColor: AppTheme.primaryBlue,
            selected: _lockLevel == LockLevel.whitelist,
            onTap: () {
              setState(() => _lockLevel = LockLevel.whitelist);
              _loadInstalledApps();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWhitelistSection() {
    return _SectionCard(
      title: '白名单应用',
      icon: Icons.apps_outlined,
      trailing: Text(
        '已选 ${_selectedPackages.length} 个',
        style: const TextStyle(
          color: AppTheme.primaryBlue,
          fontSize: 13,
        ),
      ),
      child: _loadingApps
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(
                  color: AppTheme.primaryBlue,
                ),
              ),
            )
          : Column(
              children: _installedApps.map((app) {
                final selected = _selectedPackages.contains(app.packageName);
                return _AppTile(
                  app: app,
                  selected: selected,
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedPackages.add(app.packageName);
                      } else {
                        _selectedPackages.remove(app.packageName);
                      }
                    });
                  },
                );
              }).toList(),
            ),
    );
  }

  Widget _buildPunishmentSection() {
    return _SectionCard(
      title: '违规惩罚',
      icon: Icons.fitness_center_outlined,
      child: Column(
        children: PunishmentType.values.map((type) {
          final selected = _punishmentType == type;
          return GestureDetector(
            onTap: () => setState(() => _punishmentType = type),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected
                    ? AppTheme.primaryBlue.withOpacity(0.1)
                    : AppTheme.bgSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected
                      ? AppTheme.primaryBlue
                      : AppTheme.borderColor,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    type.icon,
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          type.displayName,
                          style: TextStyle(
                            color: selected
                                ? AppTheme.primaryBlue
                                : AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${type.defaultAmount} ${type.unit}',
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    const Icon(
                      Icons.check_circle,
                      color: AppTheme.primaryBlue,
                      size: 20,
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStartButton() {
    final duration = _durationMinutes.round();
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isStarting ? null : _startSession,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryBlue,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isStarting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '开始 $duration 分钟专注',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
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
              Icon(icon, color: AppTheme.primaryBlue, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _LockLevelTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final bool selected;
  final VoidCallback onTap;

  const _LockLevelTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? iconColor.withOpacity(0.1) : AppTheme.bgSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? iconColor : AppTheme.borderColor,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color:
                          selected ? iconColor : AppTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle, color: iconColor, size: 20),
          ],
        ),
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  final AppInfo app;
  final bool selected;
  final ValueChanged<bool?> onChanged;

  const _AppTile({
    required this.app,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: selected,
      onChanged: onChanged,
      title: Text(
        app.appName,
        style: const TextStyle(
          color: AppTheme.textPrimary,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        app.packageName,
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontSize: 11,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      secondary: app.iconBase64 != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                base64Decode(app.iconBase64!),
                width: 36,
                height: 36,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.apps,
                  color: AppTheme.textSecondary,
                  size: 36,
                ),
              ),
            )
          : const Icon(Icons.apps, color: AppTheme.textSecondary, size: 36),
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }
}
