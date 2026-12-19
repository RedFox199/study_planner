import 'package:flutter/material.dart';
import 'database_helper.dart';

// LOGIC: Open the database before the app starts.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDatabase();
  runApp(const MyApp());
}

// STATIC: MyApp is the whole app.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Study Planner',
      home: const MyHomePage(),
    );
  }
}

// STATIC: This is the page that opens first.
class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

// LOGIC: This class holds my goals and my functions.
class _MyHomePageState extends State<MyHomePage> {
  // LOGIC: My goals live in this list and are loaded from the database.
  List<Map<String, dynamic>> _goals = [];

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  // LOGIC: This function loads saved goals from the database.
  Future<void> _loadGoals() async {
    List<Map<String, dynamic>> savedGoals = await getGoals();
    setState(() {
      _goals = savedGoals;
    });
  }

  int get totalHours {
    return _goals.fold(0, (sum, goal) => sum + (goal['hours'] as int));
  }

  int get completedGoals {
    return _goals.where((goal) => goal['done'] == true).length;
  }

  int get remainingGoals {
    return _goals.where((goal) => goal['done'] == false).length;
  }

  // LOGIC: This opens the add screen and saves the new goal.
  void _openAddGoalScreen() async {
    final newGoal = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddGoalScreen(),
      ),
    );

    if (newGoal != null) {
      // LOGIC: Save it in the database and keep the id SQLite gives back.
      int newId = await insertGoal(Map<String, dynamic>.from(newGoal as Map));
      setState(() {
        _goals.add({
          'id': newId,
          'subject': newGoal['subject'],
          'hours': newGoal['hours'],
          'done': newGoal['done'],
        });
      });
    }
  }

  // LOGIC: This function makes a done goal not done, and the other way around.
  Future<void> _toggleGoal(int index) async {
    int id = _goals[index]['id'];
    bool done = _goals[index]['done'];
    bool newDone = !done;
    await updateGoal(id, newDone);
    setState(() {
      _goals[index]['done'] = newDone;
    });
  }

  // LOGIC: This function removes one goal from the database and the screen.
  Future<void> _deleteGoal(int index) async {
    int id = _goals[index]['id'];
    await deleteGoal(id);
    setState(() {
      _goals.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // STATIC: The bar at the top with the title.
      appBar: AppBar(
        title: const Text('My Study Planner'),
      ),

      // STATIC: Everything under the top bar.
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: SummaryCard(
                    label: 'Total hours',
                    value: '$totalHours',
                  ),
                ),
                Expanded(
                  child: SummaryCard(
                    label: 'Completed goals',
                    value: '$completedGoals',
                  ),
                ),
                Expanded(
                  child: SummaryCard(
                    label: 'Remaining goals',
                    value: '$remainingGoals',
                  ),
                ),
              ],
            ),
          ),

          // STATIC: The heading above my goals.
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'My Study Goals',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),

          // CONNECTION: The list on screen is built from my goals list.
          Expanded(
            child: _goals.isEmpty
                ? const Center(
                    child: Text(
                      'No study goals yet.\nTap the + button to add one!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: _goals.length,
                    itemBuilder: (BuildContext context, int index) {
                      String subject = _goals[index]['subject'];
                      int hours = _goals[index]['hours'];
                      bool done = _goals[index]['done'];

                      // STATIC: One card for each goal.
                      return Card(
                        child: ListTile(
                          leading: Checkbox(
                            value: done,
                            onChanged: (value) {
                              _toggleGoal(index);
                            },
                          ),
                          title: Text(
                            subject,
                            style: TextStyle(
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                          subtitle: Text('$hours hours'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () {
                              _deleteGoal(index);
                            },
                          ),
                          onTap: () {
                            _toggleGoal(index);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),

      // CONNECTION: The plus button calls my add function.
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _openAddGoalScreen();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class SummaryCard extends StatelessWidget {
  final String label;
  final String value;

  const SummaryCard({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class AddGoalScreen extends StatefulWidget {
  const AddGoalScreen({super.key});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _hoursController = TextEditingController();
  String _errorMessage = '';

  void _saveGoal() {
    String subject = _subjectController.text.trim();
    String hoursText = _hoursController.text.trim();
    int? hours = int.tryParse(hoursText);

    if (subject.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a subject name.';
      });
      return;
    }

    if (hours == null || hours <= 0) {
      setState(() {
        _errorMessage = 'Please enter a number of hours greater than 0.';
      });
      return;
    }

    Navigator.pop(context, {
      'subject': subject,
      'hours': hours,
      'done': false,
    });
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Study Goal'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            TextField(
              controller: _subjectController,
              decoration: const InputDecoration(
                labelText: 'Subject',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hoursController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Hours',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (_errorMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ElevatedButton(
              onPressed: () {
                _saveGoal();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

//i just finished phase 4 yooooo
