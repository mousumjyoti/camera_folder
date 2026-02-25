import 'dart:io';
import 'package:flutter/material.dart';

import 'package:permission_handler/permission_handler.dart';
import 'package:camera_folder/screens/folder_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Camera In Folder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: const PermissionHandlerScreen(),
    );
  }
}

class PermissionHandlerScreen extends StatefulWidget {
  const PermissionHandlerScreen({super.key});

  @override
  State<PermissionHandlerScreen> createState() => _PermissionHandlerScreenState();
}

class _PermissionHandlerScreenState extends State<PermissionHandlerScreen> {
  bool _hasPermissions = false;
  String? _initialPath;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }



  Future<void> _checkPermissions() async {
    try {
      // Request storage permissions
      // For Android 11+ (API 30+)
      if (await Permission.manageExternalStorage.request().isGranted) {
        _setPath();
        return;
      }
      
      // For Android 10 and below
      var status = await Permission.storage.status;
      if (!status.isGranted) {
        status = await Permission.storage.request();
      }

      if (status.isGranted) {
        _setPath();
      } else {
        // Open settings if permanently denied
        if (status.isPermanentlyDenied) {
          openAppSettings();
        }
      }
    } catch (e) {
      debugPrint('Error checking permissions: $e');
    }
  }

  Future<void> _setPath() async {
    try {
      // Use a public directory in internal storage
      // /storage/emulated/0/Camera In Folder
      final Directory extDir = Directory('/storage/emulated/0/Camera In Folder');
      
      if (!await extDir.exists()) {
        await extDir.create(recursive: true);
      }
      
      setState(() {
        _hasPermissions = true;
        _initialPath = extDir.path;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating directory: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasPermissions && _initialPath != null) {
      return FolderScreen(path: _initialPath!);
    }

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('Permissions Required'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _checkPermissions,
              child: const Text('Grant Permissions'),
            ),
          ],
        ),
      ),
    );
  }
}
