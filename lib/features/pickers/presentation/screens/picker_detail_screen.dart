import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:random_picker/core/utils/guarded_action.dart';
import 'package:random_picker/features/pickers/domain/option_picker.dart';
import 'package:random_picker/features/pickers/domain/picker_option.dart';
import 'package:random_picker/features/pickers/presentation/view_models/pick_result_view_model.dart';
import 'package:random_picker/features/pickers/presentation/view_models/picker_detail_view_model.dart';
import 'package:random_picker/features/pickers/presentation/view_models/search_view_model.dart';
import 'package:random_picker/features/pickers/presentation/widgets/option_label_sheet.dart';
import 'package:random_picker/features/pickers/presentation/widgets/search_widgets.dart';

/// Detail screen for a single picker: lists its options with add, rename,
/// and delete actions.
class PickerDetailScreen extends ConsumerWidget {
  const PickerDetailScreen({required this.pickerId, super.key});

  final int pickerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(pickerDetailsProvider(pickerId));
    final query = ref.watch(optionSearchProvider);
    final search = ref.read(optionSearchProvider.notifier);
    return PopScope(
      // Back closes search first, then leaves the screen.
      canPop: query == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) search.close();
      },
      child: Scaffold(
        appBar: AppBar(
          title: query == null
              ? Text(details.value?.picker.name ?? 'Picker')
              : SearchAppBarField(
                  hint: 'Search options',
                  onChanged: search.update,
                ),
          actions: [
            if (query == null)
              IconButton(
                icon: const Icon(Icons.search),
                tooltip: 'Search options',
                onPressed: search.open,
              )
            else
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Close search',
                onPressed: search.close,
              ),
          ],
        ),
        body: details.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => const _ErrorState(),
          data: (pickerDetails) => pickerDetails == null
              ? const _NotFoundState()
              : _PickerBody(
                  pickerId: pickerId,
                  options: pickerDetails.options,
                  query: query ?? '',
                ),
        ),
        bottomNavigationBar: _PickBar(pickerId: pickerId),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            // A new option might not match the filter; don't hide it.
            search.close();
            unawaited(showOptionLabelSheet(context, ref, pickerId: pickerId));
          },
          tooltip: 'Add option',
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

/// The options list (or its empty state), with the latest pick on top.
class _PickerBody extends ConsumerWidget {
  const _PickerBody({
    required this.pickerId,
    required this.options,
    required this.query,
  });

  final int pickerId;
  final List<PickerOption> options;

  /// Search text; filters only what is listed. Picking always draws from all
  /// [options].
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pickedId = ref.watch(pickResultProvider(pickerId));
    final picked = options.where((option) => option.id == pickedId).firstOrNull;
    final shown = filterOptions(options, query);
    return Column(
      children: [
        if (picked != null) _PickResult(label: picked.label),
        Expanded(
          child: options.isEmpty
              ? const _EmptyOptionsState()
              : shown.isEmpty
                  ? NoMatchesState(query: query)
                  : _OptionList(pickerId: pickerId, options: shown),
        ),
      ],
    );
  }
}

/// Prominent display of the picked option.
class _PickResult extends StatelessWidget {
  const _PickResult({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: 'Result: $label',
      excludeSemantics: true,
      child: Card(
        color: colorScheme.tertiary,
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Text(
                  'Result',
                  style: textTheme.labelLarge?.copyWith(
                    color: colorScheme.onTertiary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: textTheme.headlineMedium?.copyWith(
                    color: colorScheme.onTertiary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width, bottom-anchored Pick button with guidance when disabled.
class _PickBar extends ConsumerWidget {
  const _PickBar({required this.pickerId});

  final int pickerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(pickerDetailsProvider(pickerId)).value;
    if (details == null) {
      return const SizedBox.shrink();
    }
    final options = details.options;
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = canPickFrom(options.length);
    final hasResult = ref.watch(pickResultProvider(pickerId)) != null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!enabled)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Add at least $minOptionsToPick options to pick.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  // A minimum rather than a fixed height, so large font
                  // scales grow the button instead of clipping the label.
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: colorScheme.tertiary,
                  foregroundColor: colorScheme.onTertiary,
                ),
                onPressed: enabled ? () => _pick(context, ref, options) : null,
                icon: const Icon(Icons.casino_outlined),
                label: Text(hasResult ? 'Pick again' : 'Pick'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Picks an option and announces it, since a repeated result would not
  /// change the screen's semantics and so would otherwise stay silent.
  void _pick(BuildContext context, WidgetRef ref, List<PickerOption> options) {
    final picked = ref
        .read(pickResultProvider(pickerId).notifier)
        .pick(options);
    if (picked == null) {
      return;
    }
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        'Result: ${picked.label}',
        Directionality.of(context),
      ),
    );
  }
}

class _OptionList extends ConsumerWidget {
  const _OptionList({required this.pickerId, required this.options});

  final int pickerId;
  final List<PickerOption> options;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      // Bottom padding keeps the last option clear of the add-option FAB.
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 88),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final option = options[index];
        return ListTile(
          title: Text(option.label),
          trailing: PopupMenuButton<_OptionAction>(
            tooltip: 'Actions for ${option.label}',
            onSelected: (action) => _handleAction(context, ref, option, action),
            itemBuilder: (context) => const [
              PopupMenuItem(value: _OptionAction.rename, child: Text('Rename')),
              PopupMenuItem(value: _OptionAction.delete, child: Text('Delete')),
            ],
          ),
        );
      },
    );
  }

  void _handleAction(
    BuildContext context,
    WidgetRef ref,
    PickerOption option,
    _OptionAction action,
  ) {
    switch (action) {
      case _OptionAction.rename:
        unawaited(
          showOptionLabelSheet(
            context,
            ref,
            pickerId: pickerId,
            optionId: option.id,
            initialLabel: option.label,
          ),
        );
      case _OptionAction.delete:
        unawaited(_deleteWithUndo(context, ref, option));
    }
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    WidgetRef ref,
    PickerOption option,
  ) async {
    final viewModel = ref.read(pickerDetailViewModelProvider);
    final messenger = ScaffoldMessenger.of(context);
    final deleted = await runGuarded(
      messenger,
      () => viewModel.deleteOption(option.id),
      failureMessage: 'Could not delete the option. Please try again.',
    );
    if (!deleted) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted "${option.label}"'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => unawaited(
            runGuarded(
              messenger,
              () => viewModel.addOption(option.pickerId, option.label),
              failureMessage: 'Could not restore the option.',
            ),
          ),
        ),
      ),
    );
  }
}

enum _OptionAction { rename, delete }

class _EmptyOptionsState extends StatelessWidget {
  const _EmptyOptionsState();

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
            Icon(Icons.list_alt_outlined, size: 64, color: colorScheme.primary),
            const SizedBox(height: 16),
            Text('No options yet', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Add an option to get this picker started.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _NotFoundState extends StatelessWidget {
  const _NotFoundState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('This picker no longer exists.'));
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
              'Something went wrong loading this picker.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
