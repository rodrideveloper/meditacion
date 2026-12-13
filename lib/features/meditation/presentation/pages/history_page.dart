import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/services/meditation_history_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/attention_thread.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final MeditationHistoryService _history = getIt<MeditationHistoryService>();

  @override
  Widget build(BuildContext context) {
    final entries = _history.getHistory();
    final dateFmt = DateFormat('dd/MM/yyyy');
    final timeFmt = DateFormat('HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: Text(S.of(context).journeyTab),
        backgroundColor: Colors.transparent,
        actions: [
          if (entries.isNotEmpty)
            IconButton(
              tooltip: S.of(context).clearHistory,
              icon: Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: context.palette.surface,
                    title: Text(S.of(context).clearHistory),
                    content: Text(S.of(context).clearHistoryConfirm),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: Text(S.of(context).cancel),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: Text(S.of(context).delete),
                      ),
                    ],
                  ),
                );

                if (ok == true) {
                  await _history.clearHistory();
                  if (mounted) setState(() {});
                }
              },
            ),
        ],
      ),

      body: Container(
        color: context.palette.background,
        child: SafeArea(
          child: Builder(
            builder: (_) {
              if (entries.isEmpty) {
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AttentionThread(height: 72),
                          const SizedBox(height: 24),
                          Text(
                            S.of(context).noSessionsYet,
                            style: Theme.of(context).textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            S.of(context).journeyEmptyBody,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: context.palette.textSecondary,
                                ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final e = entries[index];
                  final soundName = S.of(context).soundName(e.soundId);

                  return Container(
                    decoration: BoxDecoration(
                      color: context.palette.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: context.palette.primary.withValues(
                              alpha: 0.15,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.self_improvement,
                            color: context.palette.primaryLight,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${e.durationMinutes} min · $soundName',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      color: context.palette.textPrimary,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${dateFmt.format(e.completedAt)} · ${timeFmt.format(e.completedAt)}',
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: context.palette.textSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          e.vibrationEnabled
                              ? Icons.vibration
                              : Icons.vibration_outlined,
                          color: context.palette.textMuted,
                          size: 18,
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
