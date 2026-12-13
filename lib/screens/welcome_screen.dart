import 'package:flutter/material.dart';
import '../app_style.dart';
import 'role_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Widget ring(double size, Color color, Widget child) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
      ),
      child: Center(child: child),
    );
  }

  Widget logo() {
    return SizedBox(
      width: 116,
      height: 116,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 6)),
                ],
              ),
              child: const Icon(Icons.live_tv, size: 58, color: kOrange),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: kDarkText,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget feature(IconData icon, String label) {
    return Column(
      children: [
        CircleAvatar(
          backgroundColor: kSoftOrange,
          child: Icon(icon, color: kOrange),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: kDarkText)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: kOrange,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(60),
                  bottomRight: Radius.circular(60),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ring(210, Colors.white24, ring(160, Colors.white38, logo())),
                  const SizedBox(height: 20),
                  const Text(
                    'StaffSync',
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Shifts · Day-offs · Tasks · Reports',
                    style: TextStyle(fontSize: 14, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'The staff scheduling app for TV and media teams.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: kDarkText),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      feature(Icons.calendar_month, 'Schedule'),
                      feature(Icons.task_alt, 'Tasks'),
                      feature(Icons.description, 'Reports'),
                    ],
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const RoleScreen()),
                        );
                      },
                      child: const Text('Get Started', style: TextStyle(fontSize: 18)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
