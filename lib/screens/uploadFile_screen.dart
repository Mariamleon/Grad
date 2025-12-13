import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:open_file/open_file.dart';
import 'package:viora/components/applocal.dart';

class UploadfileScreen extends StatefulWidget {
  const UploadfileScreen({super.key});

  @override
  State<UploadfileScreen> createState() => _UploadfileScreenState();
}

class _UploadfileScreenState extends State<UploadfileScreen> {
  final FlutterTts tts = FlutterTts();
  List<PlatformFile> pickedFiles = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 300));
      _speakPageInstructions();
    });
  }

  @override
  void dispose() {
    tts.stop(); // stop talking when leaving page
    super.dispose();
  }

  Future<void> _speakPageInstructions() async {
    await tts.speak(
        getLang(context, "file_upload_page")
    );
  }

  // pick files (same as button)
  void pickFiles() async {
    try {
      setState(() => isLoading = true);

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'txt', 'docx'],
      );

      if (result != null) {
        pickedFiles = result.files;
        setState(() {});
      }

      setState(() => isLoading = false);
    } catch (e) {
      print(e);
      setState(() => isLoading = false);
    }
  }

  void openFile(PlatformFile file) {
    if (file.path != null) {
      OpenFile.open(file.path!);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Cannot open this file")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: pickFiles, // 👈 long press anywhere uploads
      behavior: HitTestBehavior.opaque,

      child: Scaffold(
        body: Stack(
          children: [
            // background image
            SizedBox.expand(
              child: Image.asset(
                "assets/images/background.png",
                fit: BoxFit.cover,
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 120),
                   Text(
                    getLang(context, 'file_upload'),
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 250),

                  // show uploaded files
                  if (pickedFiles.isNotEmpty)
                    Column(
                      children: pickedFiles.map((file) {
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.insert_drive_file),
                            title: Text(file.name),
                            subtitle: Text(
                                "Size: ${(file.size / 1024).toStringAsFixed(2)} KB"),
                            trailing: IconButton(
                              icon: const Icon(Icons.open_in_new),
                              onPressed: () => openFile(file),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                  const SizedBox(height: 20),

                  // upload button (still available)
                  isLoading
                      ? const CircularProgressIndicator()
                      : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: pickFiles, // same function
                      child:  Text(
                        getLang(context, "upload_file")
                      ),
                    ),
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


/*without tts
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:viora/screens/login_screen.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';


class UploadfileScreen extends StatefulWidget{
  const UploadfileScreen({super.key});

  @override
  State<UploadfileScreen> createState() => _UploadfileScreen();
}

class _UploadfileScreen extends State<UploadfileScreen>{
  List<PlatformFile> pickedFiles = [];
  bool isLoading = false;
  PlatformFile? selectedFile; // file to display content
  String? txtContent; // text content for txt files

  void pickFiles() async {
    try{
      setState(() {
        isLoading= true;
      });

      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'txt', 'docx'],
      );

      if(result != null) {
        pickedFiles = result.files;
        setState(() {});
      }

      setState(() {
        isLoading= false;
      });
    }catch(e){
      print(e);
      setState(() {
        isLoading = false;
      });
    }
  }

  void openFile(PlatformFile file) {
    if (file.path != null){
      OpenFile.open(file.path!);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Cannot open this file")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SizedBox.expand(
            child: Image.asset(
              "assets/images/background.png",
               fit: BoxFit.cover,
          ),
      ),
      Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 120),
            const Text(
              "File Upload",
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 250),
            // Show uploaded files above button
            if (pickedFiles.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: pickedFiles.map((file) {
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.insert_drive_file),
                      title: Text(file.name),
                      subtitle: Text(
                          "Size: ${(file.size / 1024).toStringAsFixed(2)} KB"),
                      trailing: IconButton(
                        icon: const Icon(Icons.open_in_new),
                        onPressed: () => openFile(file),
                      ),
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 20),

            // Upload button
            isLoading
                ? const CircularProgressIndicator()
                : SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: pickFiles,
                child: const Text("Upload File"),
              ),
            ),
          ],
        ),
      ),
    ],
      ),
    );
  }
}*/