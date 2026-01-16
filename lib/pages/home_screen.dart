import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Find Hospitals")),


      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: "Search hospitals, doctors, services...",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: 5,
              itemBuilder: (context, index) {
                return Card(
                  margin: EdgeInsets.all(8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: Icon(Icons.local_hospital, color: Colors.blue),
                    title: Text("Hospital ${index + 1}"),
                    subtitle: Text("2.5 km • ★ 4.$index/5"),
                    trailing: ElevatedButton(
                      onPressed: () {},
                      child: Text("View"),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),

    );

  }
}


