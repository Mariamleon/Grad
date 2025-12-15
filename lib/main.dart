import 'package:flutter/material.dart';
import 'package:viora/screens/QandA_screen.dart';
import 'package:viora/screens/originalFile_screen.dart';
import 'package:viora/screens/summarizedFile_screen.dart';
import 'package:viora/screens/uploadFile_screen.dart';
import 'package:viora/screens/welcome_screen.dart';
import 'package:viora/theme/theme.dart';
import 'package:viora/components/applocal.dart';
import 'package:flutter_localizations/flutter_localizations.dart';


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Viora App',
      theme: lightMode,
      initialRoute: '/',
      routes: {
        '/': (context) => const WelcomeScreen(),
        '/upload_file': (context) => const UploadfileScreen(),
        '/original_file': (context) => const OriginalFileScreen(),
        '/summarized_file': (context) => const SummarizedFileScreen(),
        '/qa_file': (context) => const QandAScreen(),
      },

      localizationsDelegates: [
        AppLocale.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: [
        Locale("en", ""),
        Locale("ar", ""),
      ],
      localeResolutionCallback: (currentLang, supportLang){
        if (currentLang != null) {
          for (Locale locale in supportLang) {
            if (locale.languageCode == currentLang.languageCode) {
              return currentLang;
            }
          }
        }
        return supportLang.first;
      },
    );
  }
}
