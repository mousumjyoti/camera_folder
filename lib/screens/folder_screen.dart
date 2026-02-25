import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:camera_folder/screens/camera_screen.dart';

class ClipboardState {
  static final ClipboardState instance = ClipboardState._();
  ClipboardState._();

  String? sourcePath;
  bool isMove = false;

  void copy(String path) {
    sourcePath = path;
    isMove = false;
  }

  void move(String path) {
    sourcePath = path;
    isMove = true;
  }

  void clear() {
    sourcePath = null;
    isMove = false;
  }

  bool get hasContent => sourcePath != null;
}

class FolderScreen extends StatefulWidget {
  final String path;

  const FolderScreen({super.key, required this.path});

  @override
  State<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends State<FolderScreen> {
  List<FileSystemEntity> _entities = [];

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  // Refresh UI when navigating back to check clipboard state
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    setState(() {}); // trigger rebuild to check clipboard state
  }

  Future<void> _loadFiles() async {
    final dir = Directory(widget.path);
    if (await dir.exists()) {
      setState(() {
        _entities = dir.listSync()
          ..sort((a, b) {
            // Folders first, then files
            if (a is Directory && b is File) return -1;
            if (a is File && b is Directory) return 1;
            return a.path.compareTo(b.path);
          });
      });
    }
  }

  Future<void> _createFolder() async {
    final controller = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Folder'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Folder Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                final newPath = p.join(widget.path, controller.text);
                await Directory(newPath).create();
                Navigator.pop(context);
                _loadFiles();
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _navigateToFolder(String path) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FolderScreen(path: path)),
    ).then((_) => _loadFiles());
  }

  void _openCamera() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CameraScreen(savePath: widget.path),
      ),
    ).then((_) => _loadFiles());
  }

  void _deleteEntity(FileSystemEntity entity) async {
    try {
      await entity.delete(recursive: true);
      _loadFiles();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting: $e')),
      );
    }
  }

  Future<void> _renameEntity(FileSystemEntity entity) async {
    final currentName = p.basename(entity.path);
    final controller = TextEditingController(text: currentName);

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'New Name'),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.isEmpty) return;
              
              if (controller.text == currentName) {
                Navigator.pop(dialogContext);
                return;
              }

              final newPath = p.join(p.dirname(entity.path), controller.text);
              try {
                await entity.rename(newPath);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                _loadFiles();
              } catch (e) {
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error renaming: $e')),
                  );
                }
              }
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  Future<void> _pasteEntity() async {
    final sourcePath = ClipboardState.instance.sourcePath;
    if (sourcePath == null) return;

    final sourceName = p.basename(sourcePath);
    final destPath = p.join(widget.path, sourceName);

    try {
      final sourceEntity = FileSystemEntity.isDirectorySync(sourcePath)
          ? Directory(sourcePath)
          : File(sourcePath);
      
      if (sourceEntity.path == destPath) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot paste into itself')),
        );
        return;
      }

      if (ClipboardState.instance.isMove) {
        await sourceEntity.rename(destPath);
      } else {
        if (sourceEntity is Directory) {
          await _copyDirectory(sourceEntity, Directory(destPath));
        } else if (sourceEntity is File) {
          await sourceEntity.copy(destPath);
        }
      }

      ClipboardState.instance.clear();
      setState(() {});
      _loadFiles();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paste successful')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error pasting: $e')),
      );
    }
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(recursive: false)) {
      final entityName = p.basename(entity.path);
      final newPath = p.join(destination.path, entityName);
      if (entity is Directory) {
        await _copyDirectory(entity, Directory(newPath));
      } else if (entity is File) {
        await entity.copy(newPath);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dirName = p.basename(widget.path);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(dirName.isEmpty ? 'Root' : dirName),
        actions: [
          if (ClipboardState.instance.hasContent)
            IconButton(
              icon: Icon(ClipboardState.instance.isMove ? Icons.drive_file_move : Icons.content_paste),
              onPressed: _pasteEntity,
              tooltip: ClipboardState.instance.isMove ? 'Move Here' : 'Paste Here',
            ),
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: _openCamera,
            tooltip: 'Take Photo in this Folder',
          ),
        ],
      ),
      body: _entities.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.folder_open, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'Empty Folder',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  const Text('Create a folder or take a photo'),
                ],
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.8,
              ),
              itemCount: _entities.length,
              itemBuilder: (context, index) {
                final entity = _entities[index];
                final isDir = entity is Directory;
                final name = p.basename(entity.path);

                return InkWell(
                  onTap: () {
                    if (isDir) {
                      _navigateToFolder(entity.path);
                    } else {
                      // Open image viewer (simple dialog for now)
                      showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          child: Image.file(File(entity.path)),
                        ),
                      );
                    }
                  },
                  onLongPress: () {
                    showModalBottomSheet(
                      context: context,
                      builder: (sheetContext) => SafeArea(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ListTile(
                              leading: const Icon(Icons.edit),
                              title: const Text('Rename'),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _renameEntity(entity);
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.content_copy),
                              title: const Text('Copy'),
                              onTap: () {
                                ClipboardState.instance.copy(entity.path);
                                Navigator.pop(sheetContext);
                                setState(() {});
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Copied to clipboard')),
                                );
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.drive_file_move),
                              title: const Text('Move'),
                              onTap: () {
                                ClipboardState.instance.move(entity.path);
                                Navigator.pop(sheetContext);
                                setState(() {});
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Ready to move')),
                                );
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.delete, color: Colors.red),
                              title: const Text('Delete', style: TextStyle(color: Colors.red)),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                showDialog(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: Text('Delete "$name"?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(dialogContext),
                                        child: const Text('Cancel'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(dialogContext);
                                          _deleteEntity(entity);
                                        },
                                        child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDir ? Colors.blue.shade50 : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isDir ? Colors.blue.shade100 : Colors.grey.shade300,
                            ),
                          ),
                          child: Center(
                            child: isDir
                                ? Icon(Icons.folder, size: 48, color: Colors.blue.shade400)
                                : (name.toLowerCase().endsWith('.jpg') || name.toLowerCase().endsWith('.png'))
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.file(
                                          File(entity.path),
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                          height: double.infinity,
                                          errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
                                        ),
                                      )
                                    : const Icon(Icons.insert_drive_file, size: 48, color: Colors.grey),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createFolder,
        child: const Icon(Icons.create_new_folder),
      ),
    );
  }
}
