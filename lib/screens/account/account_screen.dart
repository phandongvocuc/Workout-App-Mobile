import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/health_calculator.dart';
import '../../core/strings.dart';
import '../../data/models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_settings_provider.dart';
import '../../providers/schedule_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/water_provider.dart';
import '../../widgets/health_metric_modal.dart';
import 'edit_profile_dialog.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationSettingsProvider>().checkPermissionStatus();
      context.read<AuthProvider>().refreshProfile();
      context.read<WaterProvider>().loadWaterHistory();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<NotificationSettingsProvider>().checkPermissionStatus();
    }
  }

  Future<void> _openEditProfile(UserModel user) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => EditProfileDialog(user: user),
    );
    if (updated == true && mounted) {
      await context.read<WaterProvider>().loadWaterHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _handleNotificationToggle(bool enabled) async {
    final notifSettings = context.read<NotificationSettingsProvider>();
    final scheduleProvider = context.read<ScheduleProvider>();

    if (enabled) {
      final granted = await notifSettings.requestNotificationPermission();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Notification permission is needed for workout reminders.',
            ),
          ),
        );
      }
    }

    await notifSettings.setNotificationsEnabled(enabled);

    await scheduleProvider.resyncNotifications(
      leadMinutes: notifSettings.reminderLeadMinutes,
      notificationsEnabled: enabled,
    );
  }

  Future<void> _handleLeadTimeChange(int minutes) async {
    final notifSettings = context.read<NotificationSettingsProvider>();
    final scheduleProvider = context.read<ScheduleProvider>();

    await notifSettings.setReminderLeadMinutes(minutes);

    await scheduleProvider.resyncNotifications(
      leadMinutes: minutes,
      notificationsEnabled: notifSettings.notificationsEnabled,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reminder schedule updated with new lead time.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _quickDrinkNormal(WaterProvider waterProvider, int amountMl) async {
    try {
      await waterProvider.logWater(
        amountMl: amountMl,
        drinkContext: 'NORMAL',
        note: 'Logged from Account hydration tracker',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Logged +$amountMl mL water intake!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not log water: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final themeProvider = context.watch<ThemeProvider>();
    final notifSettings = context.watch<NotificationSettingsProvider>();
    final auth = context.watch<AuthProvider>();
    final waterProvider = context.watch<WaterProvider>();
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.accountTitle),
            Text(
              'Profile, health targets, hydration & settings',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
        children: [
          // SECTION 0: PERSONAL PROFILE (User & Admin)
          if (user != null) ...[
            _buildSectionHeader(
              icon: Icons.person_outline,
              title: AppStrings.profileSection,
              colorScheme: colorScheme,
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: colorScheme.primaryContainer,
                          child: Text(
                            user.initials,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  _ProfileBadge(
                                    label: user.membershipTier ?? 'Standard',
                                    color: colorScheme.primary,
                                  ),
                                  if (user.fitnessGoal != null &&
                                      user.fitnessGoal!.isNotEmpty)
                                    _ProfileBadge(
                                      label: user.fitnessGoal!,
                                      color: colorScheme.tertiary,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ProfileMetric(
                            label: 'Height',
                            value: user.heightCm != null
                                ? '${user.heightCm!.toStringAsFixed(0)} cm'
                                : '—',
                          ),
                        ),
                        Expanded(
                          child: _ProfileMetric(
                            label: 'Weight',
                            value: user.weightKg != null
                                ? '${user.weightKg!.toStringAsFixed(1)} kg'
                                : '—',
                          ),
                        ),
                        Expanded(
                          child: _ProfileMetric(
                            label: 'Age',
                            value: user.age != null ? '${user.age} yrs' : '—',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _ProfileMetric(
                            label: 'Gender',
                            value: (user.gender != null &&
                                    user.gender!.isNotEmpty)
                                ? user.gender!
                                : '—',
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: _ProfileMetric(
                            label: 'Phone',
                            value: (user.phone != null && user.phone!.isNotEmpty)
                                ? user.phone!
                                : '—',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _openEditProfile(user),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text(AppStrings.editProfile),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // SECTION 0B: HEALTH & DAILY TARGETS
            _buildSectionHeader(
              icon: Icons.monitor_heart_outlined,
              title: 'Health & Daily Targets',
              colorScheme: colorScheme,
            ),
            _HealthMetricsGrid(
              metrics: HealthCalculator.computeAll(
                heightCm: user.heightCm,
                weightKg: user.weightKg,
                age: user.age,
                gender: user.gender,
              ),
            ),
            const SizedBox(height: 24),

            // SECTION 0C: WATER HISTORY (PostgreSQL)
            _buildSectionHeader(
              icon: Icons.water_drop_outlined,
              title: 'Water Intake History (PostgreSQL)',
              colorScheme: colorScheme,
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${waterProvider.todayTotalMl} / ${waterProvider.dailyTargetMl} mL today',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                waterProvider.targetReached
                                    ? 'Standard goal met (+${waterProvider.exceededMl} mL extra)'
                                    : '${waterProvider.remainingMl} mL remaining to standard goal',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: waterProvider.targetReached
                                      ? Colors.green.shade700
                                      : colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Wrap(
                          spacing: 6,
                          children: [300, 500].map((ml) {
                            return ActionChip(
                              avatar: Icon(
                                waterProvider.isWorkoutActive
                                    ? Icons.lock_outline
                                    : Icons.local_drink,
                                size: 16,
                              ),
                              label: Text('+$ml mL'),
                              onPressed: waterProvider.isWorkoutActive ||
                                      waterProvider.isLogging
                                  ? null
                                  : () => _quickDrinkNormal(waterProvider, ml),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1),
                    if (waterProvider.records.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('No hydration records yet.'),
                      )
                    else
                      ...waterProvider.records.take(5).map((entry) {
                        final ts =
                            '${entry.recordedAt.month}/${entry.recordedAt.day} '
                            '${entry.recordedAt.hour.toString().padLeft(2, '0')}:'
                            '${entry.recordedAt.minute.toString().padLeft(2, '0')}';
                        return ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            entry.isWorkoutRest
                                ? Icons.fitness_center
                                : Icons.water_drop,
                            size: 18,
                            color: entry.isWorkoutRest ? Colors.teal : Colors.blue,
                          ),
                          title: Text(
                            '+${entry.amountMl} mL (${entry.isWorkoutRest ? "Workout Rest" : "Normal"})',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '$ts${entry.note != null ? " • ${entry.note}" : ""}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // SECTION 1: APPEARANCE
          _buildSectionHeader(
            icon: Icons.palette_outlined,
            title: AppStrings.appearanceSection,
            colorScheme: colorScheme,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Theme Mode',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text(AppStrings.themeSystem),
                        icon: Icon(Icons.brightness_auto, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text(AppStrings.themeLight),
                        icon: Icon(Icons.light_mode, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text(AppStrings.themeDark),
                        icon: Icon(Icons.dark_mode, size: 18),
                      ),
                    ],
                    selected: {themeProvider.themeMode},
                    onSelectionChanged: (Set<ThemeMode> newSelection) {
                      themeProvider.setThemeMode(newSelection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // SECTION 2: NOTIFICATIONS
          _buildSectionHeader(
            icon: Icons.notifications_active_outlined,
            title: AppStrings.notificationsSection,
            colorScheme: colorScheme,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text(
                      AppStrings.enableReminders,
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      AppStrings.enableRemindersSubtitle,
                      style: TextStyle(fontSize: 12),
                    ),
                    value: notifSettings.notificationsEnabled,
                    onChanged: _handleNotificationToggle,
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppStrings.reminderLeadTime,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _formatLeadTime(
                                notifSettings.reminderLeadMinutes,
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            _buildLeadTimeChip(30, '30 min', notifSettings),
                            _buildLeadTimeChip(60, '1 hour', notifSettings),
                            _buildLeadTimeChip(360, '6 hours', notifSettings),
                            _buildLeadTimeChip(720, '12 hours', notifSettings),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!notifSettings.isPermissionGranted) ...[
                    const Divider(height: 1),
                    Container(
                      margin: const EdgeInsets.all(12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: colorScheme.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Permission Required',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.error,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppStrings.notificationPermissionDenied,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onErrorContainer,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FilledButton.tonal(
                            onPressed: notifSettings.openSystemSettings,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                            ),
                            child: const Text(AppStrings.grantPermission),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // SECTION 3: ABOUT
          _buildSectionHeader(
            icon: Icons.info_outline,
            title: AppStrings.aboutSection,
            colorScheme: colorScheme,
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.water_drop,
                          color: colorScheme.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.businessName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            AppStrings.appVersion,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppStrings.aboutDescription,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.45,
                      color: theme.textTheme.bodyMedium?.color
                          ?.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Spring Boot + PostgreSQL (workout_app)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // LOG OUT BUTTON
          FilledButton.tonalIcon(
            onPressed: () {
              context.read<ScheduleProvider>().clear();
              auth.logout();
            },
            icon: Icon(Icons.logout, color: colorScheme.error),
            label: Text(
              AppStrings.logoutButton,
              style: TextStyle(
                color: colorScheme.error,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor:
                  colorScheme.errorContainer.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadTimeChip(
    int minutes,
    String label,
    NotificationSettingsProvider notifSettings,
  ) {
    final isSelected = notifSettings.reminderLeadMinutes == minutes;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: notifSettings.notificationsEnabled
          ? (selected) {
              if (selected) {
                _handleLeadTimeChange(minutes);
              }
            }
          : null,
    );
  }

  String _formatLeadTime(int minutes) {
    switch (minutes) {
      case 30:
        return AppStrings.reminderLead30m;
      case 60:
        return AppStrings.reminderLead1h;
      case 360:
        return AppStrings.reminderLead6h;
      case 720:
        return AppStrings.reminderLead12h;
      default:
        return '$minutes minutes before';
    }
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required ColorScheme colorScheme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _ProfileBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _HealthMetricsGrid extends StatelessWidget {
  final List<HealthMetricResult> metrics;

  const _HealthMetricsGrid({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.32,
      ),
      itemBuilder: (context, index) {
        final metric = metrics[index];
        return Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => HealthMetricModal.show(context, metric),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: metric.accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          metric.icon,
                          size: 18,
                          color: metric.accentColor,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.7),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        metric.shortTitle,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        metric.formattedValue,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: metric.hasAllInputs
                              ? metric.accentColor
                              : colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        metric.subtitle,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
