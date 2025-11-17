import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AddTaskPage extends StatelessWidget {
  final taskController = TextEditingController();


  Future<void> uploadTaskas() async {
    try {
      final data= await FirebaseFirestore.instance.collection("tasks").add({
        "Title": taskController.text.trim(),
        "Creator":FirebaseAuth.instance.currentUser!.uid,
        "completed": false,
      });
      print(data.id);
    }
    catch (e) {
      print(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Add New Task')),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: taskController,
              decoration: InputDecoration(labelText: 'Task Title'),
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async{
                await uploadTaskas();
                Navigator.pop(context);
              },
              child: Text('Save Task'),
            ),
          ],
        ),
      ),
    );
  }
}
