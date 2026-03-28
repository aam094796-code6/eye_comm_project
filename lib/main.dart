import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'core_services.dart';
import 'sub_screens.dart';
import 'advanced_screens.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLanguage.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Eye Care Assistant',
      theme: ThemeData(
          textTheme: GoogleFonts.poppinsTextTheme(), useMaterial3: true),
      builder: (context, child) => EyeTrackerDots(child: child!),
      home: const LanguageSelectionPage(),
    );
  }
}

class LanguageSelectionPage extends StatefulWidget {
  const LanguageSelectionPage({super.key});
  @override
  State<LanguageSelectionPage> createState() => _LanguageSelectionPageState();
}

class _LanguageSelectionPageState extends State<LanguageSelectionPage> {
  String currentEye = "none";
  Timer? _timer;
  int countdown = 0;
  String stableEye = "none";
  DateTime? stableStartTime;
  bool isRequesting = false;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(
        const Duration(milliseconds: 800), (_) async => await _getPrediction());
  }

  Future<void> _getPrediction() async {
    if (isRequesting) return;
    isRequesting = true;
    try {
      final res = await http
          .get(Uri.parse("http://127.0.0.1:5000/predict"))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        String newEye = jsonDecode(res.body)["prediction"] ?? "none";
        setState(() {
          currentEye = newEye;
        });
        if (newEye != "none") {
          if (newEye == stableEye) {
            if (stableStartTime != null) {
              Duration diff = DateTime.now().difference(stableStartTime!);
              int newCountdown = 5 - diff.inSeconds;
              if (newCountdown != countdown)
                setState(() => countdown = newCountdown > 0 ? newCountdown : 0);
              if (diff.inSeconds >= 5) {
                _timer?.cancel();
                _selectLanguage(newEye);
              }
            }
          } else {
            setState(() {
              stableEye = newEye;
              stableStartTime = DateTime.now();
              countdown = 5;
            });
          }
        } else {
          setState(() {
            stableEye = "none";
            stableStartTime = null;
            countdown = 0;
          });
        }
      }
    } catch (e) {
    } finally {
      isRequesting = false;
    }
  }

  void _selectLanguage(String eye) async {
    if (eye == "closed" || eye == "right") {
      AppLanguage.current = eye == "closed" ? "en" : "ar";
      await VoiceService.setLanguage(eye == "closed" ? "en-US" : "ar");
      VoiceService.speak(
          eye == "closed" ? "English Selected" : "تم اختيار اللغة العربية");
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const MainScreen()));
    } else {
      _startPolling();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: [Colors.blue.shade800, Colors.purple.shade800])),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 20),
              CameraStatusWidget(
                  currentEye: currentEye,
                  countdown: countdown,
                  color: Colors.white),
              const Spacer(),
              Text("Eye Care Assistant",
                  style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              const SizedBox(height: 30),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _buildLangCard("English", "Close 😌", Colors.blue),
                const SizedBox(width: 20),
                _buildLangCard("العربية", "Right ➡️", Colors.green),
              ]),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLangCard(String title, String inst, Color c) => Container(
      width: 120,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          border: Border.all(color: c, width: 2),
          borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        Text(title,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        Text(inst,
            style:
                TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.bold))
      ]));
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  String currentEye = "none";
  bool isConnected = false;
  Timer? _timer;
  int countdown = 0;
  String stableEye = "none";
  DateTime? stableStartTime;
  bool isRequesting = false;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(
        const Duration(milliseconds: 800), (_) async => await _getPrediction());
  }

  Future<void> _getPrediction() async {
    if (isRequesting) return;
    isRequesting = true;
    try {
      final res = await http
          .get(Uri.parse("http://127.0.0.1:5000/predict"))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        String newEye = jsonDecode(res.body)["prediction"] ?? "none";
        setState(() {
          currentEye = newEye;
          isConnected = true;
        });
        if (newEye != "none") {
          if (newEye == stableEye) {
            if (stableStartTime != null) {
              Duration diff = DateTime.now().difference(stableStartTime!);
              int newCount = 5 - diff.inSeconds;
              if (newCount != countdown)
                setState(() => countdown = newCount > 0 ? newCount : 0);
              if (diff.inSeconds >= 5) {
                _timer?.cancel();
                _executeSelection(newEye);
                stableEye = "none";
                stableStartTime = null;
                countdown = 0;
              }
            }
          } else {
            setState(() {
              stableEye = newEye;
              stableStartTime = DateTime.now();
              countdown = 5;
            });
          }
        } else {
          setState(() {
            stableEye = "none";
            stableStartTime = null;
            countdown = 0;
          });
        }
      } else {
        setState(() => isConnected = false);
      }
    } catch (e) {
      setState(() => isConnected = false);
    } finally {
      isRequesting = false;
    }
  }

  void _executeSelection(String eye) async {
    if (!mounted) return;
    Widget? nextPage;
    switch (eye) {
      case "closed":
        VoiceService.speak(AppLanguage.t("basic"));
        nextPage = const BasicNeedsPage();
        break;
      case "left":
        VoiceService.speak(AppLanguage.t("health"));
        nextPage = const HealthPage();
        break;
      case "right":
        VoiceService.speak(AppLanguage.t("smart"));
        nextPage = const SmartHomePage();
        break;
      case "up":
        VoiceService.speak(AppLanguage.t("social"));
        nextPage = const SocialCommPage();
        break;
      case "down":
        VoiceService.speak(AppLanguage.t("keyboard"));
        nextPage = const KeyboardPage();
        break;
    }

    if (nextPage != null) {
      await Navigator.push(
          context, MaterialPageRoute(builder: (_) => nextPage!));
      _startPolling();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isAr = AppLanguage.current == "ar";
    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
              icon: const Icon(Icons.language, color: Colors.white),
              onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const LanguageSelectionPage()))),
          title: Text(AppLanguage.t("title"),
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14)),
          backgroundColor: Colors.blue,
          actions: [
            const ClockAndWeatherWidget(),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.circle,
                    color: isConnected ? Colors.green : Colors.red, size: 12))
          ],
        ),
        body: Column(
          children: [
            CameraStatusWidget(
                currentEye: currentEye,
                countdown: countdown,
                color: Colors.blue),
            Expanded(
                child: GridView.count(
              crossAxisCount: 5,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1.2,
              padding: const EdgeInsets.all(8),
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildBtn(
                    AppLanguage.t("basic"),
                    isAr ? "مغلق 😌" : "Closed 😌",
                    Colors.red,
                    Icons.favorite,
                    true),
                _buildBtn(AppLanguage.t("health"), isAr ? "يسار ⬅️" : "Left ⬅️",
                    Colors.orange, Icons.health_and_safety, true),
                _buildBtn(AppLanguage.t("smart"), isAr ? "يمين ➡️" : "Right ➡️",
                    Colors.green, Icons.home, true),
                _buildBtn(AppLanguage.t("social"), isAr ? "أعلى ⬆️" : "Up ⬆️",
                    Colors.purple, Icons.people, true),
                _buildBtn(
                    AppLanguage.t("keyboard"),
                    isAr ? "أسفل ⬇️" : "Down ⬇️",
                    Colors.teal,
                    Icons.keyboard,
                    true),
              ],
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildBtn(
      String title, String inst, Color color, IconData icon, bool isNav) {
    return Container(
      decoration: BoxDecoration(
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(8)),
      child: Stack(
        children: [
          Center(
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: color),
              const SizedBox(height: 4),
              Text(title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: color, fontSize: 10, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(inst,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800))
            ]),
          ),
          if (isNav) // سهم التوجيه للصفحات الداخلية
            Positioned(
              top: 4,
              right: AppLanguage.current == "ar" ? null : 4,
              left: AppLanguage.current == "ar" ? 4 : null,
              child: Icon(Icons.open_in_new,
                  size: 14, color: color.withOpacity(0.6)),
            ),
        ],
      ),
    );
  }
}
