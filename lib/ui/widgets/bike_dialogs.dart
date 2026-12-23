import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/component_categories.dart';
import '../../state/providers.dart';
import '../theme/app_theme.dart';
import 'bike_bar_icons.dart';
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
  late BikeBarStyle _iconStyle;
  late BikeBarCompanion _iconCompanion;
  bool _userManuallyPickedIcon = false;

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

    if (bike != null) {
      _iconStyle = resolveBikeBarStyle(bike);
      _iconCompanion = resolveBikeBarCompanion(bike);
      _userManuallyPickedIcon = bike.iconStyle != null;
    } else {
      _iconStyle = inferBikeBarStyle(bikeType: _bikeType);
      _iconCompanion = BikeBarCompanion.none;
    }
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

  void _maybeAutoUpdateIconStyle() {
    if (_userManuallyPickedIcon) return;
    final inferred = inferBikeBarStyle(
      name: _nameController.text,
      brand: _brandController.text,
      model: _modelController.text,
      bikeType: _bikeType,
    );
    if (inferred != _iconStyle) {
      setState(() {
        _iconStyle = inferred;
        if (!_iconStyle.supportsCompanion) {
          _iconCompanion = BikeBarCompanion.none;
        }
      });
    }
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
      final effectiveCompanion = _iconStyle.supportsCompanion
          ? _iconCompanion.storageKey
          : BikeBarCompanion.none.storageKey;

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
          iconStyle: _iconStyle.storageKey,
          iconCompanion: effectiveCompanion,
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
            iconStyle: Value(_iconStyle.storageKey),
            iconCompanion: Value(effectiveCompanion),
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
    final scheme = Theme.of(context).colorScheme;
    final isEdit = widget.existingBike != null;
    final hasVisiblePhoto = _pickedPhotoLocalPath != null ||
        (!_removePhoto &&
            _existingPhotoFileName != null &&
            _existingPhotoFileName!.isNotEmpty);

    return AlertDialog(
      title: Text(isEdit ? 'Edit Bicycle' : 'Add Bicycle'),
      content: SizedBox(
        width: 580,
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
                      width: 118,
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
                              bikeBarStyle: _iconStyle,
                              bikeBarCompanion: _iconCompanion,
                              width: 118,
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

                // BikeBar Icon & Diagram Style Picker
                Text(
                  'Icon & Workshop Diagram Style (BikeBar)',
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BikeBarStyle.values.map((style) {
                    final selected = style == _iconStyle;
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() {
                        _iconStyle = style;
                        _userManuallyPickedIcon = true;
                        if (!style.supportsCompanion) {
                          _iconCompanion = BikeBarCompanion.none;
                        }
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 176,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? scheme.primaryContainer.withValues(alpha: 0.65)
                              : scheme.surfaceContainerHighest
                                  .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            width: selected ? 1.8 : 1.0,
                            color: selected
                                ? AppTheme.stravaOrange
                                : scheme.outlineVariant,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            BikeBarIcon(
                              style: style,
                              companion: selected
                                  ? _iconCompanion
                                  : BikeBarCompanion.none,
                              color: selected
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface,
                              accentColor: selected
                                  ? AppTheme.stravaOrange
                                  : scheme.primary,
                              width: 82,
                              height: 36,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              style.displayName,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

                if (_iconStyle.supportsCompanion) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Cargo & Companions',
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: BikeBarCompanion.values.map((comp) {
                      return ChoiceChip(
                        label: Text(comp.displayName),
                        selected: _iconCompanion == comp,
                        onSelected: (_) => setState(() {
                          _iconCompanion = comp;
                          _userManuallyPickedIcon = true;
                        }),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 16),

                TextFormField(
                  controller: _nameController,
                  autofocus: !isEdit,
                  onChanged: (_) => _maybeAutoUpdateIconStyle(),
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
                        onChanged: (_) => _maybeAutoUpdateIconStyle(),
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
                        onChanged: (_) => _maybeAutoUpdateIconStyle(),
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
                          if (v != null) {
                            setState(() => _bikeType = v);
                            _maybeAutoUpdateIconStyle();
                          }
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
