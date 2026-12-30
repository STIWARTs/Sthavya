import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/app/theme/sthavya_theme.dart';
import 'package:sthavya_mobile/app/widgets/sthavya_widgets.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';
import 'package:sthavya_mobile/features/listings/presentation/listing_draft_view_models.dart';
import 'package:sthavya_mobile/features/listings/presentation/location_picker_sheet.dart';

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
  static const _totalSteps = 5;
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
  static const _amenityOptions = [
    'CCTV',
    'Security guard',
    'Gated entry',
    'Well lit',
    'EV charging',
    '24×7 access',
  ];
  static const _fourWheelerTypes = {'HATCHBACK', 'SEDAN', 'SUV'};
  static const _maxUploadBytes = 5 * 1024 * 1024; // 5 MB limit matching storage bucket

  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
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
  final Set<String> _selectedAmenities = {};
  final Map<String, List<int>> _localPhotoThumbs = {};
  final Map<int, ListingOperatingHours> _hours = {};
  int _currentStep = 0;
  String? _parkingType;
  String? _locationError;
  String? _hoursError;
  bool _authorityDeclared = false;
  bool _draftLoaded = false;

  String? get _activeListingId => _viewModel.draft?.id ?? widget.listingId;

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
      2 => ('Price & hours', 'Hourly rate and weekly operating schedule.'),
      3 => (
        'Photos & attachment',
        'Add 1 to 5 bay photos and an optional synthetic document.',
      ),
      _ => (
        'Review & submit',
        'Confirm details and authority declaration before review.',
      ),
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
                2 => _buildPriceAndHoursStep(context),
                3 => _buildMediaStep(context),
                _ => _buildReviewStep(context),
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
              _buildMapPinSelector(context),
              if (_locationError case final error?) _fieldError(error),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMapPinSelector(BuildContext context) {
    final t = SthavyaTokens.of(context);
    final hasCoords =
        _latitudeController.text.trim().isNotEmpty &&
        _longitudeController.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(SthavyaSpacing.md),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(SthavyaRadius.card),
        border: Border.all(
          color: hasCoords ? SthavyaColors.primary : t.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: SthavyaColors.primarySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.mapPin,
                  size: 18,
                  color: SthavyaColors.primary,
                ),
              ),
              const SizedBox(width: SthavyaSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasCoords ? 'Pin selected on map' : 'Bay map location',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasCoords
                          ? '${_latitudeController.text}, ${_longitudeController.text}'
                          : 'Tap below to drop a pin at your parking spot',
                      style: SthavyaTheme.tabular(
                        Theme.of(context).textTheme.bodySmall ??
                            const TextStyle(),
                      ).copyWith(color: t.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SthavyaSpacing.md),
          FilledButton.icon(
            key: const Key('open-location-picker'),
            onPressed: _openLocationPicker,
            icon: const Icon(LucideIcons.map, size: 18),
            label: Text(hasCoords ? 'Change pin on map' : 'Select on map'),
          ),
        ],
      ),
    );
  }

  Future<void> _openLocationPicker() async {
    final initialLat = double.tryParse(_latitudeController.text.trim());
    final initialLng = double.tryParse(_longitudeController.text.trim());
    final picked = await Navigator.of(context).push<PickedLocationResult>(
      MaterialPageRoute<PickedLocationResult>(
        builder: (_) => LocationPickerScreen(
          initialLatitude: initialLat,
          initialLongitude: initialLng,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _latitudeController.text = picked.latitude.toStringAsFixed(6);
      _longitudeController.text = picked.longitude.toStringAsFixed(6);
      if (_localityController.text.trim().isEmpty &&
          picked.locality != null &&
          picked.locality!.isNotEmpty) {
        _localityController.text = picked.locality!;
      }
      if (_addressController.text.trim().isEmpty &&
          picked.address != null &&
          picked.address!.isNotEmpty) {
        _addressController.text = picked.address!;
      }
      _locationError = null;
    });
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
              Text(
                'Compatible vehicles',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: SthavyaSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _ParkingTypeCard(
                      label: 'Two-wheeler',
                      icon: LucideIcons.bike,
                      selected: _vehicleTypes.contains('TWO_WHEELER'),
                      onTap: () => setState(() {
                        if (_vehicleTypes.contains('TWO_WHEELER')) {
                          _vehicleTypes.remove('TWO_WHEELER');
                        } else {
                          _vehicleTypes.add('TWO_WHEELER');
                        }
                      }),
                    ),
                  ),
                  const SizedBox(width: SthavyaSpacing.md),
                  Expanded(
                    child: _ParkingTypeCard(
                      label: 'Four-wheeler',
                      icon: LucideIcons.car,
                      selected: _vehicleTypes.any(_fourWheelerTypes.contains),
                      onTap: () => setState(() {
                        if (_vehicleTypes.any(_fourWheelerTypes.contains)) {
                          _vehicleTypes.removeAll(_fourWheelerTypes);
                        } else {
                          _vehicleTypes.addAll(_fourWheelerTypes);
                        }
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.lg),
              Text(
                'Bay dimensions',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                _vehicleTypes.any(_fourWheelerTypes.contains)
                    ? 'Typical car bay: 4.8–5.5 m long × 2.4–2.8 m wide'
                    : _vehicleTypes.contains('TWO_WHEELER')
                    ? 'Typical two-wheeler bay: 2.0–2.4 m long × 0.9–1.2 m wide'
                    : 'Enter usable length and width in metres',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: SthavyaSpacing.sm),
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
                'Safety & amenities',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: SthavyaSpacing.sm),
              Wrap(
                spacing: SthavyaSpacing.sm,
                runSpacing: SthavyaSpacing.sm,
                children: _amenityOptions.map((amenity) {
                  final selected = _selectedAmenities.contains(amenity);
                  return FilterChip(
                    key: Key('amenity-$amenity'),
                    label: Text(amenity),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          _selectedAmenities.add(amenity);
                        } else {
                          _selectedAmenities.remove(amenity);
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
      ],
    );
  }

  Widget _buildMediaStep(BuildContext context) {
    final photos = _viewModel.draft?.photos ?? const [];
    final documents = _viewModel.draft?.documents ?? const [];
    final canAddMore = photos.length < 5 && !_viewModel.isMutatingMedia;

    return Column(
      key: const ValueKey('step-media'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SthavyaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'Bay photos',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  Text(
                    '${photos.length} / 5',
                    style: SthavyaTheme.tabular(
                      Theme.of(context).textTheme.labelMedium ??
                          const TextStyle(),
                    ).copyWith(color: SthavyaColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'At least 1 photo is required before submitting for review.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: SthavyaSpacing.md),
              if (photos.isEmpty)
                Container(
                  padding: const EdgeInsets.all(SthavyaSpacing.lg),
                  decoration: BoxDecoration(
                    color: SthavyaColors.background,
                    borderRadius: BorderRadius.circular(SthavyaRadius.input),
                    border: Border.all(color: SthavyaColors.border),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        LucideIcons.imagePlus,
                        size: 28,
                        color: SthavyaColors.textMuted,
                      ),
                      const SizedBox(height: SthavyaSpacing.sm),
                      Text(
                        'No photos uploaded yet',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                )
              else
                for (final photo in photos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: SthavyaSpacing.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SthavyaSpacing.md,
                        vertical: SthavyaSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: SthavyaColors.background,
                        borderRadius: BorderRadius.circular(
                          SthavyaRadius.button,
                        ),
                        border: Border.all(color: SthavyaColors.border),
                      ),
                      child: Row(
                        children: [
                          if (_localPhotoThumbs[_cleanFileName(photo.storagePath)]
                              case final rawBytes?)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                Uint8List.fromList(rawBytes),
                                width: 40,
                                height: 40,
                                fit: BoxFit.cover,
                              ),
                            )
                          else
                            Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: SthavyaColors.primarySoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '#${photo.displayOrder}',
                                style: SthavyaTheme.tabular(
                                  Theme.of(context).textTheme.labelSmall ??
                                      const TextStyle(),
                                ).copyWith(color: SthavyaColors.primary),
                              ),
                            ),
                          const SizedBox(width: SthavyaSpacing.md),
                          Expanded(
                            child: Text(
                              _cleanFileName(photo.storagePath),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove photo',
                            onPressed: _viewModel.isMutatingMedia
                                ? null
                                : () => _removePhoto(photo),
                            icon: const Icon(
                              LucideIcons.trash2,
                              size: 18,
                              color: SthavyaColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: SthavyaSpacing.md),
              Wrap(
                spacing: SthavyaSpacing.sm,
                runSpacing: SthavyaSpacing.sm,
                children: [
                  FilledButton.icon(
                    key: const Key('pick-listing-photo'),
                    onPressed: canAddMore ? _pickAndUploadPhoto : null,
                    icon: _viewModel.isMutatingMedia
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(LucideIcons.imagePlus, size: 18),
                    label: const Text('Gallery'),
                  ),
                  OutlinedButton.icon(
                    key: const Key('capture-listing-photo'),
                    onPressed: canAddMore
                        ? () => _pickAndUploadPhoto(source: ImageSource.camera)
                        : null,
                    icon: const Icon(LucideIcons.camera, size: 18),
                    label: const Text('Camera'),
                  ),
                ],
              ),
              const SizedBox(height: SthavyaSpacing.xs),
              Text(
                'Photos are automatically compressed (max 5 MB each, up to 5 photos).',
                style: Theme.of(context).textTheme.bodySmall,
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
                'Supporting document (PDF or image)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Upload proof of parking permission (electricity bill, society NOC, or rent agreement). Max 5 MB.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: SthavyaSpacing.md),
              for (final document in documents)
                Padding(
                  padding: const EdgeInsets.only(bottom: SthavyaSpacing.sm),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SthavyaSpacing.md,
                      vertical: SthavyaSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: SthavyaColors.background,
                      borderRadius: BorderRadius.circular(SthavyaRadius.button),
                      border: Border.all(color: SthavyaColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          LucideIcons.fileText,
                          size: 18,
                          color: SthavyaColors.primary,
                        ),
                        const SizedBox(width: SthavyaSpacing.sm),
                        Expanded(
                          child: Text(
                            _cleanFileName(document.storagePath),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove attachment',
                          onPressed: _viewModel.isMutatingMedia
                              ? null
                              : () => _removeDocument(document),
                          icon: const Icon(
                            LucideIcons.trash2,
                            size: 18,
                            color: SthavyaColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('upload-document'),
                  onPressed: _viewModel.isMutatingMedia
                      ? null
                      : _pickAndUploadDocument,
                  icon: const Icon(LucideIcons.fileUp, size: 16),
                  label: const Text('Upload PDF / document'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewStep(BuildContext context) {
    final photos = _viewModel.draft?.photos ?? const [];
    final documents = _viewModel.draft?.documents ?? const [];
    final missingItems = _missingSubmissionRequirements(photos.length);

    return Column(
      key: const ValueKey('step-review'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (missingItems.isNotEmpty) ...[
          SthavyaNoticeBanner(
            isError: true,
            message: 'Missing before submit: ${missingItems.join(', ')}.',
          ),
          const SizedBox(height: SthavyaSpacing.md),
        ],
        SthavyaCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SummaryRow(
                label: 'Listing title',
                value: _titleController.text.trim().isEmpty
                    ? 'Missing'
                    : _titleController.text.trim(),
              ),
              const Divider(height: SthavyaSpacing.lg),
              _SummaryRow(
                label: 'Locality',
                value: _localityController.text.trim().isEmpty
                    ? 'Missing'
                    : _localityController.text.trim(),
              ),
              const Divider(height: SthavyaSpacing.lg),
              _SummaryRow(
                label: 'Type & size',
                value: [
                  _parkingType ?? 'Type missing',
                  if (_lengthController.text.trim().isNotEmpty &&
                      _widthController.text.trim().isNotEmpty)
                    '${_lengthController.text.trim()}m × ${_widthController.text.trim()}m',
                ].join(' · '),
              ),
              const Divider(height: SthavyaSpacing.lg),
              _SummaryRow(
                label: 'Rate & hours',
                value:
                    '${_rateController.text.trim().isEmpty ? 'Rate missing' : '₹${_rateController.text.trim()}/hr'} · ${_hours.length} open days',
              ),
              const Divider(height: SthavyaSpacing.lg),
              _SummaryRow(
                label: 'Media',
                value:
                    '${photos.length} / 5 photos · ${documents.length} attachment(s)',
              ),
            ],
          ),
        ),
        const SizedBox(height: SthavyaSpacing.md),
        SthavyaCard(
          borderColor: _authorityDeclared
              ? SthavyaColors.primary
              : SthavyaColors.border,
          child: CheckboxListTile(
            key: const Key('authority-declaration'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _authorityDeclared,
            onChanged: (value) =>
                setState(() => _authorityDeclared = value ?? false),
            title: Text(
              'Authority declaration',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            subtitle: Text(
              'I confirm I have permission to list this parking space. Admin verification checks listing completeness and documents before going live.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final isLastStep = _currentStep == _totalSteps - 1;
    final canSubmit =
        !_viewModel.isSaving &&
        !_viewModel.isMutatingMedia &&
        _authorityDeclared &&
        _missingSubmissionRequirements(_viewModel.draft?.photos.length ?? 0)
            .isEmpty;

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
              ],
              if (!isLastStep) ...[
                TextButton(
                  key: const Key('save-listing-draft-quick'),
                  onPressed: _viewModel.isSaving ? null : _saveDraft,
                  child: const Text('Save draft'),
                ),
                const SizedBox(width: SthavyaSpacing.sm),
              ] else ...[
                TextButton(
                  key: const Key('save-listing-draft'),
                  onPressed: _viewModel.isSaving ? null : _saveDraft,
                  child: const Text('Save draft'),
                ),
                const SizedBox(width: SthavyaSpacing.sm),
              ],
              Expanded(
                child: isLastStep
                    ? FilledButton.icon(
                        key: const Key('submit-listing'),
                        onPressed: canSubmit ? _submitForReview : null,
                        icon: _viewModel.isSaving
                            ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(LucideIcons.send, size: 16),
                        label: const Text('Submit for review'),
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

  List<String> _missingSubmissionRequirements(int photoCount) {
    final missing = <String>[];
    if (_localityController.text.trim().isEmpty) missing.add('locality');
    if (_addressController.text.trim().isEmpty) missing.add('private address');
    if (_latitudeController.text.trim().isEmpty ||
        _longitudeController.text.trim().isEmpty) {
      missing.add('coordinates');
    }
    if (_titleController.text.trim().isEmpty) missing.add('title');
    if (_descriptionController.text.trim().isEmpty) missing.add('description');
    if (_parkingType == null) missing.add('parking type');
    if (_lengthController.text.trim().isEmpty ||
        _widthController.text.trim().isEmpty) {
      missing.add('dimensions');
    }
    if (_accessInstructionsController.text.trim().isEmpty) {
      missing.add('access instructions');
    }
    if (_rateController.text.trim().isEmpty) missing.add('hourly rate');
    if (_vehicleTypes.isEmpty) missing.add('vehicle type');
    if (_hours.isEmpty) missing.add('operating hours');
    if (photoCount < 1) missing.add('at least 1 photo');
    return missing;
  }

  Future<String?> _ensureSavedDraft() async {
    final existing = _activeListingId;
    if (existing != null && _viewModel.draft != null) return existing;
    if (!_validateCoordinatePair()) {
      setState(() => _currentStep = 0);
      return null;
    }
    final saved = await _viewModel.save(id: existing, input: _buildInput());
    return saved ? _viewModel.draft?.id : null;
  }

  Future<void> _pickAndUploadPhoto({
    ImageSource source = ImageSource.gallery,
  }) async {
    final picked = await _imagePicker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 78,
    );
    if (picked == null || !mounted) return;
    final bytes = await picked.readAsBytes();
    if (bytes.length > _maxUploadBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo must be 5 MB or smaller after compression.'),
          ),
        );
      }
      return;
    }
    final listingId = await _ensureSavedDraft();
    if (listingId == null || !mounted) return;
    final lower = picked.name.toLowerCase();
    final contentType = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
        ? 'image/webp'
        : 'image/jpeg';
    final ok = await _viewModel.uploadPhoto(
      listingId: listingId,
      bytes: bytes,
      fileName: picked.name,
      contentType: contentType,
    );
    if (!mounted) return;
    if (ok) {
      _localPhotoThumbs[_sanitizeThumbKey(picked.name)] = bytes;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Photo uploaded: ${picked.name} (${(bytes.length / 1024).round()} KB)',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _viewModel.errorMessage ?? 'Could not upload photo. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> _removePhoto(ListingPhoto photo) async {
    final listingId = _activeListingId;
    if (listingId == null) return;
    await _viewModel.removePhoto(listingId: listingId, photo: photo);
  }

  Future<void> _pickAndUploadDocument() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    if (files.isEmpty || !mounted) return;
    final file = files.first;
    final path = file.path;
    final bytes = path != null
        ? await File(path).readAsBytes()
        : await file.readAsBytes();
    if (bytes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not read the selected file.')),
        );
      }
      return;
    }
    if (bytes.length > _maxUploadBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Document is ${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB. Max allowed size is 5 MB.',
            ),
          ),
        );
      }
      return;
    }
    final listingId = await _ensureSavedDraft();
    if (listingId == null || !mounted) return;
    final lower = file.name.toLowerCase();
    final contentType = lower.endsWith('.pdf')
        ? 'application/pdf'
        : lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
        ? 'image/webp'
        : 'image/jpeg';
    final ok = await _viewModel.uploadDocument(
      listingId: listingId,
      bytes: bytes,
      fileName: file.name,
      contentType: contentType,
      documentType: 'AUTHORITY',
    );
    if (!mounted) return;
    if (ok) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Document attached: ${file.name} (${(bytes.length / 1024).round()} KB)',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _viewModel.errorMessage ??
                'Could not upload document. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> _removeDocument(ListingDocument document) async {
    final listingId = _activeListingId;
    if (listingId == null) return;
    await _viewModel.removeDocument(listingId: listingId, document: document);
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

  String _sanitizeThumbKey(String raw) =>
      raw.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

  String _cleanFileName(String storagePath) {
    final base = storagePath.split('/').last;
    final stripped = base.replaceFirst(RegExp(r'^\d{10,}-'), '');
    return stripped.isEmpty ? base : stripped;
  }

  String? _composeDescription() {
    final base = _descriptionController.text.trim();
    if (_selectedAmenities.isEmpty) {
      return base.isEmpty ? null : base;
    }
    final amenitiesLine = 'Features: ${_selectedAmenities.join(', ')}';
    if (base.isEmpty) return amenitiesLine;
    return '$base\n\n$amenitiesLine';
  }

  ListingDraftInput _buildInput() {
    final latitudeText = _latitudeController.text.trim();
    final longitudeText = _longitudeController.text.trim();
    return ListingDraftInput(
      title: _optionalText(_titleController),
      description: _composeDescription(),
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

    final saved = await _viewModel.save(
      id: _activeListingId,
      input: _buildInput(),
    );
    if (saved && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _submitForReview() async {
    final submitted = await _viewModel.submit(
      input: _buildInput(),
      authorityDeclared: _authorityDeclared,
    );
    if (submitted && mounted) {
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
    if (draft != null && !_draftLoaded && widget.listingId != null) {
      _populate(draft);
    }
  }

  void _populate(ListingDraft draft) {
    _draftLoaded = true;
    _titleController.text = draft.title ?? '';
    final rawDesc = draft.description ?? '';
    _selectedAmenities.clear();
    final featMatch = RegExp(r'(?:^|\n\n)Features:\s*(.+)$').firstMatch(rawDesc);
    if (featMatch != null) {
      final parsed = featMatch
          .group(1)!
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty);
      _selectedAmenities.addAll(parsed);
      _descriptionController.text = rawDesc.substring(0, featMatch.start).trim();
    } else {
      _descriptionController.text = rawDesc;
    }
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
    _authorityDeclared = draft.authorityDeclaredAt != null;
  }

  String _formatPaiseAsRupees(int paise) {
    final rupees = paise ~/ 100;
    final fraction = (paise % 100).toString().padLeft(2, '0');
    return '$rupees.$fraction';
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: SthavyaColors.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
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
