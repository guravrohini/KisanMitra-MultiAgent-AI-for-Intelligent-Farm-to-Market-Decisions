KisanMitra AI Flutter patch

Copy the contents of this ZIP into:
frontend/kisanmitra_mobile/

Allow Windows to replace the existing files when prompted.

This patch adds the five missing common screens:
- lib/screens/common/recommendation_screen.dart
- lib/screens/common/ai_assistant_screen.dart
- lib/screens/common/markets_screen.dart
- lib/screens/common/alerts_screen.dart
- lib/screens/common/profile_screen.dart

It also updates farmer_dashboard_screen.dart to read the signed-in profile from LocalStorage and opens Alerts from the View All action.

Import paths in the existing providers and common_widgets.dart are corrected to point to the actual lib/core and lib/models folders.

After copying, run these commands in Antigravity's terminal from frontend/kisanmitra_mobile:
flutter pub get
flutter analyze

Important archive finding:
The uploaded archive does not contain lib/main.dart. Flutter normally needs this entry point to launch the app. This patch does not invent the missing app bootstrap or the buyer dashboard / forgot-password screens; those need to be added after confirming your intended navigation setup.
