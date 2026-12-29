import 'package:material_ui/material_ui.dart';
import 'package:sthavya_mobile/features/listings/data/listing_draft_repository.dart';
import 'package:sthavya_mobile/features/listings/domain/listing_draft.dart';
import 'package:sthavya_mobile/features/listings/presentation/listing_draft_form_screen.dart';
import 'package:sthavya_mobile/features/listings/presentation/listing_draft_view_models.dart';

class OwnerListingsSection extends StatefulWidget {
  const OwnerListingsSection({
    required this.fullName,
    required this.repository,
    required this.onSwitchToDriver,
    super.key,
  });

  final String fullName;
  final ListingDraftRepository repository;
  final VoidCallback onSwitchToDriver;

  @override
  State<OwnerListingsSection> createState() => _OwnerListingsSectionState();
}

class _OwnerListingsSectionState extends State<OwnerListingsSection> {
  late final OwnerListingsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = OwnerListingsViewModel(widget.repository)..load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hello, ${widget.fullName}',
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Owner dashboard',
            key: const Key('dashboard-title'),
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('Your listings'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('switch-account-mode'),
              onPressed: widget.onSwitchToDriver,
              child: const Text('Switch to driver mode'),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            key: const Key('add-listing'),
            onPressed: _openNewDraft,
            icon: const Icon(Icons.add),
            label: const Text('Add listing'),
          ),
          const SizedBox(height: 12),
          if (_viewModel.isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_viewModel.errorMessage case final message?)
            Expanded(child: Center(child: _errorPanel(message)))
          else if (_viewModel.drafts.isEmpty)
            const Expanded(
              child: Center(
                child: Text(
                  'No listings yet. Add a listing to start a DEMO draft.',
                ),
              ),
            )
          else
            Expanded(
              child: RefreshIndicator(
                onRefresh: _viewModel.load,
                child: ListView.builder(
                  key: const Key('owner-listings'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: _viewModel.drafts.length,
                  itemBuilder: (context, index) =>
                      _listingCard(_viewModel.drafts[index]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _errorPanel(String message) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
        TextButton(onPressed: _viewModel.load, child: const Text('Retry')),
      ],
    ),
  );

  Widget _listingCard(ListingDraft draft) {
    final editable = draft.status == 'DRAFT' || draft.status == 'REJECTED';
    final title = draft.title;
    final locality = draft.locality;
    final subtitle = [
      draft.status,
      if (locality != null && locality.isNotEmpty) locality,
      if (draft.isDemo) 'DEMO',
    ].join(' - ');

    return Card(
      child: ListTile(
        key: Key('listing-${draft.id}'),
        title: Text(title == null || title.isEmpty ? 'Untitled draft' : title),
        subtitle: Text(subtitle),
        trailing: editable ? const Icon(Icons.chevron_right) : null,
        onTap: editable ? () => _openDraft(draft.id) : null,
      ),
    );
  }

  Future<void> _openNewDraft() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ListingDraftFormScreen(repository: widget.repository),
      ),
    );
    if (saved == true) {
      await _viewModel.load();
    }
  }

  Future<void> _openDraft(String id) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ListingDraftFormScreen(
          repository: widget.repository,
          listingId: id,
        ),
      ),
    );
    if (saved == true) {
      await _viewModel.load();
    }
  }
}
