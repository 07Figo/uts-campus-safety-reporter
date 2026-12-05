// Default entry point used by `flutter run` and `flutter build apk`.
//
// It starts the real Student App (Supabase login, live reports, Campus Feed,
// report submission and notifications). Configuration comes from env.json:
//   flutter run --dart-define-from-file=env.json
//   flutter build apk --dart-define-from-file=env.json
//
// UI-only previews keep their own entry points (preview_*_main.dart) and the
// Web Admin uses lib/main_admin.dart.
import 'live_student_main.dart' as live;

Future<void> main() => live.main();
