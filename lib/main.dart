import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/license_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/license/license_screen.dart';
import 'screens/main_shell.dart';
import 'utils/app_theme.dart';

Future<void> _requestStoragePermission() async {
  if (!Platform.isAndroid) return;

  final androidInfo = await DeviceInfoPlugin().androidInfo;
  final sdkInt = androidInfo.version.sdkInt;

  if (sdkInt >= 30) {
    // Android 11+ uses MANAGE_EXTERNAL_STORAGE
    final status = await Permission.manageExternalStorage.status;
    if (!status.isGranted) {
      await Permission.manageExternalStorage.request();
    }
  } else {
    // Android 10 and below uses READ/WRITE_EXTERNAL_STORAGE
    final status = await Permission.storage.status;
    if (!status.isGranted) {
      await Permission.storage.request();
    }
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize FFI database factory for desktop platforms (Windows, macOS, Linux)
  if (!kIsWeb &&
      (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Request storage permission on Android 10 (API 29) and below
  await _requestStoragePermission();

  // Allow all orientations for phone and tablet support
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LicenseProvider()),
      ],
      child: const RxLineApp(),
    ),
  );
}

class RxLineApp extends StatefulWidget {
  const RxLineApp({super.key});

  @override
  State<RxLineApp> createState() => _RxLineAppState();
}

class _RxLineAppState extends State<RxLineApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Initialize license check after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<LicenseProvider>(context, listen: false).init();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Provider.of<LicenseProvider>(context, listen: false).recheck();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'RxLine',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.theme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,
          home: Consumer<LicenseProvider>(
            builder: (context, license, _) {
              // Show loading while checking license
              if (license.isLoading) {
                return Scaffold(
                  body: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [AppTheme.primaryGreen, AppTheme.scaffoldBg(context)],
                      ),
                    ),
                    child: const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: Colors.white),
                          SizedBox(height: 16),
                          Text('Checking license...',
                              style: TextStyle(color: Colors.white, fontSize: 16)),
                        ],
                      ),
                    ),
                  ),
                );
              }

              // License not valid → show activation screen
              if (license.needsLicense) {
                return const LicenseScreen();
              }

              // Licensed → show the normal app flow
              return Consumer<AuthProvider>(
                builder: (context, auth, _) {
                  if (auth.isLoggedIn) {
                    return const MainShell();
                  }
                  return const LoginScreen();
                },
              );
            },
          ),
        );
      },
    );
  }
}
