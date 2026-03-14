import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/signup_screen.dart';
import 'package:viora/screens/uploadFile_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/forget_password.dart';
import 'package:viora/theme/theme.dart';
import 'homePage_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? username;
  final String? password;

  const LoginScreen({super.key, this.username, this.password});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FlutterTts tts = FlutterTts();
  final _formLoginKey = GlobalKey<FormState>();

  late TextEditingController usernameController;
  late TextEditingController passwordController;

  late stt.SpeechToText _speech;
  bool _isListening = false;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  bool _autoNavigated = false;
  bool _isPasswordHidden = true;

  @override
  void initState() {
    super.initState();

    usernameController = TextEditingController(text: widget.username ?? '');
    passwordController = TextEditingController(text: widget.password ?? '');

    _speech = stt.SpeechToText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await tts.speak(
       /* "Login page. "
            "Tap a field to start speaking. "
            "Long press anywhere to stop recording. "
            "Triple tap to return to welcome page.",

        */
        "Login page. "
            "You can type or tap a field to speak. "
            "Long press anywhere to stop recording. "
            "Triple tap to return to welcome page. "
            "Once username and password are entered, login will happen automatically.",
      );
    });
  }

  @override
  void dispose() {
    tts.stop();
    _speech.stop();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  // 🎤 Start listening
  Future<void> _listenToField(
      TextEditingController controller, String fieldName) async {
    if (_isListening) return;

    bool available = await _speech.initialize();
    if (!available) {
      await tts.speak("Speech recognition not available");
      return;
    }

    setState(() => _isListening = true);
    await tts.speak("$fieldName field. Speak now.");

    _speech.listen(
      listenMode: stt.ListenMode.dictation,
      onResult: (result) {
        setState(() {
          controller.text = result.recognizedWords;
        });
        _checkAutoNavigate();
      },
    );
  }

  // ⛔ Stop listening
  Future<void> _stopListening() async {
    if (!_isListening) return;
    await _speech.stop();
    setState(() => _isListening = false);
    await tts.speak("Input recorded");
  }

  // ✅ Auto navigation after both fields filled
  void _checkAutoNavigate() {
    if (_autoNavigated) return;

    if (usernameController.text.isNotEmpty &&
        passwordController.text.isNotEmpty) {
      _autoNavigated = true;

      Future.delayed(const Duration(milliseconds: 600), () async {
        await tts.speak("All information received. Logging in.");

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const HomeScreen(),
          ),
        );
      });
    }
  }

  // 👆 Triple tap → Welcome
  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _goToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _goToWelcome() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (_) => false,
    );
  }

  void _goToSignUp() {
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignUpScreen()),
          (_) => false,
    );
  }

  void _goToForgotPassword() {
    tts.stop();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  // 🎙️ Voice-controlled text field
  Widget voiceTextField({
    required String label,
    required TextEditingController controller,
    bool isPasswordField = false,
    //bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3), width: 1.5),
      ),

      child: TextFormField(
        controller: controller,
        //obscureText: obscure,
        readOnly: false,
        obscureText: isPasswordField ? _isPasswordHidden : false,

        style: const TextStyle(color: Colors.black),

        onTap: () async {
          await _listenToField(controller, label);
        },

        onChanged: (value) {
          _checkAutoNavigate();
        },

        validator: (value) => value == null || value.isEmpty
            ? '${getLang(context, "please_enter")} $label'
            : null,

        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          hintText: '${getLang(context, "enter")} $label',
          hintStyle: const TextStyle(color: Colors.black),

        /*  suffixIcon: Icon(
            _isListening ? Icons.mic : Icons.mic_none,
            color: Colors.black,
          ),
         */

          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [

              // 👁 Password eye toggle
              if (isPasswordField)
                IconButton(
                  icon: Icon(
                    _isPasswordHidden
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: Colors.black,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordHidden = !_isPasswordHidden;
                    });
                  },
                ),

              // 🎤 Mic icon
              Icon(
                _isListening ? Icons.mic : Icons.mic_none,
                color: Colors.black,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _stopListening,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formLoginKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    getLang(context, "login"),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 40),

                  voiceTextField(
                    label: getLang(context, "username"),
                    controller: usernameController,
                  ),
                  const SizedBox(height: 25),

                  voiceTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    isPasswordField: true,
                    //obscure: true,
                  ),
                  const SizedBox(height: 10),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _goToForgotPassword,
                      child: Text(
                        getLang(context, "forgot_password"),
                        style: const TextStyle(color: Colors.black),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        if (_formLoginKey.currentState?.validate() ?? false) {
                          tts.stop();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const HomeScreen(),
                            ),
                          );
                        }
                      },
                      child: Text(
                        getLang(context, "login"),
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/signup_screen.dart';
import 'package:viora/screens/uploadFile_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/forget_password.dart';
import 'package:viora/theme/theme.dart';

import 'homePage_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? username;
  final String? password;

  const LoginScreen({super.key, this.username, this.password});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FlutterTts tts = FlutterTts();
  final _formLoginKey = GlobalKey<FormState>();

  late TextEditingController usernameController;
  late TextEditingController passwordController;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();
    usernameController = TextEditingController(text: widget.username ?? '');
    passwordController = TextEditingController(text: widget.password ?? '');

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 300));
      _speakInstructions();
      _startReminder();
    });
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    tts.stop();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _speakInstructions() async {
    await tts.speak(
        "You are now in the login page. "
            "Triple tap to go back to the welcome page, "
            "long press to go to signup page. "
            "Swipe up to recover your password."
    );
  }

  void _startReminder() {
    reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _speakInstructions();
    });
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToSignUp() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignUpScreen()),
          (route) => false,
    );
  }

  void _navigateToForgotPassword() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  // Transparent text field
  Widget transparentTextField({
    required String label,
    required TextEditingController controller,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.black),
        validator: (value) =>
        value == null || value.isEmpty ? '${getLang(context, "please_enter")} $label' : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          hintText: '${getLang(context, "enter")} $label',
          hintStyle: const TextStyle(color: Colors.black),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _navigateToSignUp,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  getLang(context, "login"),
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 40),

                transparentTextField(
                    label: getLang(context, "username"), controller: usernameController),
                const SizedBox(height: 25),

                transparentTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    obscure: true),
                const SizedBox(height: 10),

                /// ---- FORGOT PASSWORD BUTTON ----
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _navigateToForgotPassword,
                    child:  Text(
                      getLang(context, "forgot_password"),
                      style: TextStyle(color: Colors.black),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () {
                      tts.stop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HomeScreen(),
                        ),
                      );
                      if (_formLoginKey.currentState?.validate() ?? false) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(
                              getLang(context, "logging_in")
                          )),
                        );
                      }
                    },
                    child:  Text(
                      getLang(context, "login"),
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

 */





/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/components/applocal.dart';
import 'package:viora/screens/signup_screen.dart';
import 'package:viora/screens/uploadFile_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/forget_password.dart';
import 'package:viora/theme/theme.dart';

import 'homePage_screen.dart';

class LoginScreen extends StatefulWidget {
  final String? username;
  final String? password;

  const LoginScreen({super.key, this.username, this.password});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FlutterTts tts = FlutterTts();
  final _formLoginKey = GlobalKey<FormState>();

  late TextEditingController usernameController;
  late TextEditingController passwordController;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();
    usernameController = TextEditingController(text: widget.username ?? '');
    passwordController = TextEditingController(text: widget.password ?? '');

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 300));
      _speakInstructions();
      _startReminder();
    });
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    tts.stop();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _speakInstructions() async {
    await tts.speak(
        "You are now in the login page. "
            "Triple tap to go back to the welcome page, "
            "long press to go to signup page. "
            "Swipe up to recover your password."
    );
  }

  void _startReminder() {
    reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _speakInstructions();
    });
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToSignUp() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignUpScreen()),
          (route) => false,
    );
  }

  void _navigateToForgotPassword() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  // Transparent text field
  Widget transparentTextField({
    required String label,
    required TextEditingController controller,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.black),
        validator: (value) =>
        value == null || value.isEmpty ? '${getLang(context, "please_enter")} $label' : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.black),
          border: InputBorder.none,
          hintText: '${getLang(context, "enter")} $label',
          hintStyle: const TextStyle(color: Colors.black),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _navigateToSignUp,
      behavior: HitTestBehavior.opaque,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  getLang(context, "login"),
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 40),

                transparentTextField(
                    label: getLang(context, "username"), controller: usernameController),
                const SizedBox(height: 25),

                transparentTextField(
                    label: getLang(context, "password"),
                    controller: passwordController,
                    obscure: true),
                const SizedBox(height: 10),

                /// ---- FORGOT PASSWORD BUTTON ----
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _navigateToForgotPassword,
                    child:  Text(
                      getLang(context, "forgot_password"),
                      style: TextStyle(color: Colors.black),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () {
                      tts.stop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HomeScreen(),
                        ),
                      );
                      if (_formLoginKey.currentState?.validate() ?? false) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(
                              getLang(context, "logging_in")
                          )),
                        );
                      }
                    },
                    child:  Text(
                      getLang(context, "login"),
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                        ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

 */



//Without ar-en version
/*import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/screens/signup_screen.dart';
import 'package:viora/screens/uploadFile_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/forget_password.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/widgets/custom_scaffold.dart';

class LoginScreen extends StatefulWidget {
  final String? username;
  final String? password;

  const LoginScreen({super.key, this.username, this.password});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FlutterTts tts = FlutterTts();
  final _formLoginKey = GlobalKey<FormState>();

  late TextEditingController usernameController;
  late TextEditingController passwordController;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();
    usernameController = TextEditingController(text: widget.username ?? '');
    passwordController = TextEditingController(text: widget.password ?? '');

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 300));
      _speakInstructions();
      _startReminder();
    });
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    tts.stop();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _speakInstructions() async {
    await tts.speak(
        "You are now in the login page. "
            "Triple tap to go back to the welcome page, "
            "long press to go to signup page. "
            "Swipe up to recover your password."
    );
  }

  void _startReminder() {
    reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _speakInstructions();
    });
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToSignUp() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignUpScreen()),
          (route) => false,
    );
  }

  void _navigateToForgotPassword() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  // Transparent text field
  Widget transparentTextField({
    required String label,
    required TextEditingController controller,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        validator: (value) =>
        value == null || value.isEmpty ? 'Please enter $label' : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          border: InputBorder.none,
          hintText: 'Enter $label',
          hintStyle: const TextStyle(color: Colors.white54),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _navigateToSignUp,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Login",
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 40),

                transparentTextField(
                    label: "Username", controller: usernameController),
                const SizedBox(height: 25),

                transparentTextField(
                    label: "Password",
                    controller: passwordController,
                    obscure: true),
                const SizedBox(height: 10),

                /// ---- FORGOT PASSWORD BUTTON ----
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _navigateToForgotPassword,
                    child: const Text(
                      "Forgot Password?",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      tts.stop();
                      Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const UploadfileScreen(),
                      ),
                    );
                      if (_formLoginKey.currentState?.validate() ?? false) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Logging in...')),
                        );
                      }
                    },
                    child: const Text("Login", style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

 */

/*without forget password
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:viora/screens/signup_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/screens/forget_password.dart';
import 'package:viora/screens/uploadFile_screen.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/widgets/custom_scaffold.dart';

class LoginScreen extends StatefulWidget {
  final String? username;
  final String? password;

  const LoginScreen({super.key, this.username, this.password});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FlutterTts tts = FlutterTts();
  final _formLoginKey = GlobalKey<FormState>();

  late TextEditingController usernameController;
  late TextEditingController passwordController;

  int tapCount = 0;
  DateTime lastTapTime = DateTime.now();
  Timer? reminderTimer;

  @override
  void initState() {
    super.initState();
    usernameController = TextEditingController(text: widget.username ?? '');
    passwordController = TextEditingController(text: widget.password ?? '');

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 300));
      _speakInstructions();
      _startReminder();
    });
  }

  @override
  void dispose() {
    reminderTimer?.cancel();
    tts.stop();
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _speakInstructions() async {
    await tts.speak(
        "You are now in the login page. "
            "Triple tap to go back to the welcome page, "
            "long press to go to signup page. "
            "Swipe up to recover your password."
    );
  }

  void _startReminder() {
    reminderTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _speakInstructions();
    });
  }

  void handleTap() {
    DateTime now = DateTime.now();
    if (now.difference(lastTapTime) < const Duration(milliseconds: 350)) {
      tapCount++;
      if (tapCount == 3) {
        tapCount = 0;
        _navigateToWelcome();
      }
    } else {
      tapCount = 1;
    }
    lastTapTime = now;
  }

  void _navigateToWelcome() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
    );
  }

  void _navigateToSignUp() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignUpScreen()),
          (route) => false,
    );
  }

  void _navigateToForgotPassword() {
    reminderTimer?.cancel();
    tts.stop();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
  }

  // Transparent text field
  Widget transparentTextField({
    required String label,
    required TextEditingController controller,
    bool obscure = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white),
        validator: (value) =>
        value == null || value.isEmpty ? 'Please enter $label' : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          border: InputBorder.none,
          hintText: 'Enter $label',
          hintStyle: const TextStyle(color: Colors.white54),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: handleTap,
      onLongPress: _navigateToSignUp,
      behavior: HitTestBehavior.opaque,
      child: CustomScaffold(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
          child: SingleChildScrollView(
            child: Form(
              key: _formLoginKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Login",
                   style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 40),

                transparentTextField(
                    label: "Username", controller: usernameController),
                const SizedBox(height: 25),

                transparentTextField(
                    label: "Password",
                    controller: passwordController,
                    obscure: true),
                const SizedBox(height: 10),

                /// ---- FORGOT PASSWORD BUTTON ----
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _navigateToForgotPassword,
                    child: const Text(
                      "Forgot Password?",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_formLoginKey.currentState?.validate() ?? false) {
                        //navigate to uploadFile_screen
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const UploadfileScreen(),
                            ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Logging in...')),
                        );
                      }
                    },
                    child: const Text("Login", style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}*/
