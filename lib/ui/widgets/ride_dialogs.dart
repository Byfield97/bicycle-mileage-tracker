import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/database/app_database.dart';
import '../../state/providers.dart';

const List<String> kRideActivityTypes = [
  'Ride',
  'Gravel Ride',
  'Mountain Bike Ride',
  'Virtual Ride',
  'E-Bike Ride',
  'Commute',
];

Future<int?> showRideEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  int? initialBikeId,
  Ride? existingRide,
}) {
  return showDialog<int>(
    context: context,
    builder: (context) => _RideEditorDialog(
      initialBikeId: initialBikeId,
      existingRide: existingRide,
    ),
  );
}

class _RideEditorDialog extends ConsumerStatefulWidget {
  const _RideEditorDialog({
    this.initialBikeId,
    this.existingRide,
  });

  final int? initialBikeId;
  final Ride? existingRide;

  @override
  ConsumerState<_RideEditorDialog> createState() => _RideEditorDialogState();
}

class _RideEditorDialogState extends ConsumerState<_RideEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _distanceController;
  late final TextEditingController _notesController;
  int? _selectedBikeId;
  late String _activityType;
  late DateTime _rideDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ride = widget.existingRide;
    final unit = ref.read(distanceUnitProvider);
    _selectedBikeId = ride?.bikeId ?? widget.initialBikeId;
    _nameController = TextEditingController(text: ride?.name ?? '');
    _distanceController = TextEditingController(
      text: ride == null
          ? ''
          : unit.fromMeters(ride.distanceMeters).toStringAsFixed(2),
    );
    _notesController = TextEditingController(text: ride?.notes ?? '');
    _activityType = ride != null && kRideActivityTypes.contains(ride.activityType)
        ? ride.activityType
        : kRideActivityTypes.first;
    _rideDate = ride?.rideDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _distanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _rideDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 7)),
    );
    if (picked != null) {
      setState(() {
        _rideDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _rideDate.hour,
          _rideDate.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _selectedBikeId == null) return;
    setState(() => _saving = true);

    try {
      final repo = ref.read(repositoryProvider);
      final unit = ref.read(distanceUnitProvider);
      final distVal = double.parse(_distanceController.text.trim());
      final distMeters = unit.toMeters(distVal);

      final existing = widget.existingRide;
      if (existing == null) {
        final id = await repo.addManualRide(
          bikeId: _selectedBikeId!,
          name: _nameController.text,
          rideDate: _rideDate,
          distanceMeters: distMeters,
          activityType: _activityType,
          notes: _notesController.text,
        );
        if (mounted) Navigator.of(context).pop(id);
      } else {
        await repo.updateRide(
          existing.copyWith(
            bikeId: _selectedBikeId!,
            name: _nameController.text.trim().isEmpty
                ? 'Manual Ride'
                : _nameController.text.trim(),
            rideDate: _rideDate,
            distanceMeters: distMeters,
            activityType: _activityType,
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
    final bikes = ref.watch(bikesStreamProvider).value ?? const [];
    final isEdit = widget.existingRide != null;

    if (_selectedBikeId == null && bikes.isNotEmpty) {
      _selectedBikeId = bikes.first.id;
    }

    return AlertDialog(
      title: Text(isEdit ? 'Edit Ride' : 'Log Manual Ride'),
      content: SizedBox(
        width: 460,
        child: bikes.isEmpty
            ? const Text('Add a bicycle first before logging a ride.')
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<int>(
                        initialValue: bikes.any((b) => b.id == _selectedBikeId)
                            ? _selectedBikeId
                            : bikes.first.id,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Bicycle *'),
                        items: bikes
                            .map(
                              (b) => DropdownMenuItem(
                                value: b.id,
                                child: Text(
                                  b.isArchived ? '${b.name} (Archived)' : b.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _selectedBikeId = v),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _nameController,
                        autofocus: !isEdit,
                        decoration: const InputDecoration(
                          labelText: 'Ride Name',
                          hintText: 'e.g. Saturday Loop, Morning Commute',
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _distanceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Distance (${unit.shortLabel}) *',
                                hintText: 'e.g. 28.5',
                              ),
                              validator: (v) {
                                final n = double.tryParse((v ?? '').trim());
                                if (n == null || n <= 0) {
                                  return 'Enter distance > 0';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(10),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Ride Date *',
                                  suffixIcon:
                                      Icon(Icons.calendar_today, size: 18),
                                ),
                                child: Text(DateFormat.yMMMd().format(_rideDate)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _activityType,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Activity Type'),
                        items: kRideActivityTypes
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(t, overflow: TextOverflow.ellipsis),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _activityType = v);
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Notes',
                          hintText: 'Weather, route conditions, etc.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (bikes.isNotEmpty)
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(isEdit ? 'Save Ride' : 'Log Ride'),
          ),
      ],
    );
  }
}
