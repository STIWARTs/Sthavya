import 'dart:async';

import 'package:material_ui/material_ui.dart';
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
  static const _weekdayNames = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };
  static final _vehicleOptions = {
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
            : _buildForm(context),
      ),
    );
  }

  Widget _loadError(BuildContext context) {
    final id = widget.listingId;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _viewModel.errorMessage ??
                  'The listing draft could not be loaded.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: id == null ? null : () => _viewModel.load(id),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) => Form(
    key: _formKey,
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Chip(
            avatar: Icon(Icons.local_parking_outlined),
            label: Text('DEMO — draft only'),
          ),
          const Text(
            'Save incomplete details and continue editing later. Photos and submission are added in a later milestone.',
          ),
          if (_viewModel.errorMessage case final message?) ...[
            const SizedBox(height: 12),
            _errorPanel(message),
          ],
          const SizedBox(height: 20),
          Text('Location', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _textField(
            controller: _localityController,
            key: const Key('listing-locality'),
            label: 'Locality',
          ),
          const SizedBox(height: 12),
          _textField(
            controller: _addressController,
            key: const Key('listing-address'),
            label: 'Private address',
          ),
          const SizedBox(height: 12),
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
              const SizedBox(width: 12),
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
          const SizedBox(height: 20),
          Text('Bay details', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _textField(
            controller: _titleController,
            key: const Key('listing-title'),
            label: 'Listing title',
          ),
          const SizedBox(height: 12),
          _textField(
            controller: _descriptionController,
            key: const Key('listing-description'),
            label: 'Description',
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('listing-parking-type'),
            initialValue: _parkingType,
            decoration: const InputDecoration(
              labelText: 'Parking type',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'OPEN', child: Text('Open')),
              DropdownMenuItem(value: 'COVERED', child: Text('Covered')),
            ],
            onChanged: (value) => setState(() => _parkingType = value),
          ),
          const SizedBox(height: 12),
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
              const SizedBox(width: 12),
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
          const SizedBox(height: 12),
          _textField(
            controller: _accessInstructionsController,
            key: const Key('listing-access-instructions'),
            label: 'Private access instructions',
            maxLines: 2,
          ),
          const SizedBox(height: 20),
          Text('Price', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _textField(
            controller: _rateController,
            key: const Key('listing-rate'),
            label: 'Hourly rate (₹)',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: _validateRate,
          ),
          const SizedBox(height: 12),
          _textField(
            controller: _minimumMinutesController,
            key: const Key('listing-minimum-minutes'),
            label: 'Minimum duration (minutes)',
            keyboardType: TextInputType.number,
            validator: _validateMinimumMinutes,
          ),
          const SizedBox(height: 20),
          Text(
            'Compatible vehicles',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Wrap(
            spacing: 8,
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
          const SizedBox(height: 20),
          Text(
            'Weekly hours (Asia/Kolkata)',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          for (final entry in _weekdayNames.entries)
            _weekdayRow(entry.key, entry.value),
          if (_hoursError case final error?) _fieldError(error),
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('save-listing-draft'),
            onPressed: _viewModel.isSaving ? null : _saveDraft,
            child: _viewModel.isSaving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save draft'),
          ),
        ],
      ),
    ),
  );

  Widget _textField({
    required TextEditingController controller,
    required Key key,
    required String label,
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
      border: const OutlineInputBorder(),
    ),
    validator: validator,
  );

  Widget _weekdayRow(int weekday, String label) {
    final hours = _hours[weekday];
    return Column(
      children: [
        CheckboxListTile(
          key: Key('listing-day-$weekday'),
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          subtitle: hours == null
              ? const Text('Closed')
              : Text('${hours.opensAt} – ${hours.closesAt}'),
          value: hours != null,
          onChanged: (enabled) => setState(() {
            _hoursError = null;
            if (enabled == true) {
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
            padding: const EdgeInsets.only(left: 48, bottom: 8),
            child: Row(
              children: [
                TextButton(
                  key: Key('listing-open-$weekday'),
                  onPressed: () => _selectTime(weekday, opening: true),
                  child: Text('Opens ${hours.opensAt}'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  key: Key('listing-close-$weekday'),
                  onPressed: () => _selectTime(weekday, opening: false),
                  child: Text('Closes ${hours.closesAt}'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _errorPanel(String message) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).colorScheme.error),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  Widget _fieldError(String message) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  String? _validateDimension(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return 'Enter a valid measurement';
    }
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
    if (trimmed.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite) {
      return 'Enter a valid coordinate';
    }
    if (parsed < minimum || parsed > maximum) {
      return '$label must be from $minimum to $maximum';
    }
    return null;
  }

  String? _validateRate(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final paise = _rateToPaise(trimmed);
    if (paise == null || paise <= 0) {
      return 'Enter a positive rate with up to 2 decimal places';
    }
    return null;
  }

  String? _validateMinimumMinutes(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Enter a minimum duration';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 60) {
      return 'Minimum duration is 60 minutes';
    }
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
    if (selected == null || !mounted) {
      return;
    }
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
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final latitudeText = _latitudeController.text.trim();
    final longitudeText = _longitudeController.text.trim();
    if (latitudeText.isEmpty != longitudeText.isEmpty) {
      setState(
        () => _locationError = 'Enter both coordinates or leave both blank',
      );
      return;
    }

    final invalidHours = _hours.values.any(
      (entry) => entry.closesAt.compareTo(entry.opensAt) <= 0,
    );
    if (invalidHours) {
      setState(() => _hoursError = 'Closing time must follow opening time');
      return;
    }
    setState(() {
      _locationError = null;
      _hoursError = null;
    });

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
    if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(value)) {
      return null;
    }
    final parts = value.split('.');
    final rupees = int.tryParse(parts[0]);
    final fractionalPaise = parts.length == 1
        ? 0
        : int.parse(parts[1].padRight(2, '0'));
    if (rupees == null) {
      return null;
    }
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
