import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:random_picker/app/router.dart';
import 'package:random_picker/core/utils/guarded_action.dart';
import 'package:random_picker/features/pickers/domain/picker_summary.dart';
import 'package:random_picker/features/pickers/presentation/view_models/home_view_model.dart';
import 'package:random_picker/features/pickers/presentation/widgets/delete_picker_dialog.dart';
import 'package:random_picker/features/pickers/presentation/widgets/picker_name_sheet.dart';
import 'package:random_picker/features/settings/presentation/widgets/theme_mode_button.dart';

/// Landing screen listing the user's saved pickers.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pickers = ref.watch(pickerSummariesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Random Picker'),
        actions: const [ThemeModeButton()],
      ),
      body: pickers.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const _ErrorState(),
        data: (summaries) => summaries.isEmpty
            ? const _EmptyState()
            : _PickerList(summaries: summaries),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => unawaited(showPickerNameSheet(context, ref)),
        tooltip: 'New picker',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _PickerList extends ConsumerWidget {
  const _PickerList({required this.summaries});

  final List<PickerSummary> summaries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: summaries.length,
      itemBuilder: (context, index) {
        final summary = summaries[index];
        return ListTile(
          // Decorative initial; the title already carries the name.
          leading: ExcludeSemantics(
            child: CircleAvatar(
              child: Text(summary.picker.name.characters.first.toUpperCase()),
            ),
          ),
          title: Text(summary.picker.name),
          subtitle: Text(_optionCountLabel(summary.optionCount)),
          onTap: () => context.push(
            AppRoutes.pickerDetailPath(summary.picker.id),
          ),
          trailing: PopupMenuButton<_PickerAction>(
            tooltip: 'Actions for ${summary.picker.name}',
            onSelected: (action) =>
                _handleAction(context, ref, summary, action),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _PickerAction.rename,
                child: Text('Rename'),
              ),
              PopupMenuItem(
                value: _PickerAction.duplicate,
                child: Text('Duplicate'),
              ),
              PopupMenuItem(
                value: _PickerAction.delete,
                child: Text('Delete'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _handleAction(
    BuildContext context,
    WidgetRef ref,
    PickerSummary summary,
    _PickerAction action,
  ) {
    switch (action) {
      case _PickerAction.rename:
        unawaited(
          showPickerNameSheet(
            context,
            ref,
            pickerId: summary.picker.id,
            initialName: summary.picker.name,
          ),
        );
      case _PickerAction.duplicate:
        unawaited(_duplicate(context, ref, summary));
      case _PickerAction.delete:
        unawaited(
          confirmDeletePicker(
            context,
            ref,
            pickerId: summary.picker.id,
            pickerName: summary.picker.name,
          ),
        );
    }
  }

  Future<void> _duplicate(
    BuildContext context,
    WidgetRef ref,
    PickerSummary summary,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final succeeded = await runGuarded(
      messenger,
      () => ref.read(homeViewModelProvider).duplicatePicker(summary.picker.id),
      failureMessage: 'Could not duplicate the picker. Please try again.',
    );
    if (succeeded) {
      messenger.showSnackBar(
        SnackBar(content: Text('Duplicated "${summary.picker.name}"')),
      );
    }
  }

  String _optionCountLabel(int count) =>
      count == 1 ? '1 option' : '$count options';
}

enum _PickerAction { rename, duplicate, delete }

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.casino_outlined,
              size: 64,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text('No pickers yet', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Create a picker to let chance decide for you.',
              style: textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: colorScheme.error),
            const SizedBox(height: 16),
            const Text(
              'Something went wrong loading your pickers.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
