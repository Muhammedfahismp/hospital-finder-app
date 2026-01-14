import 'package:flutter/material.dart';
import 'package:hospital_finding/view/pages/appointment_screen.dart';
import 'package:hospital_finding/view/pages/homescreen.dart';
import 'package:hospital_finding/view/pages/map_screen.dart';
import 'package:hospital_finding/view/pages/medical_history_screen.dart';
import 'package:hospital_finding/view/pages/profile_screen.dart';
import 'package:hospital_finding/view/pages/symptoms_checker_screen.dart';

class Bottombar extends StatefulWidget {
  const Bottombar({super.key});

  @override
  State<Bottombar> createState() => _BottombarState();
}

class _BottombarState extends State<Bottombar> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    // Add your pages here
    HomeScreen(),
    MapScreen(),
    AppointmentScreen(),
    MedicalHistoryScreen(),
    SymptomsCheckerScreen(),
    ProfileScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: 'Map',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Appointments',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
         
          BottomNavigationBarItem(
            icon: Icon(Icons.smart_toy_outlined),
            label: 'AI_Bot',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.deepPurple,
        onTap: _onItemTapped,
      ),

    );
  }
}