import 'package:flutter/material.dart';
import 'package:hospital_finding_app/pages/appointment_screen.dart';
import 'package:hospital_finding_app/pages/home_screen.dart';
import 'package:hospital_finding_app/pages/medical_history_screen.dart';
import 'package:hospital_finding_app/pages/profile_screen.dart';
import 'package:hospital_finding_app/pages/symptom_checker_screen.dart';

class Bottombar extends StatefulWidget {
  const Bottombar({super.key});

  @override
  State<Bottombar> createState() => _BottombarState();
}

class _BottombarState extends State<Bottombar> {
  int _selectedIndex = 0;
  final List<Widget> _pages = [
    HomeScreen(),
    MedicalHistoryScreen(),
    AppointmentScreen(),
    SymptomCheckerScreen(),
    ProfileScreen(),
  ];
  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
       body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(

        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map),backgroundColor: Colors.blue, label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.folder_shared), label: "Records"),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: "Appointments"),
          BottomNavigationBarItem(icon: Icon(Icons.smart_toy), label: "AI Bot"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}