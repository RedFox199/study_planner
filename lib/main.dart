import 'package:flutter/material.dart';
import 'database_helper.dart';

// LOGIC: Open the databse before the app starts.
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
      title: 'My Studdy Planner',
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

// LOGIC: This clas holds my goals and my funtionns.
class _MyHomePageState extends State<MyHomePage> {
  // LOGIC: My goals live in this list and are loaded from the databse.
  List<Map<String, dynamic>> _myGoals = [];

  @override
  void initState() {
    super.initState();
    _loadMyGoals();
  }

  // LOGIC: This funtion loads saved goals from the databse.
  Future<void> _loadMyGoals() async {
    List<Map<String, dynamic>> loadedGoals = await getGoals();
    setState(() {
      _myGoals = loadedGoals;
    });
  }

  int get totalHrs {
    return _myGoals.fold(0, (sum, goal) => sum + (goal['hours'] as int));
  }

  int get doneGoals {
    return _myGoals.where((goal) => goal['done'] == true).length;
  }

  int get leftGoals {
    return _myGoals.where((goal) => goal['done'] == false).length;
  }

  // LOGIC: This opens the add screen and saves the new goal.
  void _openAddPage() async {
    final newGoalMap = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddGoalScreen(),
      ),
    );

    if (newGoalMap != null) {
      // LOGIC: Save it in the databse and keep the id SQLite gives back.
      int newGoalId =
          await insertGoal(Map<String, dynamic>.from(newGoalMap as Map));
      setState(() {
        _myGoals.add({
          'id': newGoalId,
          'subject': newGoalMap['subject'],
          'hours': newGoalMap['hours'],
          'done': newGoalMap['done'],
        });
      });
    }
  }

  // LOGIC: This funtion makes a done goal not done, and the other way around.
  Future<void> _toggleGoalDone(int index) async {
    int id = _myGoals[index]['id'];
    bool isDone = _myGoals[index]['done'];
    bool nowDone = !isDone;
    await updateGoal(id, nowDone);
    setState(() {
      _myGoals[index]['done'] = nowDone;
    });
  }

  // LOGIC: This funtion removes one goal from the databse and the screen.
  Future<void> _removeGoal(int index) async {
    int id = _myGoals[index]['id'];
    await deleteGoal(id);
    setState(() {
      _myGoals.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // STATIC: The bar at the top with the title.
      appBar: AppBar(
        title: const Text('My Studdy Planner'),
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
                    title: 'Total hours',
                    valueText: '$totalHrs',
                  ),
                ),
                Expanded(
                  child: SummaryCard(
                    title: 'Completd goals',
                    valueText: '$doneGoals',
                  ),
                ),
                Expanded(
                  child: SummaryCard(
                    title: 'Remaining goals',
                    valueText: '$leftGoals',
                  ),
                ),
              ],
            ),
          ),

          // STATIC: The heading above my goals.
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'My Study Goalz',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),

          // CONNECTION: The list on screen is built from my goals list.
          Expanded(
            child: _myGoals.isEmpty
                ? const Center(
                    child: Text(
                      'No studdy goals yet.\nTap the + buton to add one!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  )
                : ListView.builder(
                    itemCount: _myGoals.length,
                    itemBuilder: (BuildContext context, int index) {
                      String subject = _myGoals[index]['subject'];
                      int hours = _myGoals[index]['hours'];
                      bool done = _myGoals[index]['done'];

                      // STATIC: One card for each goal.
                      return Card(
                        child: ListTile(
                          leading: Checkbox(
                            value: done,
                            onChanged: (value) {
                              _toggleGoalDone(index);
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
                              _removeGoal(index);
                            },
                          ),
                          onTap: () {
                            _toggleGoalDone(index);
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),

      // CONNECTION: The plus buton calls my add funtion.
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _openAddPage();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class SummaryCard extends StatelessWidget {
  final String title;
  final String valueText;

  const SummaryCard({
    super.key,
    required this.title,
    required this.valueText,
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
              valueText,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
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
  final TextEditingController _subjectCtrl = TextEditingController();
  final TextEditingController _hoursCtrl = TextEditingController();
  String _errorMsg = '';

  void _saveGoalBtn() {
    String subjectName = _subjectCtrl.text.trim();
    String hoursText = _hoursCtrl.text.trim();
    int? hoursNum = int.tryParse(hoursText);

    if (subjectName.isEmpty) {
      setState(() {
        _errorMsg = 'Pls enter a subject name.';
      });
      return;
    }

    if (hoursNum == null || hoursNum <= 0) {
      setState(() {
        _errorMsg = 'Pls enter a number of hours bigger than 0.';
      });
      return;
    }

    Navigator.pop(context, {
      'subject': subjectName,
      'hours': hoursNum,
      'done': false,
    });
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _hoursCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Studdy Goal'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: <Widget>[
            TextField(
              controller: _subjectCtrl,
              decoration: const InputDecoration(
                labelText: 'Subjct',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hoursCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Hourz',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (_errorMsg.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Text(
                  _errorMsg,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ElevatedButton(
              onPressed: () {
                _saveGoalBtn();
              },
              child: const Text('Savve'),
            ),
          ],
        ),
      ),
    );
  }
}
