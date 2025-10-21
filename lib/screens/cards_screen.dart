import 'package:flutter/material.dart';
import '../models/folder.dart';
import '../models/card_model.dart';
import '../repositories/card_repository.dart';
import '../repositories/folder_repository.dart';

class CardsScreen extends StatefulWidget {
  final Folder folder;
  const CardsScreen({super.key, required this.folder});

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  final _cardsRepo = CardRepository();
  final _foldersRepo = FolderRepository();

  late Future<List<CardModel>> _futureCards;
  int _count = 0;

  static const minPerFolder = 3;
  static const maxPerFolder = 6;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _futureCards = _cardsRepo.getCardsByFolder(widget.folder.id!);
    });
    _count = await _cardsRepo.countInFolder(widget.folder.id!);
    await _foldersRepo.updatePreviewFromFirstCard(widget.folder.id!);
    setState(() {});
  }

  Future<void> _addCard() async {
    if (_count >= maxPerFolder) {
      await _notice('This folder can only hold $maxPerFolder cards.');
      return;
    }
    // choose from unassigned cards of the same suit
    final opts = await _cardsRepo.getUnassignedCards(suit: widget.folder.name);
    if (opts.isEmpty) {
      await _notice('No unassigned ${widget.folder.name} cards left.');
      return;
    }

    final chosen = await showDialog<CardModel>(
      context: context,
      builder: (_) => SimpleDialog(
        title: Text('Add ${widget.folder.name} card'),
        children: opts
            .map((c) => SimpleDialogOption(
          onPressed: () => Navigator.pop(context, c),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                height: 60,
                child: c.imageUrl == null
                    ? const ColoredBox(color: Colors.black12)
                    : Image.asset(c.imageUrl!, fit: BoxFit.cover),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(c.name)),
            ],
          ),
        ))
            .toList(),
      ),
    );

    if (chosen == null) return;
    await _cardsRepo.updateCard(chosen.copyWith(folderId: widget.folder.id));
    await _reload();
  }

  Future<void> _editCard(CardModel card) async {
    final nameCtl = TextEditingController(text: card.name);
    String? newUrl = card.imageUrl;

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtl, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 12),
            TextField(
              controller: TextEditingController(text: newUrl ?? ''),
              onChanged: (v) => newUrl = v.trim().isEmpty ? null : v.trim(),
              decoration: const InputDecoration(
                labelText: 'Image asset path (optional)',
                hintText: 'assets/cards/j_spade.jpg',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );

    if (saved != true) return;
    await _cardsRepo.updateCard(card.copyWith(name: nameCtl.text.trim(), imageUrl: newUrl));
    await _reload();
  }

  Future<void> _moveCard(CardModel card) async {
    final destId = await _chooseFolderId(excludeId: widget.folder.id!);
    if (destId == null) return;

    final destCount = await _cardsRepo.countInFolder(destId);
    if (destCount >= maxPerFolder) {
      await _notice('Target folder already has $maxPerFolder cards.');
      return;
    }
    await _cardsRepo.updateCard(card.copyWith(folderId: destId));
    await _reload();
  }

  Future<int?> _chooseFolderId({required int excludeId}) async {
    final folders = await _foldersRepo.getAllFolders();
    final options = folders.where((f) => f.id != excludeId).toList();

    return showDialog<int>(
      context: context,
      builder: (_) => SimpleDialog(
        title: const Text('Move to folder'),
        children: options
            .map((f) => SimpleDialogOption(
          onPressed: () => Navigator.pop(context, f.id),
          child: Text(f.name),
        ))
            .toList(),
      ),
    );
  }

  Future<void> _deleteCard(CardModel card) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete card?'),
        content: Text('Remove "${card.name}" from ${widget.folder.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (sure == true) {
      await _cardsRepo.deleteCard(card.id!);
      await _reload();
    }
  }

  Future<void> _notice(String msg) async {
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Notice'),
        content: Text(msg),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final warning = _count < minPerFolder ? 'You need at least $minPerFolder cards.' : null;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.folder.name} ($_count)'),
        actions: [
          if (warning != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Text('MIN $minPerFolder REQ',
                    style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCard,
        label: const Text('Add card'),
        icon: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<CardModel>>(
        future: _futureCards,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          final cards = snap.data ?? [];
          if (cards.isEmpty) return const Center(child: Text('No cards in this folder yet.'));

          return Padding(
            padding: const EdgeInsets.all(12),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.65,
              ),
              itemCount: cards.length,
              itemBuilder: (context, i) {
                final c = cards[i];
                return InkWell(
                  onTap: () => _editCard(c),
                  onLongPress: () => _deleteCard(c),
                  child: Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                            child: c.imageUrl == null
                                ? Container(color: Colors.black12, child: const Center(child: Icon(Icons.image)))
                                : Image.asset(
                              c.imageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image)),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  IconButton(
                                    tooltip: 'Move',
                                    onPressed: () => _moveCard(c),
                                    icon: const Icon(Icons.drive_file_move),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    tooltip: 'Delete',
                                    onPressed: () => _deleteCard(c),
                                    icon: const Icon(Icons.delete_outline),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
