import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';
import 'package:sthavya_mobile/features/listings/presentation/listing_draft_view_models.dart';

class ListingDraftFormScreen extends StatefulWidget {
  const ListingDraftFormScreen({
    required this.repository,
    this.listingId,
    super.key,
  });

  final ListingDraftRepository repository;
  final String? listingId;

  @override
  State<ListingDraftFormScreen> createState() => _ListingDraftFormScreenState();
}

class _ListingDraftFormScreenState extends State<ListingDraftFormScreen> {
  static const _totalSteps = 3;
  static const _weekdayNames = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };
  static const _vehicleOptions = {
    'TWO_WHEELER': 'Two-wheeler',
    'HATCHBACK': 'Hatchback',
    'SEDAN': 'Sedan',
    'SUV': 'SUV',
  };

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _localityController = TextEditingController();
  final _latitudeController = TextEditingController();
  final _longitudeController = TextEditingController();
  final _accessInstructionsController = TextEditingController();
  final _lengthController = TextEditingController();
  final _widthController = TextEditingController();
  final _rateController = TextEditingController();
  final _minimumMinutesController = TextEditingController(text: '60');
  late final ListingDraftFormViewModel _viewModel;
  final Set<String> _vehicleTypes = {};
  final Map<int, ListingOperatingHours> _hours = {};
  int _currentStep = 0;
  String? _parkingType;
  String? _locationError;
  String? _hoursError;
  bool _draftLoaded = false;

  @override
  void initState() {
    super.initState();
    _viewModel = ListingDraftFormViewModel(widget.repository)
      ..addListener(_handleViewModelChanged);
    final id = widget.listingId;
    if (id != null) {
      unawaited(_viewModel.load(id));
    }
  }

  @override
  void dispose() {
    _viewModel
      ..removeListener(_handleViewModelChanged)
      ..dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _localityController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _accessInstructionsController.dispose();
    _lengthController.dispose();
    _widthController.dispose();
    _rateController.dispose();
    _minimumMinutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(
            widget.listingId == null ? 'Add listing' : 'Edit listing draft',
          ),
        ),
        body: _viewModel.isLoading
            ? const Center(child: CircularProgressIndicator())
            : widget.listingId != null && _viewModel.draft == null
            ? _loadError(context)
            : Column(
                children: [
                  Expanded(child: _buildForm(context)),
                  _buildBottomBar(context),
                ],
              ),
      ),
    );
  }

  Widget _loadError(BuildContext context) {
    final id = widget.listingId;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SthavyaSpacing.xxl),
        child: SthavyaNoticeBanner(
          message:
              _viewModel.errorMessage ??
              'The listing draft could not be loaded.',
          isError: true,
          action: TextButton(
            onPressed: id == null ? null : () => _viewModel.load(id),
            child: const Text('Retry'),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final (stepTitle, stepSubtitle) = switch (_currentStep) {
      0 => ('Location', 'Where drivers will find your bay in Raipur.'),
      1 => ('Bay details', 'Dimensions, parking type and vehicle fit.'),
      _ => ('Price & hours', 'Hourly rate and weekly operating schedule.'),
    };

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SthavyaSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SthavyaStepHeader(
              currentStep: _currentStep + 1,
              totalSteps: _totalSteps,
              title: stepTitle,
              subtitle: stepSubtitle,
            ),
            if (_viewModel.errorMessage case final message?) ...[
              const SizedBox(height: SthavyaSpacing.md),
              SthavyaNoticeBanner(message: message, isError: true),
            ],
            const SizedBox(height: SthavyaSpacing.lg),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: switch (_currentStep) {
                0 => _buildLocationStep(context),
                1 => _buildDetailsStep(context),
                _ => _buildPriceAndHoursStep(context),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationStep(BuildContext context) {
    return Column(
      key: const ValueKey('step-location'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SthavyaNoticeBanner(
          message: 'Save incomplete details anytime. Exact address is hidden during discovery and only shown inside an active booking.',
        ),
        const SizedBox(height: SthavyaSpacing.md),
        SthavyaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _textField(
                controller: _localityController,
                key: const Key('listing-locality'),
                label: 'Locality',
                prefixIcon: LucideIcons.mapPin,
              ),
              const SizedBox(height: SthavyaSpacing.md),
              _textField(
                controller: _addressController,
                key: const Key('listing-address'),
                label: 'Private address',
                prefixIcon: LucideIcons.house,
              ),
              const SizedBox(height: SthavyaSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _textField(
                      controller: _latitudeController,
                      key: const Key('listing-latitude'),
                      label: 'Latitude',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      validator: (value) =>
                          _validateCoordinate(value, -90, 90, 'Latitude'),
                    ),
                  ),
                  const SizedBox(width: SthavyaSpacing.md),
                  Expanded(
                    child: _textField(
                      controller: _longitudeController,
                      key: const Key('listing-longitude'),
                      label: 'Longitude',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      validator: (value) =>
                          _validateCoordinate(value, -180, 180, 'Longitude'),
                    ),
                  ),
                ],
              ),
              if (_locationError case final error?) _fieldError(error),
              const SizedBox(height: SthavyaSpacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: ActionChip(
                  avatar: const Icon(
                    LucideIcons.navigation,
                    size: 14,
                    color: SthavyaColors.primary,
                  ),
                  label: const Text('Use sample Raipur coords'),
                  onPressed: () {
                    setState(() {
                      if (_localityController.text.trim().isEmpty) {
                        _localityController.text = 'Civil Lines, Raipur';
                      }
                      _latitudeController.text = '21.2414';
                      _longitudeController.text = '81.6487';
                      _locationError = null;
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsStep(BuildContext context) {
    return Column(
      key: const ValueKey('step-details'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SthavyaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _textField(
                controller: _titleController,
                key: const Key('listing-title'),
                label: 'Listing title',
                prefixIcon: LucideIcons.parkingSquare,
              ),
              const SizedBox(height: SthavyaSpacing.md),
              _textField(
                controller: _descriptionController,
                key: const Key('listing-description'),
                label: 'Description',
                maxLines: 3,
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              Text(
                'Parking type',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: SthavyaSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _ParkingTypeCard(
                      label: 'Open',
                      icon: LucideIcons.sun,
                      selected: _parkingType == 'OPEN',
                      onTap: () => setState(() => _parkingType = 'OPEN'),
                    ),
                  ),
                  const SizedBox(width: SthavyaSpacing.md),
                  Expanded(
                    child: _ParkingTypeCard(
                      label: 'Covered',
                      icon: LucideIcons.umbrella,
                      selected: _parkingType == 'COVERED',
                      onTap: () => setState(() => _parkingType = 'COVERED'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: _textField(
                      controller: _lengthController,
                      key: const Key('listing-length'),
                      label: 'Length (m)',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: _validateDimension,
                    ),
                  ),
                  const SizedBox(width: SthavyaSpacing.md),
                  Expanded(
                    child: _textField(
                      controller: _widthController,
                      key: const Key('listing-width'),
                      label: 'Width (m)',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: _validateDimension,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              Text(
                'Compatible vehicles',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: SthavyaSpacing.sm),
              Wrap(
                spacing: SthavyaSpacing.sm,
                runSpacing: SthavyaSpacing.sm,
                children: _vehicleOptions.entries.map((entry) {
                  final selected = _vehicleTypes.contains(entry.key);
                  return FilterChip(
                    key: Key('vehicle-${entry.key}'),
                    label: Text(entry.value),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _vehicleTypes.add(entry.key);
                        } else {
                          _vehicleTypes.remove(entry.key);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              _textField(
                controller: _accessInstructionsController,
                key: const Key('listing-access-instructions'),
                label: 'Private access instructions',
                maxLines: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPriceAndHoursStep(BuildContext context) {
    return Column(
      key: const ValueKey('step-price-hours'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SthavyaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _textField(
                controller: _rateController,
                key: const Key('listing-rate'),
                label: 'Hourly rate (₹)',
                prefixIcon: LucideIcons.indianRupee,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: _validateRate,
              ),
              const SizedBox(height: SthavyaSpacing.md),
              _textField(
                controller: _minimumMinutesController,
                key: const Key('listing-minimum-minutes'),
                label: 'Minimum duration (minutes)',
                prefixIcon: LucideIcons.timer,
                keyboardType: TextInputType.number,
                validator: _validateMinimumMinutes,
              ),
            ],
          ),
        ),
        const SizedBox(height: SthavyaSpacing.md),
        SthavyaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Weekly hours (Asia/Kolkata)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: SthavyaSpacing.sm),
              for (final entry in _weekdayNames.entries)
                _weekdayRow(entry.key, entry.value),
              if (_hoursError case final error?) _fieldError(error),
            ],
          ),
        ),
        const SizedBox(height: SthavyaSpacing.md),
        const SthavyaNoticeBanner(
          message: 'Photos, synthetic attachment and submission for admin review will be added as steps 4 and 5 in M06.',
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final isLastStep = _currentStep == _totalSteps - 1;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SthavyaColors.surface,
        border: Border(top: BorderSide(color: SthavyaColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SthavyaSpacing.lg,
            vertical: SthavyaSpacing.md,
          ),
          child: Row(
            children: [
              if (_currentStep > 0) ...[
                OutlinedButton(
                  key: const Key('listing-step-back'),
                  onPressed: _viewModel.isSaving
                      ? null
                      : () => setState(() => _currentStep--),
                  child: const Text('Back'),
                ),
                const SizedBox(width: SthavyaSpacing.sm),
              ] else ...[
                TextButton(
                  key: const Key('save-listing-draft-quick'),
                  onPressed: _viewModel.isSaving ? null : _saveDraft,
                  child: const Text('Save draft'),
                ),
                const SizedBox(width: SthavyaSpacing.sm),
              ],
              Expanded(
                child: isLastStep
                    ? FilledButton(
                        key: const Key('save-listing-draft'),
                        onPressed: _viewModel.isSaving ? null : _saveDraft,
                        child: _viewModel.isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save draft'),
                      )
                    : FilledButton.icon(
                        key: const Key('listing-step-next'),
                        onPressed: _viewModel.isSaving
                            ? null
                            : () {
                                if (!_formKey.currentState!.validate()) {
                                  return;
                                }
                                if (_currentStep == 0 &&
                                    !_validateCoordinatePair()) {
                                  return;
                                }
                                setState(() => _currentStep++);
                              },
                        icon: const Icon(LucideIcons.arrowRight, size: 18),
                        label: const Text('Continue'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required Key key,
    required String label,
    IconData? prefixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) => TextFormField(
    key: key,
    controller: controller,
    keyboardType: keyboardType,
    maxLines: maxLines,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 18),
    ),
    validator: validator,
  );

  Widget _weekdayRow(int weekday, String label) {
    final hours = _hours[weekday];
    return Column(
      children: [
        SwitchListTile(
          key: Key('listing-day-$weekday'),
          contentPadding: EdgeInsets.zero,
          title: Text(label, style: Theme.of(context).textTheme.bodyLarge),
          subtitle: Text(
            hours == null ? 'Closed' : '${hours.opensAt} – ${hours.closesAt}',
            style: SthavyaTheme.tabular(
              Theme.of(context).textTheme.bodySmall ?? const TextStyle(),
            ),
          ),
          value: hours != null,
          onChanged: (enabled) => setState(() {
            _hoursError = null;
            if (enabled) {
              _hours[weekday] = ListingOperatingHours(
                weekday: weekday,
                opensAt: '09:00',
                closesAt: '20:00',
              );
            } else {
              _hours.remove(weekday);
            }
          }),
        ),
        if (hours != null)
          Padding(
            padding: const EdgeInsets.only(bottom: SthavyaSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: Key('listing-open-$weekday'),
                    onPressed: () => _selectTime(weekday, opening: true),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    child: Text('Opens ${hours.opensAt}'),
                  ),
                ),
                const SizedBox(width: SthavyaSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    key: Key('listing-close-$weekday'),
                    onPressed: () => _selectTime(weekday, opening: false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    child: Text('Closes ${hours.closesAt}'),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _fieldError(String message) => Padding(
    padding: const EdgeInsets.only(top: SthavyaSpacing.sm),
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: SthavyaColors.error, fontWeight: FontWeight.w500),
    ),
  );

  bool _validateCoordinatePair() {
    final latitudeText = _latitudeController.text.trim();
    final longitudeText = _longitudeController.text.trim();
    if (latitudeText.isEmpty != longitudeText.isEmpty) {
      setState(
        () => _locationError = 'Enter both coordinates or leave both blank',
      );
      return false;
    }
    setState(() => _locationError = null);
    return true;
  }

  String? _validateDimension(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) return 'Enter a valid measurement';
    if (parsed <= 0 || parsed > 999.99) {
      return 'Use a value greater than 0 and at most 999.99';
    }
    if ((parsed * 100 - (parsed * 100).round()).abs() > 1e-8) {
      return 'Use at most 2 decimal places';
    }
    return null;
  }

  String? _validateCoordinate(
    String? value,
    double minimum,
    double maximum,
    String label,
  ) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) return 'Enter a valid coordinate';
    if (parsed < minimum || parsed > maximum) {
      return '$label must be from $minimum to $maximum';
    }
    return null;
  }

  String? _validateRate(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final paise = _rateToPaise(trimmed);
    if (paise == null || paise <= 0) {
      return 'Enter a positive rate with up to 2 decimal places';
    }
    return null;
  }

  String? _validateMinimumMinutes(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Enter a minimum duration';
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 60) return 'Minimum duration is 60 minutes';
    return null;
  }

  Future<void> _selectTime(int weekday, {required bool opening}) async {
    final current = _hours[weekday]!;
    final time = opening ? current.opensAt : current.closesAt;
    final parts = time.split(':').map(int.parse).toList();
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: parts[0], minute: parts[1]),
    );
    if (selected == null || !mounted) return;
    final formatted =
        '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
    setState(() {
      _hours[weekday] = ListingOperatingHours(
        weekday: weekday,
        opensAt: opening ? formatted : current.opensAt,
        closesAt: opening ? current.closesAt : formatted,
      );
      _hoursError = null;
    });
  }

  Future<void> _saveDraft() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_validateCoordinatePair()) {
      setState(() => _currentStep = 0);
      return;
    }

    final invalidHours = _hours.values.any(
      (entry) => entry.closesAt.compareTo(entry.opensAt) <= 0,
    );
    if (invalidHours) {
      setState(() {
        _currentStep = 2;
        _hoursError = 'Closing time must follow opening time';
      });
      return;
    }
    setState(() {
      _locationError = null;
      _hoursError = null;
    });

    final latitudeText = _latitudeController.text.trim();
    final longitudeText = _longitudeController.text.trim();
    final input = ListingDraftInput(
      title: _optionalText(_titleController),
      description: _optionalText(_descriptionController),
      addressPrivate: _optionalText(_addressController),
      locality: _optionalText(_localityController),
      latitude: latitudeText.isEmpty ? null : double.parse(latitudeText),
      longitude: longitudeText.isEmpty ? null : double.parse(longitudeText),
      accessInstructions: _optionalText(_accessInstructionsController),
      parkingType: _parkingType,
      lengthM: _optionalDouble(_lengthController),
      widthM: _optionalDouble(_widthController),
      vehicleTypes: _vehicleOptions.keys
          .where(_vehicleTypes.contains)
          .toList(growable: false),
      hourlyRatePaise: _rateController.text.trim().isEmpty
          ? null
          : _rateToPaise(_rateController.text.trim()),
      minimumMinutes: int.parse(_minimumMinutesController.text.trim()),
      hours: _hours.values.toList()
        ..sort((left, right) => left.weekday.compareTo(right.weekday)),
    );
    final saved = await _viewModel.save(id: widget.listingId, input: input);
    if (saved && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  String? _optionalText(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  double? _optionalDouble(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : double.parse(value);
  }

  int? _rateToPaise(String value) {
    if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(value)) return null;
    final parts = value.split('.');
    final rupees = int.tryParse(parts[0]);
    final fractionalPaise = parts.length == 1
        ? 0
        : int.parse(parts[1].padRight(2, '0'));
    if (rupees == null) return null;
    final paise = rupees * 100 + fractionalPaise;
    return paise <= 9_007_199_254_740_991 ? paise : null;
  }

  void _handleViewModelChanged() {
    final draft = _viewModel.draft;
    if (draft != null && !_draftLoaded) {
      _populate(draft);
    }
  }

  void _populate(ListingDraft draft) {
    _draftLoaded = true;
    _titleController.text = draft.title ?? '';
    _descriptionController.text = draft.description ?? '';
    _addressController.text = draft.addressPrivate ?? '';
    _localityController.text = draft.locality ?? '';
    _latitudeController.text = draft.latitude?.toString() ?? '';
    _longitudeController.text = draft.longitude?.toString() ?? '';
    _accessInstructionsController.text = draft.accessInstructions ?? '';
    _parkingType = draft.parkingType;
    _lengthController.text = draft.lengthM?.toString() ?? '';
    _widthController.text = draft.widthM?.toString() ?? '';
    _rateController.text = draft.hourlyRatePaise == null
        ? ''
        : _formatPaiseAsRupees(draft.hourlyRatePaise!);
    _minimumMinutesController.text = draft.minimumMinutes.toString();
    _vehicleTypes
      ..clear()
      ..addAll(draft.vehicleTypes);
    _hours
      ..clear()
      ..addEntries(draft.hours.map((entry) => MapEntry(entry.weekday, entry)));
  }

  String _formatPaiseAsRupees(int paise) {
    final rupees = paise ~/ 100;
    final fraction = (paise % 100).toString().padLeft(2, '0');
    return '$rupees.$fraction';
  }
}

class _ParkingTypeCard extends StatelessWidget {
  const _ParkingTypeCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected ? SthavyaColors.primarySoft : SthavyaColors.surface,
        borderRadius: BorderRadius.circular(SthavyaRadius.input),
        border: Border.all(
          color: selected ? SthavyaColors.primary : SthavyaColors.borderStrong,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(SthavyaRadius.input),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SthavyaSpacing.md,
            vertical: SthavyaSpacing.md,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? SthavyaColors.primary
                    : SthavyaColors.textSecondary,
              ),
              const SizedBox(width: SthavyaSpacing.sm),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? SthavyaColors.primary : SthavyaColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
