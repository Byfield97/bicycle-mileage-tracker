import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/models/component_categories.dart';
import '../../state/providers.dart';
import 'bike_photo_widget.dart';

Future<int?> showBikeEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  Bike? existingBike,
}) {
  return showDialog<int>(
    context: context,
    builder: (context) => _BikeEditorDialog(existingBike: existingBike),
  );
}

class _BikeEditorDialog extends ConsumerStatefulWidget {
  const _BikeEditorDialog({this.existingBike});

  final Bike? existingBike;

  @override
  ConsumerState<_BikeEditorDialog> createState() => _BikeEditorDialogState();
}

class _BikeEditorDialogState extends ConsumerState<_BikeEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _brandController;
  late final TextEditingController _modelController;
  late final TextEditingController _serialNumberController;
  late final TextEditingController _stravaGearController;
  late final TextEditingController _initialDistanceController;
  late final TextEditingController _notesController;
  late final List<int> _availableYears;
  int? _modelYear;
  late String _bikeType;

  String? _existingPhotoFileName;
  String? _pickedPhotoLocalPath;
  bool _removePhoto = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final bike = widget.existingBike;
    final unit = ref.read(distanceUnitProvider);
    _availableYears = getBikeModelYears();

    _nameController = TextEditingController(text: bike?.name ?? '');
    _modelYear = bike?.modelYear;
    if (_modelYear != null && !_availableYears.contains(_modelYear)) {
      _availableYears.add(_modelYear!);
      _availableYears.sort((a, b) => b.compareTo(a));
    }

    // If editing a legacy bike that only had combined `brandModel`, seed brand
    final initialBrand = (bike != null &&
            bike.brand.trim().isEmpty &&
            bike.model.trim().isEmpty &&
            bike.brandModel.trim().isNotEmpty)
        ? bike.brandModel.trim()
        : (bike?.brand ?? '');
    _brandController = TextEditingController(text: initialBrand);
    _modelController = TextEditingController(text: bike?.model ?? '');
    _serialNumberController =
        TextEditingController(text: bike?.serialNumber ?? '');
    _stravaGearController =
        TextEditingController(text: bike?.stravaGearName ?? '');
    _initialDistanceController = TextEditingController(
      text: bike == null || bike.initialDistanceMeters == 0
          ? ''
          : unit.fromMeters(bike.initialDistanceMeters).toStringAsFixed(1),
    );
    _notesController = TextEditingController(text: bike?.notes ?? '');
    _bikeType = bike != null && kBikeTypes.contains(bike.bikeType)
        ? bike.bikeType
        : kBikeTypes.first;
    _existingPhotoFileName = bike?.photoFileName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _serialNumberController.dispose();
    _stravaGearController.dispose();
    _initialDistanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    const imageGroup = XTypeGroup(
      label: 'Images',
      extensions: ['jpg', 'jpeg', 'png', 'webp', 'heic'],
    );
    final file = await openFile(acceptedTypeGroups: [imageGroup]);
    if (file == null) return;
    setState(() {
      _pickedPhotoLocalPath = file.path;
      _removePhoto = false;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final repo = ref.read(repositoryProvider);
      final photoStorage = ref.read(bikePhotoStorageProvider);
      final unit = ref.read(distanceUnitProvider);
      final initialVal =
          double.tryParse(_initialDistanceController.text.trim()) ?? 0.0;
      final initialMeters = unit.toMeters(initialVal);

      String? finalPhotoFileName = _existingPhotoFileName;
      if (_pickedPhotoLocalPath != null) {
        finalPhotoFileName =
            await photoStorage.savePhotoFromPath(_pickedPhotoLocalPath!);
      } else if (_removePhoto) {
        finalPhotoFileName = null;
      }

      final cleanBrand = _brandController.text.trim();
      final cleanModel = _modelController.text.trim();
      final combinedBrandModel = [
        if (_modelYear != null) '$_modelYear',
        if (cleanBrand.isNotEmpty) cleanBrand,
        if (cleanModel.isNotEmpty) cleanModel,
      ].join(' ');

      final existing = widget.existingBike;
      if (existing == null) {
        final newId = await repo.addBike(
          name: _nameController.text,
          modelYear: _modelYear,
          brand: cleanBrand,
          model: cleanModel,
          brandModel: combinedBrandModel,
          serialNumber: _serialNumberController.text,
          bikeType: _bikeType,
          stravaGearName: _stravaGearController.text,
          initialDistanceMeters: initialMeters,
          notes: _notesController.text,
          photoFileName: finalPhotoFileName,
        );
        if (mounted) Navigator.of(context).pop(newId);
      } else {
        final gear = _stravaGearController.text.trim();
        await repo.updateBike(
          existing.copyWith(
            name: _nameController.text.trim(),
            modelYear: Value(_modelYear),
            brand: cleanBrand,
            model: cleanModel,
            brandModel: combinedBrandModel,
            serialNumber: _serialNumberController.text.trim(),
            bikeType: _bikeType,
            stravaGearName: Value(gear.isEmpty ? null : gear),
            initialDistanceMeters: initialMeters,
            notes: _notesController.text.trim(),
            photoFileName: Value(finalPhotoFileName),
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
    final isEdit = widget.existingBike != null;
    final hasVisiblePhoto = _pickedPhotoLocalPath != null ||
        (!_removePhoto &&
            _existingPhotoFileName != null &&
            _existingPhotoFileName!.isNotEmpty);

    return AlertDialog(
      title: Text(isEdit ? 'Edit Bicycle' : 'Add Bicycle'),
      content: SizedBox(
        width: 540,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Bike Photo Upload Section
                Row(
                  children: [
                    SizedBox(
                      width: 112,
                      height: 80,
                      child: _pickedPhotoLocalPath != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(_pickedPhotoLocalPath!),
                                fit: BoxFit.cover,
                              ),
                            )
                          : BikePhotoView(
                              photoFileName:
                                  _removePhoto ? null : _existingPhotoFileName,
                              width: 112,
                              height: 80,
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bicycle Photo',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _pickPhoto,
                                icon: const Icon(
                                  Icons.photo_camera_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  hasVisiblePhoto
                                      ? 'Change Photo'
                                      : 'Upload Photo',
                                ),
                              ),
                              if (hasVisiblePhoto)
                                TextButton(
                                  onPressed: () => setState(() {
                                    _pickedPhotoLocalPath = null;
                                    _removePhoto = true;
                                  }),
                                  child: const Text('Remove'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  autofocus: !isEdit,
                  decoration: const InputDecoration(
                    labelText: 'Bicycle Name *',
                    hintText: 'e.g. Tarmac SL7, Commuter, Cargo Rig',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Name is required'
                      : null,
                ),
                const SizedBox(height: 14),
                // Separate Year (dropdown), Brand, and Model
                Row(
                  children: [
                    SizedBox(
                      width: 116,
                      child: DropdownButtonFormField<int?>(
                        initialValue: _modelYear,
                        isExpanded: true,
                        menuMaxHeight: 320,
                        decoration: const InputDecoration(labelText: 'Year'),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text(
                              '—',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          ..._availableYears.map(
                            (y) => DropdownMenuItem<int?>(
                              value: y,
                              child: Text(
                                '$y',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (v) => setState(() => _modelYear = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _brandController,
                        decoration: const InputDecoration(
                          labelText: 'Brand',
                          hintText: 'e.g. Univega, Tarran',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _modelController,
                        decoration: const InputDecoration(
                          labelText: 'Model',
                          hintText: 'e.g. Gran Turismo, T1 Pro',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Type (with Cargo & E-Cargo) and Serial Number (S/N)
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _bikeType,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: kBikeTypes
                            .map(
                              (t) => DropdownMenuItem(
                                value: t,
                                child: Text(
                                  t,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _bikeType = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _serialNumberController,
                        decoration: const InputDecoration(
                          labelText: 'Serial Number (S/N)',
                          hintText: 'Frame / bottom bracket S/N',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _initialDistanceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Starting Mileage (${unit.shortLabel})',
                          hintText: '0.0',
                          helperText: 'Optional pre-Strava baseline',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null;
                          final n = double.tryParse(v.trim());
                          if (n == null || n < 0) return 'Enter a valid number';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stravaGearController,
                        decoration: const InputDecoration(
                          labelText: 'Strava Gear Name',
                          hintText: 'Exact Activity Gear name',
                          helperText: 'Auto-matches CSV imports',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Frame size, tire clearance, build details, etc.',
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
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(isEdit ? 'Save Changes' : 'Add Bicycle'),
        ),
      ],
    );
  }
}
