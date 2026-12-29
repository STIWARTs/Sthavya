import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sthavya_mobile/app/sthavya_app.dart';
import 'package:sthavya_mobile/app/supabase_configuration_screen.dart';
import 'package:sthavya_mobile/features/auth/data/secure_auth_storage.dart';
import 'package:sthavya_mobile/features/auth/data/supabase_auth_repository.dart';
import 'package:sthavya_mobile/features/bookings/data/supabase_booking_repository.dart';
import 'package:sthavya_mobile/features/discovery/data/supabase_discovery_repository.dart';
import 'package:sthavya_mobile/features/listings/data/supabase_listing_draft_repository.dart';
import 'package:sthavya_mobile/features/owner/data/supabase_owner_operations_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    runApp(const SupabaseConfigurationScreen());
    return;
  }

  final authStorage = SecureAuthStorage(
    const FlutterSecureStorage(),
    'sthavya.auth.session',
  );
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseAnonKey,
    authOptions: FlutterAuthClientOptions(
      localStorage: authStorage,
      pkceAsyncStorage: authStorage,
    ),
  );

  runApp(
    SthavyaApp(
      authRepository: SupabaseAuthRepository(Supabase.instance.client),
      listingDraftRepository: SupabaseListingDraftRepository(
        Supabase.instance.client,
      ),
      discoveryRepository: SupabaseDiscoveryRepository(
        Supabase.instance.client,
      ),
      bookingRepository: SupabaseBookingRepository(Supabase.instance.client),
      ownerOperationsRepository: SupabaseOwnerOperationsRepository(
        Supabase.instance.client,
      ),
    ),
  );
}
