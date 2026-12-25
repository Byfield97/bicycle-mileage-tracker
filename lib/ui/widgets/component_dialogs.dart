import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../data/repositories/tracker_repository.dart';
import '../../domain/models/component_categories.dart';
import '../../domain/services/mileage_calculator.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import 'cycling_visuals.dart';
import 'status_badges.dart';

Future<int?> showComponentEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  required int bikeId,
  BikeComponent? existingComponent,
}) {
  return AdaptiveLayout.showModal<int>(
    context: context,
    desktopMaxWidth: 540,
    builder: (ctx, isCompact) => _ComponentEditorDialog(
      bikeId: bikeId,
      existingComponent: existingComponent,
      isCompact: isCompact,
    ),
  );
}

Future<bool?> showLogServiceDialog(
  BuildContext context,
  WidgetRef ref, {
  required BikeComponent component,
}) {
  return AdaptiveLayout.showModal<bool>(
    context: context,
    desktopMaxWidth: 460,
    builder: (ctx, isCompact) => _LogServiceDialog(
      component: component,
      isCompact: isCompact,
    ),
  );
}

Future<bool?> showRetireReplaceDialog(
  BuildContext context,
  WidgetRef ref, {
  required BikeComponent component,
}) {
  return AdaptiveLayout.showModal<bool>(
    context: context,
    desktopMaxWidth: 500,
    builder: (ctx, isCompact) => _RetireReplaceDialog(
      component: component,
      isCompact: isCompact,
    ),
  );
}

Future<void> showComponentDetailDialog(
  BuildContext context,
  WidgetRef ref, {
  required int componentId,
  required String bikeName,
}) {
  return AdaptiveLayout.showModal<void>(
    context: context,
    desktopMaxWidth: 640,
    desktopMaxHeight: 740,
    builder: (ctx, isCompact) => _ComponentDetailDialog(
      componentId: componentId,
      bikeName: bikeName,
      isCompact: isCompact,
    ),
  );
}

/// Fast 2-tap component picker used by the iOS center `+` quick action dock so
/// cyclists can log a chain wax or brake service right from anywhere in the app.
Future<void> showQuickLogServicePickerSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final bikes = ref.read(bikesStreamProvider).value ?? const [];
  final bikeById = {for (final b in bikes) b.id: b};
  final allBikeStats = ref.read(allBikeStatsProvider).value ?? const [];

  final activeItems = <(Bike, BikeComponent, double?)>[];
  for (final bs in allBikeStats) {
    if (bs.bike.isArchived) continue;
    for (final compStats in bs.activeComponents) {
      activeItems.add((bs.bike, compStats.component, compStats.wearFraction));
    }
  }
  activeItems.sort((a, b) => (b.$3 ?? -1).compareTo(a.$3 ?? -1));

  if (activeItems.isEmpty) return;

  final chosen = await AdaptiveLayout.showModal<BikeComponent>(
    context: context,
    desktopMaxWidth: 480,
    builder: (ctx, isCompact) {
      final scheme = Theme.of(ctx).colorScheme;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Select Component to Service',
                    style: Theme.of(ctx)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: activeItems.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final item = activeItems[i];
                final bike = bikeById[item.$2.bikeId] ?? item.$1;
                final wear = item.$3;
                final pctLabel =
                    wear == null ? null : '${(wear * 100).round()}%';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      iconForComponentCategory(item.$2.category),
                      size: 18,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  title: Text(
                    item.$2.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${bike.name} • ${item.$2.category}'),
                  trailing: pctLabel == null
                      ? const Icon(Icons.chevron_right)
                      : Text(
                          pctLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: wear! >= 1.0
                                ? AppTheme.overdueColor
                                : wear >= 0.8
                                    ? AppTheme.dueSoonColor
                                    : AppTheme.healthyColor,
                          ),
                        ),
                  onTap: () => Navigator.of(ctx).pop(item.$2),
                );
              },
            ),
          ),
        ],
      );
    },
  );

  if (chosen != null && context.mounted) {
    await showLogServiceDialog(context, ref, component: chosen);
  }
}

class _ComponentEditorDialog extends ConsumerStatefulWidget {
  const _ComponentEditorDialog({
    required this.bikeId,
    this.existingComponent,
    required this.isCompact,
  });

  final int bikeId;
  final BikeComponent? existingComponent;
  final bool isCompact;

  @override
  ConsumerState<_ComponentEditorDialog> createState() =>
      _ComponentEditorDialogState();
}

class _ComponentEditorDialogState
    extends ConsumerState<_ComponentEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _initialDistanceController;
  late final TextEditingController _serviceIntervalController;
  late final TextEditingController _notesController;
  late String _category;
  late DateTime _installedDate;
  bool _saving = false;
  bool _userEditedInterval = false;

  @override
  void initState() {
    super.initState();
    final comp = widget.existingComponent;
    final unit = ref.read(distanceUnitProvider);
    _category = comp != null &&
            kComponentCategories.any((c) => c.name == comp.category)
        ? comp.category
        : kComponentCategories.first.name;
    _installedDate =
        comp?.installedAt ?? MileageCalculator.startOfDay(DateTime.now());
    _nameController = TextEditingController(text: comp?.name ?? '');
    _descriptionController = TextEditingController(text: comp?.description ?? '');
    _initialDistanceController = TextEditingController(
      text: comp == null || comp.initialDistanceMeters == 0
          ? ''
          : unit.fromMeters(comp.initialDistanceMeters).toStringAsFixed(1),
    );

    final initialIntervalMeters = comp != null
        ? comp.serviceIntervalMeters
        : findCategoryPreset(_category)?.suggestedIntervalMeters;
    _serviceIntervalController = TextEditingController(
      text: initialIntervalMeters == null
          ? ''
          : unit.fromMeters(initialIntervalMeters).toStringAsFixed(0),
    );
    _userEditedInterval = comp != null;
    _notesController = TextEditingController(text: comp?.notes ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _initialDistanceController.dispose();
    _serviceIntervalController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickInstallDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _installedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _installedDate = MileageCalculator.startOfDay(picked));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final repo = ref.read(repositoryProvider);
      final unit = ref.read(distanceUnitProvider);
      final initialVal =
          double.tryParse(_initialDistanceController.text.trim()) ?? 0.0;
      final intervalStr = _serviceIntervalController.text.trim();
      final intervalVal =
          intervalStr.isEmpty ? null : double.tryParse(intervalStr);

      final initialMeters = unit.toMeters(initialVal);
      final intervalMeters = (intervalVal != null && intervalVal > 0)
          ? unit.toMeters(intervalVal)
          : null;

      AppHaptics.medium();
      final existing = widget.existingComponent;
      if (existing == null) {
        final newId = await repo.addComponent(
          bikeId: widget.bikeId,
          name: _nameController.text,
          category: _category,
          description: _descriptionController.text,
          installedAt: _installedDate,
          initialDistanceMeters: initialMeters,
          serviceIntervalMeters: intervalMeters,
          notes: _notesController.text,
        );
        if (mounted) Navigator.of(context).pop(newId);
      } else {
        await repo.updateComponent(
          existing.copyWith(
            name: _nameController.text.trim(),
            category: _category,
            description: _descriptionController.text.trim(),
            installedAt: _installedDate,
            initialDistanceMeters: initialMeters,
            serviceIntervalMeters: Value(intervalMeters),
            notes: _notesController.text.trim(),
          ),
        );
        if (mounted) Navigator.of(context).pop(existing.id);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    final isEdit = widget.existingComponent != null;
    final compact = widget.isCompact;
    final dateLabel = DateFormat.yMMMd().format(_installedDate);

    final nameField = TextFormField(
      controller: _nameController,
      autofocus: !isEdit && !compact,
      decoration: const InputDecoration(
        labelText: 'Component Name *',
        hintText: 'e.g. Shimano Ultegra 12sp Chain',
      ),
      validator: (v) =>
          (v == null || v.trim().isEmpty) ? 'Name is required' : null,
    );

    final categoryField = DropdownButtonFormField<String>(
      initialValue: _category,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Category'),
      items: kComponentCategories
          .map(
            (c) => DropdownMenuItem(
              value: c.name,
              child: Text(c.name, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (v) {
        if (v == null) return;
        setState(() {
          _category = v;
          if (!_userEditedInterval) {
            final preset = findCategoryPreset(v);
            final suggested = preset?.suggestedIntervalMeters;
            _serviceIntervalController.text = suggested == null
                ? ''
                : unit.fromMeters(suggested).toStringAsFixed(0);
          }
        });
      },
    );

    final installDateField = InkWell(
      onTap: _pickInstallDate,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Date Installed *',
          suffixIcon: Icon(Icons.calendar_today, size: 18),
        ),
        child: Text(dateLabel),
      ),
    );

    final intervalField = TextFormField(
      controller: _serviceIntervalController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (_) => _userEditedInterval = true,
      decoration: InputDecoration(
        labelText: 'Service Interval (${unit.shortLabel})',
        hintText: 'Optional (e.g. 2000)',
      ),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return null;
        final n = double.tryParse(v.trim());
        if (n == null || n <= 0) return 'Must be > 0';
        return null;
      },
    );

    return AdaptiveModalScaffold(
      title: isEdit ? 'Edit Component' : 'Add Component',
      isCompact: compact,
      primaryLabel: isEdit ? 'Save' : 'Add',
      primaryEnabled: !_saving,
      onPrimary: _save,
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (compact) ...[
              nameField,
              const SizedBox(height: 12),
              categoryField,
            ] else
              Row(
                children: [
                  Expanded(flex: 3, child: nameField),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: categoryField),
                ],
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Short Description *',
                hintText: 'e.g. Hot-waxed CN-M8100 116 links, quick-link',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please include a short description'
                  : null,
            ),
            const SizedBox(height: 14),
            if (compact) ...[
              installDateField,
              const SizedBox(height: 12),
              intervalField,
            ] else
              Row(
                children: [
                  Expanded(child: installDateField),
                  const SizedBox(width: 12),
                  Expanded(child: intervalField),
                ],
              ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _initialDistanceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Initial / Prior Mileage (${unit.shortLabel})',
                hintText: '0.0',
                helperText:
                    'Use if installed with existing miles or pre-Strava history',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                final n = double.tryParse(v.trim());
                if (n == null || n < 0) return 'Enter a valid number';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'Purchase shop, torque spec, wear notes...',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogServiceDialog extends ConsumerStatefulWidget {
  const _LogServiceDialog({
    required this.component,
    required this.isCompact,
  });

  final BikeComponent component;
  final bool isCompact;

  @override
  ConsumerState<_LogServiceDialog> createState() => _LogServiceDialogState();
}

class _LogServiceDialogState extends ConsumerState<_LogServiceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  DateTime _servicedDate = MileageCalculator.endOfDay(DateTime.now());
  bool _resetsCounter = true;
  bool _saving = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _servicedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _servicedDate = MileageCalculator.endOfDay(picked));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      AppHaptics.medium();
      await ref.read(repositoryProvider).addServiceEvent(
            componentId: widget.component.id,
            servicedAt: _servicedDate,
            description: _descriptionController.text,
            resetsServiceCounter: _resetsCounter,
          );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveModalScaffold(
      title: 'Log Service',
      isCompact: widget.isCompact,
      primaryLabel: 'Save',
      primaryEnabled: !_saving,
      onPrimary: _save,
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.component.name,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Service Date',
                  suffixIcon: Icon(Icons.calendar_today, size: 18),
                ),
                child: Text(DateFormat.yMMMd().format(_servicedDate)),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              autofocus: !widget.isCompact,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Service Performed *',
                hintText:
                    'e.g. Re-waxed chain, topped up 60ml sealant, bled rear brake',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please describe the service performed'
                  : null,
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Reset miles since last service'),
              subtitle: const Text(
                'Turn off for general inspections that should not reset the service counter.',
              ),
              value: _resetsCounter,
              onChanged: (v) => setState(() => _resetsCounter = v),
            ),
          ],
        ),
      ),
    );
  }
}

class _RetireReplaceDialog extends ConsumerStatefulWidget {
  const _RetireReplaceDialog({
    required this.component,
    required this.isCompact,
  });

  final BikeComponent component;
  final bool isCompact;

  @override
  ConsumerState<_RetireReplaceDialog> createState() =>
      _RetireReplaceDialogState();
}

class _RetireReplaceDialogState extends ConsumerState<_RetireReplaceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _retirementNoteController = TextEditingController();
  late final TextEditingController _replacementNameController;
  late final TextEditingController _replacementDescController;
  late final TextEditingController _replacementIntervalController;
  DateTime _retiredAt = DateTime.now();
  bool _installReplacement = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final unit = ref.read(distanceUnitProvider);
    _replacementNameController = TextEditingController(
      text: widget.component.name,
    );
    _replacementDescController = TextEditingController(
      text: widget.component.description,
    );
    final interval = widget.component.serviceIntervalMeters;
    _replacementIntervalController = TextEditingController(
      text:
          interval == null ? '' : unit.fromMeters(interval).toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _retirementNoteController.dispose();
    _replacementNameController.dispose();
    _replacementDescController.dispose();
    _replacementIntervalController.dispose();
    super.dispose();
  }

  Future<void> _pickRetireDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _retiredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _retiredAt = MileageCalculator.endOfDay(picked));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final unit = ref.read(distanceUnitProvider);
      NewReplacementComponent? replacement;
      if (_installReplacement) {
        final intervalVal =
            double.tryParse(_replacementIntervalController.text.trim());
        replacement = NewReplacementComponent(
          name: _replacementNameController.text,
          category: widget.component.category,
          description: _replacementDescController.text,
          serviceIntervalMeters: (intervalVal != null && intervalVal > 0)
              ? unit.toMeters(intervalVal)
              : null,
        );
      }

      AppHaptics.medium();
      await ref.read(repositoryProvider).retireAndOptionallyReplaceComponent(
            componentId: widget.component.id,
            retiredAt: _retiredAt,
            retirementNote: _retirementNoteController.text,
            replacement: replacement,
          );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(distanceUnitProvider);
    return AdaptiveModalScaffold(
      title: 'Retire / Swap',
      isCompact: widget.isCompact,
      primaryLabel: _installReplacement ? 'Swap' : 'Retire',
      primaryEnabled: !_saving,
      onPrimary: _submit,
      body: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.component.name} — historical mileage up to the retirement date stays locked on this component.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _pickRetireDate,
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Date Retired',
                  suffixIcon: Icon(Icons.calendar_today, size: 18),
                ),
                child: Text(DateFormat.yMMMd().format(_retiredAt)),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _retirementNoteController,
              decoration: const InputDecoration(
                labelText: 'Retirement Reason (optional)',
                hintText: 'e.g. Reached 0.5% chain stretch, sidewall cut',
              ),
            ),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Install replacement component now'),
              subtitle: const Text(
                'Creates a fresh active component starting on the retirement date.',
              ),
              value: _installReplacement,
              onChanged: (v) => setState(() => _installReplacement = v),
            ),
            if (_installReplacement) ...[
              const SizedBox(height: 10),
              TextFormField(
                controller: _replacementNameController,
                decoration: const InputDecoration(
                  labelText: 'Replacement Name *',
                ),
                validator: (v) => (_installReplacement &&
                        (v == null || v.trim().isEmpty))
                    ? 'Required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _replacementDescController,
                decoration: const InputDecoration(
                  labelText: 'Replacement Short Description *',
                ),
                validator: (v) => (_installReplacement &&
                        (v == null || v.trim().isEmpty))
                    ? 'Required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _replacementIntervalController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText:
                      'Replacement Service Interval (${unit.shortLabel})',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ComponentDetailDialog extends ConsumerWidget {
  const _ComponentDetailDialog({
    required this.componentId,
    required this.bikeName,
    required this.isCompact,
  });

  final int componentId;
  final String bikeName;
  final bool isCompact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(distanceUnitProvider);
    final components = ref.watch(componentsStreamProvider).value ?? const [];
    final rides = ref.watch(ridesStreamProvider).value ?? const [];
    final allServices = ref.watch(serviceEventsStreamProvider).value ?? const [];

    BikeComponent? component;
    for (final c in components) {
      if (c.id == componentId) {
        component = c;
        break;
      }
    }

    if (component == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Component Removed'),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }

    final comp = component;
    final compServices = allServices
        .where((e) => e.componentId == comp.id)
        .toList()
      ..sort((a, b) => b.servicedAt.compareTo(a.servicedAt));

    final stats = MileageCalculator.computeComponentStats(
      component: comp,
      bikeRides: rides,
      componentServices: compServices,
    );

    final scheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat.yMMMd();

    return Padding(
      padding: EdgeInsets.all(isCompact ? 18 : 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChainringWearGauge(stats: stats, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Chip(
                          label: Text(comp.category),
                          visualDensity: VisualDensity.compact,
                        ),
                        MaintenanceStatusPill(
                          status: stats.status,
                          isRetired: stats.isRetired,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      comp.name,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$bikeName • ${comp.description}',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetricPill(
                label: 'Total Mileage',
                value: unit.format(stats.totalDistanceMeters),
              ),
              _MetricPill(
                label: 'Since Last Service',
                value: unit.format(stats.distanceSinceServiceMeters),
              ),
              _MetricPill(
                label: 'Installed',
                value: dateFmt.format(comp.installedAt),
              ),
              if (comp.retiredAt != null)
                _MetricPill(
                  label: 'Retired',
                  value: dateFmt.format(comp.retiredAt!),
                ),
              _MetricPill(
                label: 'Last Serviced',
                value: stats.lastServicedAt == null
                    ? 'Never'
                    : dateFmt.format(stats.lastServicedAt!),
              ),
            ],
          ),
          if (stats.serviceIntervalMeters != null && !stats.isRetired) ...[
            const SizedBox(height: 14),
            WearProgressBar(stats: stats, unit: unit),
          ],
          if (comp.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                comp.notes,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Service History (${compServices.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (!stats.isRetired)
                FilledButton.tonalIcon(
                  onPressed: () => showLogServiceDialog(
                    context,
                    ref,
                    component: comp,
                  ),
                  icon: const Icon(Icons.build_outlined, size: 17),
                  label: const Text('Log Service'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 80, maxHeight: 240),
              child: compServices.isEmpty
                  ? Center(
                      child: Text(
                        'No service events logged yet.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: compServices.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final event = compServices[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: event.resetsServiceCounter
                                ? scheme.primaryContainer
                                : scheme.surfaceContainerHighest,
                            child: Icon(
                              event.resetsServiceCounter
                                  ? Icons.restart_alt_rounded
                                  : Icons.visibility_outlined,
                              size: 17,
                              color: event.resetsServiceCounter
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          title: Text(event.description),
                          subtitle: Text(
                            '${dateFmt.format(event.servicedAt)} • ${event.resetsServiceCounter ? 'Reset counter' : 'Inspection only'}',
                          ),
                          trailing: IconButton(
                            tooltip: 'Delete service event',
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () => ref
                                .read(repositoryProvider)
                                .deleteServiceEvent(event.id),
                          ),
                        );
                      },
                    ),
            ),
          ),
          const Divider(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.overdueColor,
                ),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Component?'),
                      content: Text(
                        'Delete "${comp.name}" and its service history? Rides on $bikeName will not be affected.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.overdueColor,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await ref
                        .read(repositoryProvider)
                        .deleteComponent(comp.id);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Delete'),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => showComponentEditorDialog(
                      context,
                      ref,
                      bikeId: comp.bikeId,
                      existingComponent: comp,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit'),
                  ),
                  if (!stats.isRetired)
                    FilledButton.icon(
                      onPressed: () => showRetireReplaceDialog(
                        context,
                        ref,
                        component: comp,
                      ),
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: const Text('Retire / Swap'),
                    )
                  else
                    FilledButton.tonalIcon(
                      onPressed: () => ref
                          .read(repositoryProvider)
                          .unretireComponent(comp.id),
                      icon: const Icon(Icons.undo_rounded, size: 18),
                      label: const Text('Restore'),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w700)
                .merge(kTabularFigures),
          ),
        ],
      ),
    );
  }
}
