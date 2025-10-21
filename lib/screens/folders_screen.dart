import 'package:flutter/material.dart';
import '../repositories/folder_repository.dart';
import '../models/folder.dart';
import 'cards_screen.dart';

class FoldersScreen extends StatefulWidget {
  const FoldersScreen({super.key});

  @override
  State<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends State<FoldersScreen> {
  final _foldersRepo = FolderRepository();
  late Future<List<Folder>> _future;

  @override
  void initState() {
    super.initState();
    _future = _foldersRepo.getAllFolders();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _foldersRepo.getAllFolders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Card Organizer - Folders')),
      body: FutureBuilder<List<Folder>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          final folders = snap.data ?? [];
          if (folders.isEmpty) return const Center(child: Text('No folders.'));

          return RefreshIndicator(
            onRefresh: _refresh,
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              itemCount: folders.length,
              itemBuilder: (context, i) {
                final f = folders[i];
                return FutureBuilder<int>(
                  future: _foldersRepo.countCardsInFolder(f.id!),
                  builder: (context, countSnap) {
                    final count = countSnap.data ?? 0;
                    return InkWell(
                      onTap: () async {
                        await Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => CardsScreen(folder: f),
                        ));
                        await _foldersRepo.updatePreviewFromFirstCard(f.id!);
                        await _refresh();
                      },
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                child: f.previewImage == null
                                    ? Container(
                                  color: Colors.black12,
                                  child: const Center(child: Text('No preview')),
                                )
                                    : Image.asset(
                                  f.previewImage!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                  const Center(child: Icon(Icons.image_not_supported)),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(f.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  const SizedBox(height: 6),
                                  Text('$count card(s)'),
                                  if (count < 3)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 6.0),
                                      child: Text('Need at least 3',
                                          style: TextStyle(color: Colors.orange)),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
