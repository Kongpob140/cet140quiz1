import 'package:cet140quiz/widgets/app_bar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  // Helper function to build the colored score indicator
  Widget _buildScoreIndicator(Map<String, dynamic> data) {
    final int score = data['score'] ?? 0;
    // Avoid division by zero if totalQuestions is missing or zero
    final int total = data['totalQuestions'] != null && data['totalQuestions'] > 0
        ? data['totalQuestions']
        : 1;
    final double percentage = score / total;

    Color scoreColor = Colors.redAccent;
    if (percentage >= 0.8) {
      scoreColor = Colors.green;
    } else if (percentage >= 0.5) {
      scoreColor = Colors.orangeAccent;
    }

    return Container(
      width: 80,
      decoration: BoxDecoration(
        color: scoreColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          bottomLeft: Radius.circular(12),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$score',
            style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white),
          ),
          Container(
            height: 1,
            width: 40,
            color: Colors.white.withOpacity(0.5),
            margin: const EdgeInsets.symmetric(vertical: 2),
          ),
          Text(
            '$total',
            style: const TextStyle(fontSize: 16, color: Colors.white),
          ),
        ],
      ),
    );
  }

  // Helper function to build a row of details with an icon
  Widget _buildDetailRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: const CetAppBar(title: 'Statistics'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const Padding(
            padding: EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
            child: Text(
              'Scoreboard',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333)),
            ),
          ),
          // List of results
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('results')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No results found.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var result = snapshot.data!.docs[index];
                    var data = result.data() as Map<String, dynamic>;

                    String formattedDate = 'Date not available';
                    if (data['timestamp'] != null) {
                      Timestamp ts = data['timestamp'];
                      formattedDate = DateFormat('yyyy-MM-dd – HH:mm').format(ts.toDate());
                    }

                    return Card(
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      shadowColor: Colors.grey.withOpacity(0.2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Left side: Colored Score Indicator
                            _buildScoreIndicator(data),
                            // Right side: Details
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      data['quizTitle'] ?? 'Unknown Quiz',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    _buildDetailRow(
                                      Icons.person_outline,
                                      data['userEmail'] ?? 'Unknown User',
                                    ),
                                    const SizedBox(height: 4),
                                    _buildDetailRow(
                                      Icons.calendar_today_outlined,
                                      formattedDate,
                                    ),
                                  ],
                                ),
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
          ),
        ],
      ),
    );
  }
}