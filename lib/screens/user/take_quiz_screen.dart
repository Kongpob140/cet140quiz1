import 'package:cet140quiz/screens/user/result_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class TakeQuizScreen extends StatefulWidget {
  final DocumentSnapshot quizDoc;
  const TakeQuizScreen({super.key, required this.quizDoc});

  @override
  State<TakeQuizScreen> createState() => _TakeQuizScreenState();
}

class _TakeQuizScreenState extends State<TakeQuizScreen> {
  List<QueryDocumentSnapshot> _questions = [];
  final Map<String, int> _userAnswers = {}; // Key: Question ID, Value: Selected Option Index
  bool _isLoading = true;
  int _currentPage = 0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  Future<void> _fetchQuestions() async {
    final snapshot = await widget.quizDoc.reference.collection('questions').get();
    setState(() {
      _questions = snapshot.docs;
      _isLoading = false;
    });
  }

  Future<void> _submitQuiz() async {
    int score = 0;
    for (var question in _questions) {
      final correctIndex = question.get('correctOptionIndex');
      if (_userAnswers[question.id] == correctIndex) {
        score++;
      }
    }

    // Save result to Firestore
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('results').add({
        'userId': user.uid,
        'userEmail': user.email,
        'quizId': widget.quizDoc.id,
        'quizTitle': widget.quizDoc.get('title'),
        'score': score,
        'totalQuestions': _questions.length,
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    // Navigate to result screen
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultScreen(
            score: score,
            totalQuestions: _questions.length,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.quizDoc.get('title')),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : PageView.builder(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(), // Disable swiping
              itemCount: _questions.length,
              onPageChanged: (page) {
                setState(() {
                  _currentPage = page;
                });
              },
              itemBuilder: (context, index) {
                final question = _questions[index];
                final options = List<String>.from(question.get('options'));
                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Question ${index + 1}/${_questions.length}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        question.get('questionText'),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 20),
                      ...List.generate(options.length, (optionIndex) {
                        return Card(
                          color: _userAnswers[question.id] == optionIndex
                              ? Colors.blue.withOpacity(0.3)
                              : null,
                          child: ListTile(
                            title: Text(options[optionIndex]),
                            onTap: () {
                              setState(() {
                                _userAnswers[question.id] = optionIndex;
                              });
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ElevatedButton(
          onPressed: () {
            if (_currentPage < _questions.length - 1) {
              _pageController.nextPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeIn,
              );
            } else {
              // Last question, submit
              _submitQuiz();
            }
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: Text(
            _currentPage < _questions.length - 1 ? 'Next' : 'Submit',
            style: const TextStyle(fontSize: 18),
          ),
        ),
      ),
    );
  }
}