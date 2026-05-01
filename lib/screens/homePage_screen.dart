import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FlutterTts tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    tts.setLanguage("en-US");
    tts.setSpeechRate(0.45);
  }

  Future<void> speak(String text) async {
    await tts.stop();
    await tts.speak(text);
  }

  /// ✅ Fixed accessible button
  Widget accessibleButton({
    required String imagePath,
    required String label,
    VoidCallback? onTap,
  }) {
    return Semantics(
      label: label,
      hint: "Double tap to open $label",
      button: true,
      child: Focus(
        onFocusChange: (hasFocus) {
          if (hasFocus) {
            speak(label); // 🔊 speak on focus (TalkBack)
          }
        },
        child: InkWell(
          onTap: () {
            speak(label); // 🔊 speak on tap
            if (onTap != null) {
              onTap();
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                imagePath,
                width: 70,
                height: 70,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Home Page",
          style: TextStyle(color: Colors.black),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            /// Row 1
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                accessibleButton(
                  imagePath: "assets/images/File.jpg",
                  label: "File",
                  onTap: () {
                    Navigator.pushNamed(context, '/upload_file');
                  },
                ),
                accessibleButton(
                  imagePath: "assets/images/Summary.jpeg",
                  label: "Summary",
                  onTap: () {
                    Navigator.pushNamed(context, '/upload_file');
                  },
                ),
              ],
            ),

            /// Row 2
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                accessibleButton(
                  imagePath: "assets/images/ask.png",
                  label: "Ask Teacher",
                  onTap: () {},
                ),
                accessibleButton(
                  imagePath: "assets/images/Q&A.jpg",
                  label: "Q and A",
                  onTap: () {
                    Navigator.pushNamed(context, '/upload_file');
                  },
                ),
              ],
            ),

            /// Row 3 (Focus + Logout)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                accessibleButton(
                  imagePath: "assets/images/Focus.jpg",
                  label: "Focus",
                  onTap: () {},
                ),
                accessibleButton(
                  imagePath: "assets/images/logout.png",
                  label: "Log out",
                  onTap: () {
                    Navigator.pushReplacementNamed(context, '/welcome');
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}



//without logout
/*import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FlutterTts tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    tts.setLanguage("en-US");
    tts.setSpeechRate(0.45);

    // Announce home page when entering
    WidgetsBinding.instance.addPostFrameCallback((_) {
      speak("You are now at the home page");
    });
  }

  // Speak the provided text
  void speak(String text) async {
    await tts.stop(); // stop previous speech if any
    await tts.speak(text);
  }

  // Accessible button widget
  Widget accessibleButton({
    required String imagePath,
    required String label,
    required VoidCallback onTap,
  }) {
    return Semantics(
      label: "$label button",
      hint: "Double tap to activate",
      button: true,
      child: GestureDetector(
        onTapDown: (_) {
          // Speak button name when touched
          speak(label);
        },
        onTap: onTap, // Navigate on tap
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              imagePath,
              width: 70,
              height: 70,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 70, bottom: 30),
              child: Text(
                getLang(context, "home_page"),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  /// Row 1
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      accessibleButton(
                        imagePath: "assets/images/File.jpg",
                        label: getLang(context, "file"),
                        onTap: () {
                          Navigator.pushNamed(context, '/upload_file');
                        },
                      ),
                      accessibleButton(
                        imagePath: "assets/images/Summary.jpg",
                        label: getLang(context, "summary"),
                        onTap: () {
                          Navigator.pushNamed(context, '/upload_file');
                        },
                      ),
                    ],
                  ),

                  /// Row 2
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      accessibleButton(
                        imagePath: "assets/images/ask.png",
                        label: getLang(context, "ask_teacher"),
                        onTap: () {
                          Navigator.pushNamed(context, '/ask_teacher');
                        },
                      ),
                      accessibleButton(
                        imagePath: "assets/images/Q&A.jpg",
                        label: getLang(context, "q&a"),
                        onTap: () {
                          Navigator.pushNamed(context, '/upload_file');
                        },
                      ),
                    ],
                  ),

                  /// Focus Button
                  accessibleButton(
                    imagePath: "assets/images/Focus.jpg",
                    label: getLang(context, "focus"),
                    onTap: () {
                      Navigator.pushNamed(context, '/focus');
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
 */

/*import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FlutterTts tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    tts.setLanguage("en-US");
    tts.setSpeechRate(0.45);
  }

  // Speak the provided text
  void speak(String text) async {
    await tts.stop(); // stop previous speech if any
    await tts.speak(text);
  }

  // Accessible button widget
  Widget accessibleButton({
    required String imagePath,
    required String label,
    required VoidCallback onTap,
  }) {
    return Semantics(
      label: "$label button",
      hint: "Double tap to activate",
      button: true,
      child: GestureDetector(
        onTapDown: (_) {
          // Speak button name when touched
          speak(label);
        },
        onTap: onTap, // Navigate on tap
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              imagePath,
              width: 70,
              height: 70,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 70, bottom: 30),
              child: Text(
                "Home Page",
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  /// Row 1
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      accessibleButton(
                        imagePath: "assets/images/File.jpg",
                        label: "File",
                        onTap: () {
                          Navigator.pushNamed(context, '/upload_file');
                        },
                      ),
                      accessibleButton(
                        imagePath: "assets/images/Summary.jpg",
                        label: "Summary",
                        onTap: () {
                          Navigator.pushNamed(context, '/upload_file'); // Same as File
                        },
                      ),
                    ],
                  ),

                  /// Row 2
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      accessibleButton(
                        imagePath: "assets/images/ask.png",
                        label: "Ask Teacher",
                        onTap: () {
                          Navigator.pushNamed(context, '/ask_teacher');
                        },
                      ),
                      accessibleButton(
                        imagePath: "assets/images/Q&A.jpg",
                        label: "Q and A",
                        onTap: () {
                          Navigator.pushNamed(context, '/upload_file'); // Same as File
                        },
                      ),
                    ],
                  ),

                  /// Focus Button
                  accessibleButton(
                    imagePath: "assets/images/Focus.jpg",
                    label: "Focus",
                    onTap: () {
                      Navigator.pushNamed(context, '/focus');
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

 */



/*import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FlutterTts tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    tts.setLanguage("en-US");
    tts.setSpeechRate(0.45);
  }

  void speak(String text) async {
    await tts.stop();
    await tts.speak("You are now at the home page");
  }

  Widget accessibleButton({
    required String imagePath,
    required String label,
    VoidCallback? onTap,
  }) {
    return Semantics(
      label: "$label button",
      hint: "Double tap to activate",
      button: true,
      child: GestureDetector(
        onTapDown: (_) => speak("$label button"),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              imagePath,
              width: 70,
              height: 70,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top:70, bottom: 30),
              child: Text(
                "Home Page",
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            Expanded(child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [

            /// Row 1
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                accessibleButton(
                  imagePath: "assets/images/File.jpg",
                  label: "File",
                  onTap: () {
                    Navigator.pushNamed(context, '/upload_file');
                  },
                ),
                accessibleButton(
                  imagePath: "assets/images/Summary.jpg",
                  label: "Summary",
                  onTap: () {
                    Navigator.pushNamed(context, '/upload_file');
                  },
                ),
              ],
            ),

            /// Row 2
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                accessibleButton(
                  imagePath: "assets/images/ask.png",
                  label: "Ask Teacher",
                  onTap: null, // button only for now
                ),
                accessibleButton(
                  imagePath: "assets/images/Q&A.jpg",
                  label: "Q and A",
                  onTap: () {
                    Navigator.pushNamed(context, '/upload_file');
                  },
                ),
              ],
            ),

            /// Focus Button
            accessibleButton(
              imagePath: "assets/images/Focus.jpg",
              label: "Focus",
              onTap: null, // button only
            ),
          ],
        ),
      ),
      ],
    ),
      ),
    );
  }
}

 */

