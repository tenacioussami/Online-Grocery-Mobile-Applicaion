// Run once after `flutter create .` :   dart run tool/setup_android.dart
// - sets minSdk 24 (needed by Firebase + ML Kit scanner)
// - adds Internet, Camera and Location permissions
// - names the app "Bazar-Sodai"
import 'dart:io';

void main() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  final gradle = kts.existsSync() ? kts : groovy;
  if (!gradle.existsSync()) {
    stderr.writeln('android/app/build.gradle(.kts) not found. Run "flutter create . --platforms=android" first.');
    exit(1);
  }
  var g = gradle.readAsStringSync();
  final before = g;
  g = g.replaceAll(RegExp(r'minSdk\s*=\s*flutter\.minSdkVersion'), 'minSdk = 24');
  g = g.replaceAll(RegExp(r'minSdkVersion\s+flutter\.minSdkVersion'), 'minSdkVersion 24');
  g = g.replaceAllMapped(RegExp(r'minSdk\s*=\s*(\d+)'), (m) => int.parse(m[1]!) < 24 ? 'minSdk = 24' : m[0]!);
  g = g.replaceAllMapped(RegExp(r'minSdkVersion\s+(\d+)'), (m) => int.parse(m[1]!) < 24 ? 'minSdkVersion 24' : m[0]!);
  if (g != before) {
    gradle.writeAsStringSync(g);
    stdout.writeln('✔ minSdk set to 24 in ${gradle.path}');
  } else {
    stdout.writeln('• minSdk already OK (check ${gradle.path} has minSdk >= 24)');
  }

  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (!manifest.existsSync()) {
    stderr.writeln('AndroidManifest.xml not found.');
    exit(1);
  }
  var m = manifest.readAsStringSync();
  const perms = [
    'android.permission.INTERNET',
    'android.permission.CAMERA',
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.ACCESS_COARSE_LOCATION',
  ];
  final add = perms.where((p) => !m.contains('"$p"')).map((p) => '    <uses-permission android:name="$p" />\n').join();
  if (add.isNotEmpty) {
    final i = m.indexOf('<application');
    m = m.substring(0, i) + add + m.substring(i);
    stdout.writeln('✔ Added permissions: Internet, Camera, Location');
  }
  m = m.replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="Bazar-Sodai"');
  manifest.writeAsStringSync(m);
  stdout.writeln('✔ App name set to "Bazar-Sodai"');
  stdout.writeln('\nNext: flutterfire configure   (README step 4)');
}
