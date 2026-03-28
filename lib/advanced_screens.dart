import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'core_services.dart';

// ==================== Medication Alarm Page ====================
class MedicationAlarmPage extends StatefulWidget {
  const MedicationAlarmPage({super.key});
  @override
  State<MedicationAlarmPage> createState() => _MedicationAlarmPageState();
}

class _MedicationAlarmPageState extends State<MedicationAlarmPage> {
  String currentEye = "none";
  Timer? _timer;
  int countdown = 0;
  String stableEye = "none";
  DateTime? stableStartTime;
  int hour = TimeOfDay.now().hour;
  int minute = TimeOfDay.now().minute;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  void _startPolling() {
    _timer = Timer.periodic(
        const Duration(milliseconds: 800), (_) async => await _getPrediction());
  }

  Future<void> _getPrediction() async {
    try {
      final res = await http
          .get(Uri.parse("http://127.0.0.1:5000/predict"))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        String newEye = jsonDecode(res.body)["prediction"] ?? "none";
        setState(() => currentEye = newEye);
        if (newEye != "none") {
          if (newEye == stableEye) {
            if (stableStartTime != null) {
              Duration diff = DateTime.now().difference(stableStartTime!);
              int newCount = 3 - diff.inSeconds;
              if (newCount != countdown)
                setState(() => countdown = newCount > 0 ? newCount : 0);
              if (diff.inSeconds >= 3) {
                _executeAction(newEye);
                stableEye = "none";
                stableStartTime = null;
                countdown = 0;
              }
            }
          } else {
            setState(() {
              stableEye = newEye;
              stableStartTime = DateTime.now();
              countdown = 3;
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
    } catch (e) {}
  }

  void _executeAction(String eye) {
    setState(() {
      switch (eye) {
        case "up":
          hour = (hour + 1) % 24;
          VoiceService.speak(
              AppLanguage.current == "ar" ? "ساعة ${hour}" : "Hour ${hour}");
          break;
        case "down":
          hour = (hour - 1) < 0 ? 23 : hour - 1;
          VoiceService.speak(
              AppLanguage.current == "ar" ? "ساعة ${hour}" : "Hour ${hour}");
          break;
        case "right":
          minute = (minute + 5) % 60;
          VoiceService.speak(AppLanguage.current == "ar"
              ? "دقيقة ${minute}"
              : "Minute ${minute}");
          break;
        case "left":
          minute = (minute - 5) < 0 ? 55 : minute - 5;
          VoiceService.speak(AppLanguage.current == "ar"
              ? "دقيقة ${minute}"
              : "Minute ${minute}");
          break;
        case "closed":
          MedicationAlarmManager.setAlarm(
              TimeOfDay(hour: hour, minute: minute));
          VoiceService.speak(AppLanguage.t("alarm_set"));
          if (mounted && Navigator.canPop(context)) Navigator.pop(context);
          break;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String timeString =
        "${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}";
    bool isAr = AppLanguage.current == "ar";
    return Scaffold(
      appBar: AppBar(
          title: Text(AppLanguage.t("set_alarm")),
          backgroundColor: Colors.orange,
          leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context))),
      body: Column(
        children: [
          CameraStatusWidget(
              currentEye: currentEye,
              countdown: countdown,
              color: Colors.orange),
          Expanded(
              child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(timeString,
                  style: TextStyle(
                      fontSize: 80,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade800)),
              const SizedBox(height: 40),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _buildBtn(
                    isAr ? "أعلى ⬆️" : "Up ⬆️",
                    AppLanguage.t("hour") + " +",
                    Icons.arrow_upward,
                    Colors.orange),
                _buildBtn(
                    isAr ? "يمين ➡️" : "Right ➡️",
                    AppLanguage.t("minute") + " +",
                    Icons.arrow_forward,
                    Colors.green),
              ]),
              const SizedBox(height: 20),
              Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _buildBtn(
                    isAr ? "أسفل ⬇️" : "Down ⬇️",
                    AppLanguage.t("hour") + " -",
                    Icons.arrow_downward,
                    Colors.grey),
                _buildBtn(
                    isAr ? "يسار ⬅️" : "Left ⬅️",
                    AppLanguage.t("minute") + " -",
                    Icons.arrow_back,
                    Colors.blue),
              ]),
              const SizedBox(height: 40),
              _buildBtn(isAr ? "إغلاق 😌" : "Closed 😌",
                  AppLanguage.t("confirmed"), Icons.visibility_off, Colors.red),
            ],
          )),
        ],
      ),
    );
  }

  Widget _buildBtn(String eye, String act, IconData ic, Color c) => Container(
      width: 130,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          border: Border.all(color: c, width: 2),
          borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        Icon(ic, color: c, size: 30),
        Text(act,
            style:
                TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 16)),
        Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
                color: c.withOpacity(0.2),
                borderRadius: BorderRadius.circular(6)),
            child: Text(eye,
                style: TextStyle(
                    fontSize: 10, color: c, fontWeight: FontWeight.bold)))
      ]));
}

// ==================== Keyboard Page ====================
class KeyboardPage extends StatefulWidget {
  const KeyboardPage({super.key});
  @override
  State<KeyboardPage> createState() => _KeyboardPageState();
}

class _KeyboardPageState extends State<KeyboardPage> {
  String currentEye = "none";
  Timer? _timer;
  int countdown = 0;
  String stableEye = "none";
  DateTime? stableStartTime;
  String currentWord = "";
  int currentMenuLevel = 0;
  int selectedBoxIndex = -1;
  Timer? _subBoxTimer;

  List<String> dictEn = [
    "use",
    "useful",
    "user",
    "useless",
    "hello",
    "help",
    "water",
    "food",
    "pain",
    "yes",
    "no"
  ];
  List<String> dictAr = [
    "انا",
    "انت",
    "اريد",
    "مساعدة",
    "مستشفى",
    "طبيب",
    "ماء",
    "طعام",
    "الم",
    "شكرا",
    "استخدم"
  ];
  List<String> currentSuggestions = [];

  final List<List<String>> boxesEn = [
    ["A", "B", "C", "D", "E"],
    ["F", "G", "H", "I", "J"],
    ["K", "L", "M", "N", "O"],
    ["P", "Q", "R", "S", "T"],
    ["U", "V", "W", "X", "Others"]
  ];
  final List<String> othersEn = ["Y", "Z", "Space", "Delete", "Speak"];
  final List<List<String>> boxesAr = [
    ["ا", "ب", "ت", "ث", "ج"],
    ["ح", "خ", "د", "ذ", "ر"],
    ["ز", "س", "ش", "ص", "ض"],
    ["ط", "ظ", "ع", "غ", "ف"],
    ["ق", "ك", "ل", "م", "أخرى"]
  ];
  final List<String> othersAr = ["ن", "هـ", "و", "ي", "أدوات"];
  final List<String> toolsAr = ["مسافة", "مسح", "نطق", "كلمة 1", "رجوع"];
  final List<String> toolsEn = ["Space", "Delete", "Speak", "Word 1", "Back"];

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  void _updateSuggestions() {
    if (currentWord.isEmpty) {
      currentSuggestions = [];
      return;
    }
    List<String> dict = AppLanguage.current == "ar" ? dictAr : dictEn;
    currentSuggestions = dict
        .where((word) => word.startsWith(currentWord.toLowerCase()))
        .take(3)
        .toList();
  }

  void _startPolling() {
    _timer = Timer.periodic(
        const Duration(milliseconds: 800), (_) async => await _getPrediction());
  }

  Future<void> _getPrediction() async {
    try {
      final res = await http
          .get(Uri.parse("http://127.0.0.1:5000/predict"))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        String newEye = jsonDecode(res.body)["prediction"] ?? "none";
        setState(() => currentEye = newEye);
        if (newEye != "none") {
          if (newEye == stableEye) {
            if (stableStartTime != null) {
              Duration diff = DateTime.now().difference(stableStartTime!);
              int newCount = 3 - diff.inSeconds;
              if (newCount != countdown)
                setState(() => countdown = newCount > 0 ? newCount : 0);
              if (diff.inSeconds >= 3) {
                _handleEyeCommand(newEye);
                stableEye = "none";
                stableStartTime = null;
              }
            }
          } else {
            setState(() {
              stableEye = newEye;
              stableStartTime = DateTime.now();
              countdown = 3;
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
    } catch (e) {}
  }

  void _handleEyeCommand(String eye) {
    int index =
        {"closed": 0, "left": 1, "right": 2, "up": 3, "down": 4}[eye] ?? -1;
    if (index == -1) return;

    if (currentMenuLevel == 0) {
      if (eye == "down") {
        if (mounted && Navigator.canPop(context)) Navigator.pop(context);
        return;
      }
      setState(() {
        selectedBoxIndex = index;
        currentMenuLevel = 1;
      });
      _resetTimer();
    } else if (currentMenuLevel == 1) {
      String item = AppLanguage.current == "ar"
          ? boxesAr[selectedBoxIndex][index]
          : boxesEn[selectedBoxIndex][index];
      if (item == "Others" || item == "أخرى") {
        setState(() => currentMenuLevel = 2);
        _resetTimer();
      } else {
        _process(item);
        setState(() => currentMenuLevel = 0);
      }
    } else if (currentMenuLevel == 2) {
      String item =
          AppLanguage.current == "ar" ? othersAr[index] : othersEn[index];
      if (item == "أدوات" || item == "Tools") {
        setState(() => currentMenuLevel = 3);
        _resetTimer();
      } else {
        _process(item);
        setState(() => currentMenuLevel = 0);
      }
    } else if (currentMenuLevel == 3) {
      String item =
          AppLanguage.current == "ar" ? toolsAr[index] : toolsEn[index];
      _process(item);
      setState(() => currentMenuLevel = 0);
    }
  }

  void _resetTimer() {
    _subBoxTimer?.cancel();
    // تم زيادة الوقت هنا لـ 15 ثانية
    _subBoxTimer = Timer(const Duration(seconds: 15), () {
      if (mounted && currentMenuLevel > 0) {
        setState(() {
          currentMenuLevel = 0;
        });
        VoiceService.speak(AppLanguage.current == "ar" ? "رجوع" : "Back");
      }
    });
  }

  void _process(String item) {
    if (item == "Space" || item == "مسافة") {
      currentWord += " ";
    } else if (item == "Delete" || item == "مسح") {
      if (currentWord.isNotEmpty)
        currentWord = currentWord.substring(0, currentWord.length - 1);
    } else if (item == "Speak" || item == "نطق") {
      if (currentWord.isNotEmpty) {
        VoiceService.speak(currentWord); // نطق الكلمة بالكامل
        currentWord = ""; // مسح الكلمة للبدء من جديد
      }
    } else if (item == "كلمة 1" || item == "Word 1") {
      if (currentSuggestions.isNotEmpty) {
        currentWord = currentSuggestions[0] + " ";
        VoiceService.speak(currentSuggestions[0]); // نطق الكلمة المقترحة
      }
    } else if (item != "رجوع" && item != "Back") {
      currentWord += item;
      VoiceService.speak(item); // نطق الحرف منفرداً فور اختياره
    }
    _updateSuggestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _subBoxTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isAr = AppLanguage.current == "ar";
    List<String> items = [];
    if (currentMenuLevel == 0)
      items = isAr
          ? boxesAr.map((b) => b.join(" ")).toList()
          : boxesEn.map((b) => b.join(" ")).toList();
    else if (currentMenuLevel == 1)
      items = isAr ? boxesAr[selectedBoxIndex] : boxesEn[selectedBoxIndex];
    else if (currentMenuLevel == 2)
      items = isAr ? othersAr : othersEn;
    else if (currentMenuLevel == 3) items = isAr ? toolsAr : toolsEn;

    List<String> gestures = isAr
        ? ["إغلاق 😌", "يسار ⬅️", "يمين ➡️", "أعلى ⬆️", "أسفل ⬇️"]
        : ["Closed 😌", "Left ⬅️", "Right ➡️", "Up ⬆️", "Down ⬇️"];
    if (currentMenuLevel == 0) gestures[4] = isAr ? "للخروج ⬇️" : "Exit ⬇️";

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
            title: Text(AppLanguage.t("keyboard")),
            backgroundColor: Colors.teal,
            leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context))),
        body: Column(
          children: [
            CameraStatusWidget(
                currentEye: currentEye,
                countdown: countdown,
                color: Colors.teal),
            Container(
                padding: const EdgeInsets.all(16),
                color: Colors.teal.shade50,
                width: double.infinity,
                child: Column(children: [
                  Text(currentWord.isEmpty ? "..." : currentWord,
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold)),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: currentSuggestions
                          .map((s) => Container(
                              margin: const EdgeInsets.all(4),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: Colors.teal,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Text(s,
                                  style: const TextStyle(color: Colors.white))))
                          .toList())
                ])),
            const Spacer(),
            if (currentMenuLevel > 0)
              Text(isAr ? "الرجوع التلقائي بعد 15 ثانية" : "Auto-back in 15s",
                  style: const TextStyle(color: Colors.red)),
            Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: List.generate(
                    5,
                    (i) => Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                            border: Border.all(color: Colors.teal, width: 2),
                            borderRadius: BorderRadius.circular(12)),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(items[i],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14)),
                              const SizedBox(height: 5),
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 4, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: Colors.teal.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(4)),
                                  child: Text(gestures[i],
                                      style: const TextStyle(
                                          fontSize: 9,
                                          color: Colors.teal,
                                          fontWeight: FontWeight.bold)))
                            ])))),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
