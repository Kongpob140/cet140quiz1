import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

// A simple data model for a question
class Question {
  String questionText;
  List<String> options;
  int correctOptionIndex;

  Question({
    required this.questionText,
    required this.options,
    required this.correctOptionIndex,
  });

  Map<String, dynamic> toMap() {
    return {
      'questionText': questionText,
      'options': options,
      'correctOptionIndex': correctOptionIndex,
    };
  }
}

class AddEditQuizScreen extends StatefulWidget {
  final DocumentSnapshot? quizDoc; // If null, it's a new quiz

  const AddEditQuizScreen({super.key, this.quizDoc});

  @override
  State<AddEditQuizScreen> createState() => _AddEditQuizScreenState();
}

class _AddEditQuizScreenState extends State<AddEditQuizScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _durationController = TextEditingController();
  List<Question> _questions = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.quizDoc != null) {
      // If editing, populate the fields
      var data = widget.quizDoc!.data() as Map<String, dynamic>;
      _titleController.text = data['title'] ?? '';
      _descriptionController.text = data['description'] ?? '';
      _durationController.text = (data['durationMinutes'] ?? 0).toString();
      _fetchQuestions();
    }
  }

  Future<void> _fetchQuestions() async {
    setState(() => _isLoading = true);
    var questionSnapshot =
        await widget.quizDoc!.reference.collection('questions').get();
    setState(() {
      _questions = questionSnapshot.docs.map((doc) {
        var data = doc.data();
        return Question(
          questionText: data['questionText'],
          options: List<String>.from(data['options']),
          correctOptionIndex: data['correctOptionIndex'],
        );
      }).toList();
      _isLoading = false;
    });
  }

  void _addOrEditQuestion({Question? question, int? index}) {
    final questionTextCtrl =
        TextEditingController(text: question?.questionText ?? '');

    // --- Start of Fix ---
    // This is the corrected code block for creating option controllers safely.
    final optionCtrls = List.generate(4, (i) {
      String initialText = ''; // 1. Set a default empty string.
      // 2. Check if 'question' is not null AND if it has an option at index 'i'.
      if (question != null && question.options.length > i) {
        initialText = question.options[i]; // 3. If it does, use that option's text.
      }
      return TextEditingController(text: initialText);
    });
    // --- End of Fix ---

    int correctOption = question?.correctOptionIndex ?? 0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(question == null ? 'Add Question' : 'Edit Question'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                        controller: questionTextCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Question')),
                    const SizedBox(height: 10),
                    ...List.generate(4, (i) {
                      return Row(
                        children: [
                          Radio<int>(
                            value: i,
                            groupValue: correctOption,
                            onChanged: (value) =>
                                setDialogState(() => correctOption = value!),
                          ),
                          Expanded(
                              child: TextField(
                                  controller: optionCtrls[i],
                                  decoration: InputDecoration(
                                      labelText: 'Option ${i + 1}'))),
                        ],
                      );
                    }),
                  ],
                ),
              ),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () {
                    final newQuestion = Question(
                      questionText: questionTextCtrl.text,
                      options: optionCtrls.map((ctrl) => ctrl.text).toList(),
                      correctOptionIndex: correctOption,
                    );
                    setState(() {
                      if (index != null) {
                        _questions[index] = newQuestion;
                      } else {
                        _questions.add(newQuestion);
                      }
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _saveQuiz() async {
    if (!_formKey.currentState!.validate() || _questions.isEmpty) {
      Fluttertoast.showToast(
          msg: "Please fill all fields and add at least one question.");
      return;
    }

    setState(() => _isLoading = true);
    final collection = FirebaseFirestore.instance.collection('quizzes');

    try {
      final quizData = {
        'title': _titleController.text,
        'description': _descriptionController.text,
        'durationMinutes': int.tryParse(_durationController.text) ?? 0,
        'questionCount': _questions.length,
      };

      DocumentReference quizRef;
      if (widget.quizDoc == null) {
        // Create new quiz
        quizRef = await collection.add(quizData);
      } else {
        // Update existing quiz
        quizRef = widget.quizDoc!.reference;
        await quizRef.update(quizData);
      }

      // Batch write questions
      WriteBatch batch = FirebaseFirestore.instance.batch();
      var questionsCollection = quizRef.collection('questions');

      // Optional: clear old questions before adding new ones
      var oldQuestions = await questionsCollection.get();
      for (var doc in oldQuestions.docs) {
        batch.delete(doc.reference);
      }

      // Add all current questions
      for (var question in _questions) {
        batch.set(questionsCollection.doc(), question.toMap());
      }

      await batch.commit();

      Fluttertoast.showToast(msg: "Quiz saved successfully!");
      if (mounted) Navigator.pop(context);
    } catch (e) {
      Fluttertoast.showToast(msg: "Error saving quiz: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.quizDoc == null ? 'Add Quiz' : 'Edit Quiz'),
        actions: [
          IconButton(icon: const Icon(Icons.save), onPressed: _saveQuiz)
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                          labelText: 'Title', border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder()),
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _durationController,
                      decoration: const InputDecoration(
                          labelText: 'Duration (minutes)',
                          border: OutlineInputBorder()),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Questions',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        IconButton(
                            icon: const Icon(Icons.add_circle),
                            onPressed: () => _addOrEditQuestion()),
                      ],
                    ),
                    const Divider(),
                    _questions.isEmpty
                        ? const Center(child: Text('No questions added yet.'))
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _questions.length,
                            itemBuilder: (context, index) {
                              return Card(
                                child: ListTile(
                                  title: Text(_questions[index].questionText),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit,
                                            color: Colors.blue),
                                        onPressed: () => _addOrEditQuestion(
                                            question: _questions[index],
                                            index: index),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete,
                                            color: Colors.red),
                                        onPressed: () => setState(
                                            () => _questions.removeAt(index)),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
            ),
    );
  }
}