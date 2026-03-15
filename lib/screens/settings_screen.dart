import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme.dart';
import '../models/session_model.dart';
import '../models/punishment_model.dart';
import '../providers/settings_provider.dart';
import '../services/app_lock_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.bgDark,
      body: SettingsScreenContent(),
    );
  }
}

class SettingsScreenContent extends StatefulWidget {
  const SettingsScreenContent({super.key});

  @override
  State<SettingsScreenContent> createState() => _SettingsScreenContentState();
}

class _SettingsScreenContentState extends State<SettingsScreenContent> {
  bool _accessibilityEnabled = false;
  bool _loadingApps = false;
  List<AppInfo> _installedApps = [];

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final enabled = await AppLockService().isAccessibilityEnabled();
    if (mounted) {
      setState(() => _accessibilityEnabled = enabled);
    }
  }

  Future<void> _loadApps() async {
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

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 20),
            _buildPermissionsSection(),
            const SizedBox(height: 20),
            _buildPunishmentSection(),
            const SizedBox(height: 20),
            _buildWhitelistSection(),
            const SizedBox(height: 20),
            _buildSyncSection(),
            const SizedBox(height: 20),
            _buildAboutSection(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Text(
      '设置',
      style: TextStyle(
        color: AppTheme.textPrimary,
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildPermissionsSection() {
    return _SettingsSection(
      title: '权限设置',
      icon: Icons.security,
      children: [
        _PermissionTile(
          icon: Icons.accessibility_new,
          title: '无障碍权限',
          subtitle: _accessibilityEnabled ? '已开启 - 应用锁定功能正常' : '未开启 - 点击前往开启',
          enabled: _accessibilityEnabled,
          onTap: () async {
            await AppLockService().openAccessibilitySettings();
            await Future.delayed(const Duration(milliseconds: 500));
            _checkPermissions();
          },
        ),
        const SizedBox(height: 8),
        _PermissionTile(
          icon: Icons.bar_chart,
          title: '使用情况访问权限',
          subtitle: '用于更准确地检测前台应用（可选）',
          enabled: false,
          onTap: () => AppLockService().openUsageStatsSettings(),
        ),
      ],
    );
  }

  Widget _buildPunishmentSection() {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return _SettingsSection(
          title: '惩罚设置',
          icon: Icons.fitness_center,
          children: [
            const Text(
              '默认惩罚类型',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ...PunishmentType.values.map((type) {
              final selected = settings.defaultPunishmentType == type;
              return GestureDetector(
                onTap: () => settings.setDefaultPunishmentType(type),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(12),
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
                      Text(type.icon,
                          style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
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
                                color: AppTheme.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (selected)
                        const Icon(Icons.check_circle,
                            color: AppTheme.primaryBlue, size: 18),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text(
                  '惩罚数量',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12),
                ),
                const Spacer(),
                Text(
                  '${settings.defaultPunishmentAmount} ${settings.defaultPunishmentType.unit}',
                  style: const TextStyle(
                    color: AppTheme.primaryBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Slider(
              value: settings.defaultPunishmentAmount.toDouble(),
              min: 10,
              max: 200,
              divisions: 19,
              label: '${settings.defaultPunishmentAmount}',
              onChanged: (v) =>
                  settings.setDefaultPunishmentAmount(v.round()),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Text(
                  '紧急解锁比例',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12),
                ),
                const Spacer(),
                Text(
                  '${(settings.emergencyMultiplier * 100).round()}%',
                  style: const TextStyle(
                    color: AppTheme.warningOrange,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Slider(
              value: settings.emergencyMultiplier,
              min: 0.1,
              max: 1.0,
              divisions: 9,
              label: '${(settings.emergencyMultiplier * 100).round()}%',
              onChanged: (v) => settings.setEmergencyMultiplier(v),
            ),
            const SizedBox(height: 8),
            if (settings.defaultPunishmentType ==
                PunishmentType.wechatTransfer) ...[
              const Text(
                '惩罚转账账户',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 6),
              TextField(
                onChanged: (v) => settings.setPunishmentWechatId(v),
                controller: TextEditingController(
                    text: settings.punishmentWechatId),
                style: const TextStyle(
                    color: AppTheme.textPrimary, fontSize: 14),
                decoration: const InputDecoration(
                  hintText: '输入微信号（转账目标）',
                  prefixIcon: Icon(Icons.chat,
                      color: AppTheme.textMuted, size: 18),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildWhitelistSection() {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return _SettingsSection(
          title: '默认白名单',
          icon: Icons.playlist_add_check,
          trailing: TextButton(
            onPressed: () => _showWhitelistManager(context, settings),
            child: const Text('管理'),
          ),
          children: [
            const Text(
              '这些应用在白名单模式下默认允许访问',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 10),
            if (settings.whitelistPackages.isEmpty)
              const Text(
                '暂无白名单应用',
                style:
                    TextStyle(color: AppTheme.textMuted, fontSize: 13),
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: settings.whitelistPackages
                    .take(5)
                    .map((pkg) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryBlue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppTheme.primaryBlue.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                pkg.split('.').last,
                                style: const TextStyle(
                                  color: AppTheme.primaryBlue,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () =>
                                    settings.removeFromWhitelist(pkg),
                                child: const Icon(
                                  Icons.close,
                                  color: AppTheme.primaryBlue,
                                  size: 14,
                                ),
                              ),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            if (settings.whitelistPackages.length > 5) ...[
              const SizedBox(height: 6),
              Text(
                '还有 ${settings.whitelistPackages.length - 5} 个应用...',
                style: const TextStyle(
                    color: AppTheme.textMuted, fontSize: 12),
              ),
            ],
          ],
        );
      },
    );
  }

  void _showWhitelistManager(
      BuildContext context, SettingsProvider settings) async {
    await _loadApps();
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppTheme.borderColor),
                ),
              ),
              child: Row(
                children: [
                  const Text(
                    '管理白名单',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('完成'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loadingApps
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.primaryBlue),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: _installedApps.length,
                      itemBuilder: (context, index) {
                        final app = _installedApps[index];
                        return Consumer<SettingsProvider>(
                          builder: (context, settings, _) {
                            final selected = settings.whitelistPackages
                                .contains(app.packageName);
                            return CheckboxListTile(
                              value: selected,
                              onChanged: (val) {
                                if (val == true) {
                                  settings.addToWhitelist(app.packageName);
                                } else {
                                  settings
                                      .removeFromWhitelist(app.packageName);
                                }
                              },
                              title: Text(
                                app.appName,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 14,
                                ),
                              ),
                              secondary: app.iconBase64 != null
                                  ? ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(6),
                                      child: Image.memory(
                                        base64Decode(app.iconBase64!),
                                        width: 32,
                                        height: 32,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.apps,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    )
                                  : const Icon(Icons.apps,
                                      color: AppTheme.textMuted),
                              dense: true,
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSyncSection() {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return _SettingsSection(
          title: '云端同步',
          icon: Icons.cloud_outlined,
          children: [
            SwitchListTile(
              value: settings.cloudSyncEnabled,
              onChanged: (v) => settings.setCloudSyncEnabled(v),
              title: const Text(
                '启用云端同步',
                style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
              ),
              subtitle: const Text(
                '需要配置 Firebase（见 SETUP.md）',
                style:
                    TextStyle(color: AppTheme.textMuted, fontSize: 12),
              ),
              contentPadding: EdgeInsets.zero,
            ),
          ],
        );
      },
    );
  }

  Widget _buildAboutSection() {
    return _SettingsSection(
      title: '关于',
      icon: Icons.info_outline,
      children: [
        _InfoRow(label: '版本', value: '1.0.0'),
        const SizedBox(height: 8),
        _InfoRow(label: '应用包名', value: 'com.focuslock'),
        const SizedBox(height: 12),
        const Text(
          '专注锁通过 Android 无障碍服务监控前台应用，在专注会话期间自动锁定非白名单应用，帮助您保持深度专注。',
          style: TextStyle(
            color: AppTheme.textMuted,
            fontSize: 12,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  final Widget? trailing;

  const _SettingsSection({
    required this.title,
    required this.icon,
    required this.children,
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
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: enabled
              ? AppTheme.successGreen.withOpacity(0.05)
              : AppTheme.dangerRed.withOpacity(0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: enabled
                ? AppTheme.successGreen.withOpacity(0.3)
                : AppTheme.dangerRed.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: enabled
                    ? AppTheme.successGreen.withOpacity(0.15)
                    : AppTheme.dangerRed.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: enabled ? AppTheme.successGreen : AppTheme.dangerRed,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              enabled ? Icons.check_circle : Icons.arrow_forward_ios,
              color: enabled ? AppTheme.successGreen : AppTheme.textMuted,
              size: enabled ? 20 : 14,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
