import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FlashLearnApp());
}

const purple = Color(0xFF7656D6);
const darkPurple = Color(0xFF49318F);
const background = Color(0xFFF7F5FC);

class Flashcard {
  String question;
  String answer;
  String subject;

  Flashcard({
    required this.question,
    required this.answer,
    required this.subject,
  });

  Map<String, dynamic> toJson() => {
    'question': question,
    'answer': answer,
    'subject': subject,
  };

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      question: json['question'],
      answer: json['answer'],
      subject: json['subject'] ?? 'General',
    );
  }
}

class FlashLearnApp extends StatelessWidget {
  const FlashLearnApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FlashLearn',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(seedColor: purple),
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int tab = 0;
  bool loading = true;

  final List<String> subjects = [
    'C Programming',
    'Python',
    'Java',
    'DSA',
    'Operating Systems',
    'General',
  ];

  List<Flashcard> cards = [];

  int xp = 0;
  int totalAnswered = 0;
  int correctAnswers = 0;
  int quizzesCompleted = 0;
  int streak = 0;
  String lastStudyDate = '';

  String selectedSubject = 'All Subjects';

  int quizIndex = 0;
  List<int> quizCards = [];
  bool answerVisible = false;
  int quizCorrect = 0;
  int quizAnswered = 0;
  bool quizFinished = false;

  String today() {
    final d = DateTime.now();
    return '${d.year}-${d.month}-${d.day}';
  }

  String yesterday() {
    final d = DateTime.now().subtract(const Duration(days: 1));
    return '${d.year}-${d.month}-${d.day}';
  }

  List<Flashcard> get visibleCards {
    if (selectedSubject == 'All Subjects') return cards;
    return cards.where((c) => c.subject == selectedSubject).toList();
  }

  double get accuracy {
    if (totalAnswered == 0) return 0;
    return correctAnswers / totalAnswered;
  }

  int get level => (xp ~/ 100) + 1;

  int get xpToNextLevel => 100 - (xp % 100);

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final saved = prefs.getString('flashlearn_cards');

    if (saved == null) {
      cards = [
        Flashcard(
          question: 'What is C?',
          answer: 'C is a general-purpose programming language.',
          subject: 'C Programming',
        ),
        Flashcard(
          question: 'What is a pointer?',
          answer: 'A pointer stores the memory address of another variable.',
          subject: 'C Programming',
        ),
        Flashcard(
          question: 'What is Python?',
          answer: 'Python is a high-level programming language.',
          subject: 'Python',
        ),
        Flashcard(
          question: 'What is a list in Python?',
          answer: 'A list is an ordered, mutable collection.',
          subject: 'Python',
        ),
        Flashcard(
          question: 'What is an algorithm?',
          answer: 'An algorithm is a finite sequence of steps to solve a problem.',
          subject: 'DSA',
        ),
        Flashcard(
          question: 'What is a stack?',
          answer: 'A stack is a LIFO data structure.',
          subject: 'DSA',
        ),
        Flashcard(
          question: 'What is an operating system?',
          answer: 'An operating system manages computer hardware and software.',
          subject: 'Operating Systems',
        ),
        Flashcard(
          question: 'What is a process?',
          answer: 'A process is a program currently in execution.',
          subject: 'Operating Systems',
        ),
        Flashcard(
          question: 'What is Java?',
          answer: 'Java is a class-based, object-oriented programming language.',
          subject: 'Java',
        ),
      ];
    } else {
      cards = (jsonDecode(saved) as List)
          .map((e) => Flashcard.fromJson(e))
          .toList();
    }

    xp = prefs.getInt('flashlearn_xp') ?? 0;
    totalAnswered = prefs.getInt('flashlearn_answered') ?? 0;
    correctAnswers = prefs.getInt('flashlearn_correct') ?? 0;
    quizzesCompleted = prefs.getInt('flashlearn_quizzes') ?? 0;
    streak = prefs.getInt('flashlearn_streak') ?? 0;
    lastStudyDate = prefs.getString('flashlearn_date') ?? '';

    if (mounted) {
      setState(() => loading = false);
    }

    await saveData();
  }

  Future<void> saveData() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'flashlearn_cards',
      jsonEncode(cards.map((c) => c.toJson()).toList()),
    );

    await prefs.setInt('flashlearn_xp', xp);
    await prefs.setInt('flashlearn_answered', totalAnswered);
    await prefs.setInt('flashlearn_correct', correctAnswers);
    await prefs.setInt('flashlearn_quizzes', quizzesCompleted);
    await prefs.setInt('flashlearn_streak', streak);
    await prefs.setString('flashlearn_date', lastStudyDate);
  }

  void recordStudy() {
    final now = today();

    if (lastStudyDate == now) return;

    if (lastStudyDate == yesterday()) {
      streak++;
    } else {
      streak = 1;
    }

    lastStudyDate = now;
  }

  void startQuiz() {
    final available = visibleCards;

    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add some flashcards first!')),
      );
      return;
    }

    final indexes = List.generate(available.length, (i) => i);
    indexes.shuffle(Random());

    setState(() {
      quizCards = indexes;
      quizIndex = 0;
      quizCorrect = 0;
      quizAnswered = 0;
      answerVisible = false;
      quizFinished = false;
      tab = 2;
    });
  }

  Future<void> submitAnswer(bool correct) async {
    setState(() {
      quizAnswered++;
      totalAnswered++;

      if (correct) {
        quizCorrect++;
        correctAnswers++;
        xp += 10;
      }

      recordStudy();
      answerVisible = false;

      if (quizIndex < quizCards.length - 1) {
        quizIndex++;
      } else {
        quizFinished = true;
        quizzesCompleted++;
        xp += 20;
      }
    });

    await saveData();

    if (quizFinished) {
      showResult();
    }
  }

  void showResult() {
    Future.delayed(const Duration(milliseconds: 250), () {
      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.emoji_events,
                  size: 65,
                  color: Color(0xFFFFB52E),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Quiz completed!',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$quizCorrect / $quizAnswered correct',
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.bold,
                    color: purple,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '+${quizCorrect * 10 + 20} XP earned!',
                  style: const TextStyle(
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                const Text('Keep learning and reach your next level!'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  setState(() => tab = 0);
                },
                child: const Text('Go to Dashboard'),
              ),
            ],
          );
        },
      );
    });
  }

  Future<void> editCard({int? index}) async {
    final editing = index != null;

    final q = TextEditingController(
      text: editing ? cards[index].question : '',
    );
    final a = TextEditingController(
      text: editing ? cards[index].answer : '',
    );

    String subject = editing ? cards[index].subject : subjects.first;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              title: Text(editing ? 'Edit Flashcard' : 'New Flashcard'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: q,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Question',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: a,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Answer',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 15),
                    DropdownButtonFormField<String>(
                      value: subject,
                      decoration: const InputDecoration(
                        labelText: 'Subject',
                        border: OutlineInputBorder(),
                      ),
                      items: subjects.map((s) {
                        return DropdownMenuItem(
                          value: s,
                          child: Text(s),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) {
                          dialogSetState(() => subject = v);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (q.text.trim().isEmpty ||
                        a.text.trim().isEmpty) {
                      return;
                    }

                    setState(() {
                      final card = Flashcard(
                        question: q.text.trim(),
                        answer: a.text.trim(),
                        subject: subject,
                      );

                      if (editing) {
                        cards[index] = card;
                      } else {
                        cards.add(card);
                      }
                    });

                    await saveData();

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  },
                  child: Text(editing ? 'Save Changes' : 'Add Card'),
                ),
              ],
            );
          },
        );
      },
    );

    q.dispose();
    a.dispose();
  }

  Future<void> deleteCard(int index) async {
    setState(() {
      cards.removeAt(index);
    });
    await saveData();
  }

  Widget statCard(String title, String value, IconData icon,
      Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget dashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hello, Learner! 👋',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Ready to level up your knowledge?',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [purple, darkPurple],
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bolt, color: Colors.amber, size: 30),
                    SizedBox(width: 8),
                    Text(
                      'YOUR LEARNING JOURNEY',
                      style: TextStyle(
                        color: Colors.white70,
                        letterSpacing: 1,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Text(
                  'Level $level',
                  style: const TextStyle(
                    fontSize: 32,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$xp XP earned  •  $xpToNextLevel XP to next level',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: (xp % 100) / 100,
                    minHeight: 10,
                    backgroundColor: Colors.white24,
                    color: Colors.amber,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: Colors.orangeAccent,
                      size: 30,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '$streak day streak!',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          const Text(
            'Your Statistics',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              statCard('Flashcards', '${cards.length}',
                  Icons.style, purple),
              const SizedBox(width: 10),
              statCard('Answered', '$totalAnswered',
                  Icons.quiz, Colors.blue),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              statCard('Accuracy',
                  '${(accuracy * 100).round()}%',
                  Icons.track_changes, Colors.green),
              const SizedBox(width: 10),
              statCard('Quizzes', '$quizzesCompleted',
                  Icons.emoji_events, Colors.orange),
            ],
          ),

          const SizedBox(height: 25),
          const Text(
            'Explore Subjects',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          ...subjects.map((s) {
            final count = cards.where((c) => c.subject == s).length;

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 9),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: purple.withOpacity(0.12),
                  child: const Icon(Icons.menu_book, color: purple),
                ),
                title: Text(
                  s,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('$count flashcards'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  setState(() {
                    selectedSubject = s;
                    tab = 1;
                  });
                },
              ),
            );
          }),

          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: startQuiz,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start a Quiz'),
              style: FilledButton.styleFrom(
                backgroundColor: purple,
                padding: const EdgeInsets.all(17),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget studyScreen() {
    final list = visibleCards;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: selectedSubject,
                  decoration: const InputDecoration(
                    labelText: 'Choose Subject',
                    filled: true,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    'All Subjects',
                    ...subjects,
                  ].map((s) {
                    return DropdownMenuItem(
                      value: s,
                      child: Text(s),
                    );
                  }).toList(),
                  onChanged: (v) {
                    setState(() => selectedSubject = v!);
                  },
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                onPressed: () => editCard(),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),

        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Text('No cards here. Add your first card!'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final card = list[i];
                    final realIndex = cards.indexOf(card);

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Chip(
                              label: Text(card.subject),
                              backgroundColor:
                                  purple.withOpacity(0.12),
                              side: BorderSide.none,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              card.question,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              card.answer,
                              style: const TextStyle(
                                color: Colors.black54,
                              ),
                            ),
                            const Divider(height: 25),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  onPressed: () =>
                                      editCard(index: realIndex),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      deleteCard(realIndex),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget quizScreen() {
    if (quizCards.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.psychology_alt,
                  size: 75, color: purple),
              const SizedBox(height: 15),
              const Text(
                'Ready for a challenge?',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Test your knowledge and earn XP points!',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: startQuiz,
                child: const Text('Start Quiz'),
              ),
            ],
          ),
        ),
      );
    }

    if (quizFinished) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.emoji_events,
                size: 75, color: Colors.amber),
            const SizedBox(height: 15),
            const Text('Quiz completed!',
                style: TextStyle(fontSize: 25)),
            Text('$quizCorrect correct answers'),
            FilledButton(
              onPressed: startQuiz,
              child: const Text('Play Again'),
            ),
          ],
        ),
      );
    }

    final card = visibleCards[quizCards[quizIndex]];

    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'QUESTION ${quizIndex + 1} OF ${quizCards.length}',
            style: const TextStyle(
              color: purple,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 15),
          LinearProgressIndicator(
            value: (quizIndex + 1) / quizCards.length,
            color: purple,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 30),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [purple, darkPurple],
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              children: [
                const Icon(Icons.lightbulb_outline,
                    color: Colors.white, size: 45),
                const SizedBox(height: 20),
                Text(
                  card.subject,
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),
                Text(
                  card.question,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (answerVisible) ...[
                  const Divider(color: Colors.white54, height: 35),
                  const Text(
                    'CORRECT ANSWER',
                    style: TextStyle(
                      color: Colors.white70,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    card.answer,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 25),

          if (!answerVisible)
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  setState(() => answerVisible = true);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: purple,
                  padding: const EdgeInsets.all(17),
                ),
                child: const Text('Reveal Answer'),
              ),
            )
          else ...[
            const Text(
              'Did you answer correctly?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => submitAnswer(false),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Not quite'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.orange,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => submitAnswer(true),
                    icon: const Icon(Icons.check),
                    label: const Text('I got it!'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget achievements() {
    final badges = [
      ['First Steps', 'Answer your first question', totalAnswered >= 1],
      ['Quick Learner', 'Answer 10 questions', totalAnswered >= 10],
      ['Knowledge Seeker', 'Answer 50 questions', totalAnswered >= 50],
      ['Perfect Start', 'Get 5 answers correct', correctAnswers >= 5],
      ['Quiz Champion', 'Complete 5 quizzes', quizzesCompleted >= 5],
      ['On Fire', 'Maintain a 3-day streak', streak >= 3],
      ['XP Explorer', 'Earn 500 XP', xp >= 500],
      ['Master Learner', 'Reach level 10', level >= 10],
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Your Achievements 🏆',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Keep learning to unlock new rewards!',
          style: TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 20),
        ...badges.map((b) {
          final unlocked = b[2] as bool;

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: unlocked
                    ? Colors.amber.withOpacity(0.2)
                    : Colors.grey.withOpacity(0.15),
                child: Icon(
                  unlocked ? Icons.emoji_events : Icons.lock_outline,
                  color: unlocked ? Colors.orange : Colors.grey,
                ),
              ),
              title: Text(
                b[0] as String,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(b[1] as String),
              trailing: Icon(
                unlocked ? Icons.check_circle : Icons.lock,
                color: unlocked ? Colors.green : Colors.grey,
              ),
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final pages = [
      dashboard(),
      studyScreen(),
      quizScreen(),
      achievements(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: purple),
            SizedBox(width: 8),
            Text(
              'FlashLearn',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Chip(
              avatar: const Icon(Icons.bolt,
                  color: Colors.orange, size: 18),
              label: Text('$xp XP'),
              backgroundColor: Colors.amber.withOpacity(0.15),
              side: BorderSide.none,
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: tab,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) {
          setState(() => tab = value);
        },
        backgroundColor: Colors.white,
        indicatorColor: purple.withOpacity(0.13),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: purple),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.style_outlined),
            selectedIcon: Icon(Icons.style, color: purple),
            label: 'Study',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_outlined),
            selectedIcon: Icon(Icons.quiz, color: purple),
            label: 'Quiz',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events, color: purple),
            label: 'Rewards',
          ),
        ],
      ),
    );
  }
}