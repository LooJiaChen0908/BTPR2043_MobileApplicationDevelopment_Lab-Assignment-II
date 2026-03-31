import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<List<String>> _getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('participation_history') ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Participation History")),
      body: FutureBuilder<List<String>>(
        future: _getHistory(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No history recorded yet."));
          }
          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              // Data format: "Fair Name|Points|Timestamp"
              List<String> parts = snapshot.data![index].split('|');
              return ListTile(
                leading: const Icon(Icons.event_available, color: Colors.green),
                title: Text(parts[0]), // Fair Name [cite: 33]
                subtitle: Text("Earned ${parts[1]} points on ${parts[2]}"), // Points & Timestamp [cite: 33, 34]
              );
            },
          );
        },
      ),
    );
  }
}