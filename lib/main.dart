import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

void main() => runApp(const TaskApp());

class Task {
  final int? id;
  final String name;
  final bool completed;

  const Task({this.id, required this.name, this.completed = false});

  Task copyWith({int? id, String? name, bool? completed}) {
    return Task(
      id: id ?? this.id,
      name: name ?? this.name,
      completed: completed ?? this.completed,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'completed': completed ? 1 : 0,
  };

  factory Task.fromMap(Map<String, Object?> m) => Task(
    id: m['id'] as int?,
    name: m['name'] as String,
    completed: (m['completed'] as int) == 1,
  );
}

class TaskDb {
  TaskDb._();
  static final TaskDb I = TaskDb._();

  static const _dbName = 'tasks.db';
  static const _dbVersion = 1;
  static const _table = 'tasks';

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            completed INTEGER NOT NULL DEFAULT 0
          );
        ''');
      },
    );
  }

  Future<List<Task>> all() async {
    final d = await db;
    final rows = await d.query(_table, orderBy: 'id ASC');
    return rows.map(Task.fromMap).toList();
  }

  Future<Task> insert(Task t) async {
    final d = await db;
    final id = await d.insert(_table, t.toMap()..remove('id'));
    return t.copyWith(id: id);
  }

  Future<void> update(Task t) async {
    final d = await db;
    await d.update(_table, t.toMap()..remove('id'),
        where: 'id = ?', whereArgs: [t.id]);
  }

  Future<void> delete(int id) async {
    final d = await db;
    await d.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}

class TaskApp extends StatefulWidget {
  const TaskApp({super.key});
  @override
  State<TaskApp> createState() => _TaskAppState();
}

class _TaskAppState extends State<TaskApp> {
  ThemeMode _mode = ThemeMode.system;

  void _toggleTheme() {
    setState(() {
      _mode = _mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Task Manager',
      debugShowCheckedModeBanner: false,
      themeMode: _mode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: TaskListScreen(onToggleTheme: _toggleTheme, themeMode: _mode),
    );
  }
}

class TaskListScreen extends StatefulWidget {
  final VoidCallback onToggleTheme;
  final ThemeMode themeMode;
  const TaskListScreen({super.key, required this.onToggleTheme, required this.themeMode});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  List<Task> _tasks = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await TaskDb.I.all();
    setState(() {
      _tasks = rows;
      _loading = false;
    });
  }

  Future<void> _addTask() async {
    if (!_formKey.currentState!.validate()) return;
    final name = _controller.text.trim();
    final inserted = await TaskDb.I.insert(Task(name: name));
    setState(() {
      _tasks = List.of(_tasks)..add(inserted);
      _controller.clear();
    });
  }

  Future<void> _toggleCompleted(int index, bool? value) async {
    final t = _tasks[index].copyWith(completed: value ?? false);
    await TaskDb.I.update(t);
    setState(() {
      _tasks = List.of(_tasks)..[index] = t;
    });
  }

  Future<void> _deleteTask(int index) async {
    final id = _tasks[index].id!;
    await TaskDb.I.delete(id);
    setState(() {
      final copy = List.of(_tasks)..removeAt(index);
      _tasks = copy;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Manager'),
        actions: [
          IconButton(
            tooltip: widget.themeMode == ThemeMode.dark ? 'Light Mode' : 'Dark Mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Form(
              key: _formKey,
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        labelText: '',
                        border: OutlineInputBorder(),
                      ),
                      onFieldSubmitted: (_) => _addTask(),
                      validator: (v) {
                        final t = v?.trim() ?? '';
                        if (t.isEmpty) return 'Task name is required';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _addTask,
                    icon: const Icon(Icons.add),
                    label: const Text('Add'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (_tasks.isEmpty)
              const Expanded(child: Center(child: Text('No tasks yet. Add your first task!')))
            else
              Expanded(
                child: ListView.separated(
                  itemCount: _tasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final task = _tasks[index];
                    return Material(
                      elevation: 1,
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        leading: Checkbox(
                          value: task.completed,
                          onChanged: (v) => _toggleCompleted(index, v),
                        ),
                        title: Text(
                          task.name,
                          style: TextStyle(
                            decoration: task.completed ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _deleteTask(index),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
