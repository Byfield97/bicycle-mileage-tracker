import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';
import '../../data/storage/bike_photo_picker.dart';
import '../../domain/models/bike_bar_style.dart';
import '../../domain/models/component_categories.dart';
import '../../state/providers.dart';
import '../adaptive/adaptive_layout.dart';
import '../theme/app_theme.dart';
import 'accent_color_picker.dart';
import 'bike_bar_icons.dart';
import 'bike_photo_widget.dart';
import 'liquid_glass_dropdown.dart';

Future<int?> showBikeEditorDialog(
  BuildContext context,
  WidgetRef ref, {
  Bike? existingBike,
}) {
  return AdaptiveLayout.showModal<int>(
    context: context,
    desktopMaxWidth: 600,
    desktopMaxHeight: 820,
    builder: (ctx, isCompact) => _BikeEditorDialog(
      existingBike: existingBike,
      isCompact: isCompact,
    ),
  );
}

class _BikeEditorDialog extends ConsumerStatefulWidget {
  const _BikeEditorDialog({
    this.existingBike,
    required this.isCompact,
  });

  final Bike? existingBike;
  final bool isCompact;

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
  Color? _accentColor;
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
      _accentColor = colorFromHex(bike.accentColorHex);
      _userManuallyPickedIcon = bike.iconStyle != null;
    } else {
      _iconStyle = inferBikeBarStyle(bikeType: _bikeType);
      _iconCompanion = BikeBarCompanion.none;
      _accentColor = null;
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
    final path = await BikePhotoPicker.pickPhotoPath(context);
    if (path == null) return;
    setState(() {
      _pickedPhotoLocalPath = path;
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
      final accentHex = _accentColor == null ? null : colorToHex(_accentColor!);

      final existing = widget.existingBike;
      AppHaptics.medium();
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
          accentColorHex: accentHex,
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
            accentColorHex: Value(accentHex),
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
    final compact = widget.isCompact;
    final hasVisiblePhoto = _pickedPhotoLocalPath != null ||
        (!_removePhoto &&
            _existingPhotoFileName != null &&
            _existingPhotoFileName!.isNotEmpty);

    return AdaptiveModalScaffold(
      title: isEdit ? 'Edit Bicycle' : 'Add Bicycle',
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
            // Bike Photo Upload Section
            Row(
              children: [
                SizedBox(
                  width: compact ? 98 : 118,
                  height: compact ? 70 : 80,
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
                          accentColor: _accentColor,
                          width: compact ? 98 : 118,
                          height: compact ? 70 : 80,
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
                              hasVisiblePhoto ? 'Change Photo' : 'Add Photo',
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

            // BikeBar Icon & Diagram Style Picker (responsive 2-col on iPhone, 3-col on Mac)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Icon, Diagram & Bell Style (BikeBar)',
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                TextButton.icon(
                  onPressed: () => ref
                      .read(alertServiceProvider)
                      .playBell(_iconStyle),
                  icon: const Icon(Icons.volume_up_rounded, size: 15),
                  label: Text(_iconStyle.bellDisplayName),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = compact ? 2 : 3;
                const gap = 8.0;
                final cardW =
                    (constraints.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: BikeBarStyle.values.map((style) {
                    final selected = style == _iconStyle;
                    return Material(
                      type: MaterialType.transparency,
                      borderRadius: BorderRadius.circular(10),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          AppHaptics.selection();
                          setState(() {
                            _iconStyle = style;
                            _userManuallyPickedIcon = true;
                            if (!style.supportsCompanion) {
                              _iconCompanion = BikeBarCompanion.none;
                            }
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOutCubic,
                          width: cardW,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? (_accentColor ?? scheme.primary)
                                    .withValues(alpha: 0.14)
                                : scheme.surfaceContainerHighest
                                    .withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              width: selected ? 1.6 : 0.8,
                              color: selected
                                  ? (_accentColor ?? scheme.primary)
                                  : scheme.outlineVariant,
                            ),
                          ),
                          child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Color.alphaBlend(
                                  (_accentColor ?? scheme.primary)
                                      .withValues(alpha: selected ? 0.22 : 0.10),
                                  const Color(0xFF242A33),
                                ),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: BikeBarIcon(
                                style: style,
                                companion: selected
                                    ? _iconCompanion
                                    : BikeBarCompanion.none,
                                color: Colors.white,
                                accentColor: _accentColor ?? scheme.primary,
                                width: 72,
                                height: 32,
                              ),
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
                    ),
                  );
                  }).toList(),
                );
              },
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
                    onSelected: (_) {
                      AppHaptics.selection();
                      setState(() {
                        _iconCompanion = comp;
                        _userManuallyPickedIcon = true;
                      });
                    },
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),

            // Per-Bike Custom Accent Color Picker
            Text(
              'Bike Accent Color',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            AccentColorPickerRow(
              selectedColor: _accentColor,
              defaultColor: AppleColors.of(context).accent,
              defaultLabel: 'App Accent',
              onChanged: (color) {
                AppHaptics.selection();
                setState(() => _accentColor = color);
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _nameController,
              autofocus: !isEdit && !compact,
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

            // Year / Type / Brand / Model — stacks cleanly on compact iPhone!
            if (compact) ...[
              Row(
                children: [
                  SizedBox(
                    width: 112,
                    child: _buildYearField(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _buildTypeField()),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildBrandField()),
                  const SizedBox(width: 10),
                  Expanded(child: _buildModelField()),
                ],
              ),
              const SizedBox(height: 12),
              _buildSerialField(),
              const SizedBox(height: 12),
              _buildInitialDistanceField(unit),
              const SizedBox(height: 12),
              _buildStravaGearField(),
            ] else ...[
              Row(
                children: [
                  SizedBox(width: 116, child: _buildYearField()),
                  const SizedBox(width: 10),
                  Expanded(child: _buildBrandField()),
                  const SizedBox(width: 10),
                  Expanded(child: _buildModelField()),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _buildTypeField()),
                  const SizedBox(width: 12),
                  Expanded(child: _buildSerialField()),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _buildInitialDistanceField(unit)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildStravaGearField()),
                ],
              ),
            ],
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
    );
  }

  Widget _buildYearField() => LiquidGlassDropdown<int?>(
        label: 'Year',
        value: _modelYear,
        maxMenuHeight: 320,
        items: [
          const LiquidGlassMenuItem<int?>(value: null, label: '—'),
          ..._availableYears.map(
            (y) => LiquidGlassMenuItem<int?>(value: y, label: '$y'),
          ),
        ],
        onChanged: (v) => setState(() => _modelYear = v),
      );

  Widget _buildBrandField() => TextFormField(
        controller: _brandController,
        onChanged: (_) => _maybeAutoUpdateIconStyle(),
        decoration: const InputDecoration(
          labelText: 'Brand',
          hintText: 'e.g. Univega, Tarran',
        ),
      );

  Widget _buildModelField() => TextFormField(
        controller: _modelController,
        onChanged: (_) => _maybeAutoUpdateIconStyle(),
        decoration: const InputDecoration(
          labelText: 'Model',
          hintText: 'e.g. Gran Turismo, T1 Pro',
        ),
      );

  Widget _buildTypeField() => LiquidGlassDropdown<String>(
        label: 'Type',
        value: _bikeType,
        items: kBikeTypes
            .map((t) => LiquidGlassMenuItem(value: t, label: t))
            .toList(),
        onChanged: (v) {
          setState(() => _bikeType = v);
          _maybeAutoUpdateIconStyle();
        },
      );

  Widget _buildSerialField() => TextFormField(
        controller: _serialNumberController,
        decoration: const InputDecoration(
          labelText: 'Serial Number (S/N)',
          hintText: 'Frame / bottom bracket S/N',
        ),
      );

  Widget _buildInitialDistanceField(dynamic unit) => TextFormField(
        controller: _initialDistanceController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
      );

  Widget _buildStravaGearField() => TextFormField(
        controller: _stravaGearController,
        decoration: const InputDecoration(
          labelText: 'Strava Gear Name',
          hintText: 'Exact Activity Gear name',
          helperText: 'Auto-matches CSV imports',
        ),
      );
}
