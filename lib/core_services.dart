import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

// ==================== Eye Tracking Overlay ====================
class EyeTrackerDots extends StatelessWidget {
  final Widget child;
  const EyeTrackerDots({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        const Align(
            alignment: Alignment.topCenter,
            child: Padding(padding: EdgeInsets.only(top: 15), child: _Dot())),
        const Align(
            alignment: Alignment.bottomCenter,
            child:
                Padding(padding: EdgeInsets.only(bottom: 15), child: _Dot())),
        const Align(
            alignment: Alignment.centerLeft,
            child: Padding(padding: EdgeInsets.only(left: 15), child: _Dot())),
        const Align(
            alignment: Alignment.centerRight,
            child: Padding(padding: EdgeInsets.only(right: 15), child: _Dot())),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
            color: Colors.redAccent.withOpacity(0.6),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: Colors.redAccent.withOpacity(0.4),
                  blurRadius: 6,
                  spreadRadius: 2)
            ]),
      ),
    );
  }
}

// ==================== Unified Camera Widget ====================
class CameraStatusWidget extends StatelessWidget {
  final String currentEye;
  final int countdown;
  final Color color;

  const CameraStatusWidget(
      {super.key,
      required this.currentEye,
      required this.countdown,
      required this.color});

  @override
  Widget build(BuildContext context) {
    IconData getIcon() {
      switch (currentEye) {
        case "closed":
          return Icons.visibility_off;
        case "left":
          return Icons.arrow_back_ios_new;
        case "right":
          return Icons.arrow_forward_ios;
        case "up":
          return Icons.keyboard_double_arrow_up;
        case "down":
          return Icons.keyboard_double_arrow_down;
        default:
          return Icons.remove_red_eye;
      }
    }

    String getText() {
      bool isAr = AppLanguage.current == "ar";
      switch (currentEye) {
        case "closed":
          return isAr ? "مغلق 😌" : "CLOSED 😌";
        case "left":
          return isAr ? "يسار ⬅️" : "LEFT ⬅️";
        case "right":
          return isAr ? "يمين ➡️" : "RIGHT ➡️";
        case "up":
          return isAr ? "أعلى ⬆️" : "UP ⬆️";
        case "down":
          return isAr ? "أسفل ⬇️" : "DOWN ⬇️";
        default:
          return isAr ? "بانتظارك 👁️" : "WAITING 👁️";
      }
    }

    return Container(
      height: 80,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          border: Border.all(color: color, width: 2),
          borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Expanded(
              flex: 2,
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(12)),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(getIcon(),
                      color: currentEye == "none" ? Colors.grey : color,
                      size: 28),
                  const SizedBox(width: 8),
                  Text(getText(),
                      style: GoogleFonts.poppins(
                          color: currentEye == "none" ? Colors.grey : color,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                ]),
              )),
          Expanded(
              flex: 1,
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                        AppLanguage.current == "ar"
                            ? "العد التنازلي"
                            : "Countdown",
                        style: GoogleFonts.poppins(
                            fontSize: 10, color: Colors.grey.shade700)),
                    Container(
                      width: 35,
                      height: 35,
                      decoration: BoxDecoration(
                          color: countdown > 0 ? color : Colors.grey.shade300,
                          shape: BoxShape.circle),
                      child: Center(
                          child: Text("$countdown",
                              style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: countdown > 0
                                      ? Colors.white
                                      : Colors.grey))),
                    ),
                  ])),
        ],
      ),
    );
  }
}

// ==================== Voice Service ====================
class VoiceService {
  static final FlutterTts _tts = FlutterTts();
  static bool _isArabicSupported = false;
  static String _arabicLangCode = "ar-SA";

  static Future<void> init() async {
    try {
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      List<dynamic> languages = await _tts.getLanguages;
      for (var lang in languages) {
        if (lang.toString().startsWith("ar")) {
          _isArabicSupported = true;
          _arabicLangCode = lang.toString();
          break;
        }
      }
    } catch (e) {}
  }

  static Future<void> speak(String text) async {
    try {
      await _tts.stop();
      if (AppLanguage.current == "ar") {
        await _tts.setLanguage(_isArabicSupported ? _arabicLangCode : "ar-SA");
      } else {
        await _tts.setLanguage("en-US");
      }
      await _tts.setSpeechRate(0.5);
      await _tts.speak(text);
    } catch (e) {}
  }

  static Future<void> setLanguage(String lang) async {
    try {
      if (lang.startsWith("ar") && _isArabicSupported) {
        await _tts.setLanguage(_arabicLangCode);
      } else {
        await _tts.setLanguage(lang);
      }
    } catch (e) {}
  }
}

// ==================== App Language ====================
class AppLanguage {
  static String current = "en";
  static Map<String, Map<String, String>> data = {
    "en": {
      "title": "Eye Care Assistant",
      "basic": "Basic Needs",
      "health": "Health & Emergency",
      "smart": "Smart Home",
      "social": "Social & Comm",
      "keyboard": "Keyboard",
      "medication_btn": "Medication",
      "set_alarm": "Set Alarm",
      "hour": "Hour",
      "minute": "Minute",
      "alarm_set": "Alarm Set",
      "medication_time": "Time for medication",
      "hungry": "Hungry",
      "thirsty": "Thirsty",
      "comfort": "Comfort",
      "hotcold": "Hot/Cold",
      "back": "Back",
      "bread": "Bread",
      "eggs": "Eggs",
      "fish": "Fish",
      "chicken": "Chicken",
      "water": "Water",
      "milk": "Milk",
      "juice": "Juice",
      "tea": "Tea",
      "call911": "Call 911",
      "notwell": "Not Well",
      "pain": "Pain",
      "calldoctor": "Call Doctor",
      "head": "Head",
      "chest": "Chest",
      "stomach": "Stomach",
      "lights": "Lights",
      "tv": "TV",
      "temperature": "Temperature",
      "door": "Door",
      "volume": "Volume",
      "emotions": "Emotions",
      "quick": "Quick Phrases",
      "greetings": "Greetings",
      "entertainment": "Entertainment",
      "happy": "Happy",
      "sad": "Sad",
      "love": "Love",
      "frustrated": "Frustrated",
      "yes": "Yes",
      "no": "No",
      "maybe": "Maybe",
      "help": "Help",
      "hello": "Hello / How are you?",
      "thank_you": "Thank You",
      "please": "Please",
      "excuse_me": "Excuse Me",
      "music": "Music",
      "movie": "Watch Movie",
      "read": "Read",
      "outside": "Go Outside",
      "adjust_bed": "Adjust Bed",
      "blanket": "Blanket",
      "pillow": "Pillow",
      "move_me": "Change Position",
      "close_eye": "Close",
      "left_eye": "Left",
      "right_eye": "Right",
      "up_eye": "Up",
      "down_eye": "Down",
      "confirmed": "OK",
      "change_lang": "Change Language",
    },
    "ar": {
      "title": "مساعد العين",
      "basic": "الاحتياجات الأساسية",
      "health": "الصحة والطوارئ",
      "smart": "المنزل الذكي",
      "social": "التواصل والاجتماعيات",
      "keyboard": "لوحة المفاتيح",
      "medication_btn": "مواعيد الدواء",
      "set_alarm": "ضبط المنبه",
      "hour": "ساعة",
      "minute": "دقيقة",
      "alarm_set": "تم ضبط المنبه",
      "medication_time": "حان موعد الدواء",
      "hungry": "جائع",
      "thirsty": "عطشان",
      "comfort": "الراحة",
      "hotcold": "حار/بارد",
      "back": "رجوع",
      "bread": "خبز",
      "eggs": "بيض",
      "fish": "سمك",
      "chicken": "دجاج",
      "water": "ماء",
      "milk": "حليب",
      "juice": "عصير",
      "tea": "شاي",
      "call911": "اتصل بالطوارئ",
      "notwell": "لست بخير",
      "pain": "ألم",
      "calldoctor": "اتصل بالطبيب",
      "head": "رأس",
      "chest": "صدر",
      "stomach": "معدة",
      "lights": "إضاءة",
      "tv": "تلفاز",
      "temperature": "حرارة",
      "door": "باب",
      "volume": "صوت",
      "emotions": "المشاعر",
      "quick": "عبارات سريعة",
      "greetings": "التحيات",
      "entertainment": "الترفيه",
      "happy": "سعيد",
      "sad": "حزين",
      "love": "حب",
      "frustrated": "محبط",
      "yes": "نعم",
      "no": "لا",
      "maybe": "ربما",
      "help": "مساعدة",
      "hello": "مرحباً / كيف حالك؟",
      "thank_you": "شكراً لك",
      "please": "من فضلك",
      "excuse_me": "عذراً",
      "music": "موسيقى",
      "movie": "مشاهدة فيلم",
      "read": "قراءة",
      "outside": "الخروج",
      "adjust_bed": "تعديل السرير",
      "blanket": "بطانية",
      "pillow": "وسادة",
      "move_me": "تغيير وضعيتي",
      "close_eye": "إغلاق",
      "left_eye": "يسار",
      "right_eye": "يمين",
      "up_eye": "أعلى",
      "down_eye": "أسفل",
      "confirmed": "تم",
      "change_lang": "تغيير اللغة",
    },
  };
  static String t(String key) => data[current]?[key] ?? key;
  static Future<void> init() async => await VoiceService.init();
}

// ==================== Alarm Manager ====================
class MedicationAlarmManager {
  static TimeOfDay? alarmTime;
  static Timer? _backgroundTimer;
  static bool isRinging = false;
  static void setAlarm(TimeOfDay time) {
    alarmTime = time;
    _startChecking();
  }

  static void cancelAlarm() {
    alarmTime = null;
    _backgroundTimer?.cancel();
  }

  static void _startChecking() {
    _backgroundTimer?.cancel();
    _backgroundTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (alarmTime != null && !isRinging) {
        final now = TimeOfDay.now();
        if (now.hour == alarmTime!.hour && now.minute == alarmTime!.minute)
          _triggerAlarm();
      }
    });
  }

  static void _triggerAlarm() async {
    isRinging = true;
    for (int i = 0; i < 5; i++) {
      await VoiceService.speak(AppLanguage.t("medication_time"));
      await Future.delayed(const Duration(seconds: 3));
    }
    isRinging = false;
    alarmTime = null;
  }
}

// ==================== Clock Widget ====================
class ClockAndWeatherWidget extends StatefulWidget {
  const ClockAndWeatherWidget({super.key});
  @override
  State<ClockAndWeatherWidget> createState() => _ClockAndWeatherWidgetState();
}

class _ClockAndWeatherWidgetState extends State<ClockAndWeatherWidget> {
  String timeString = "";
  String tempString = "--°C";
  Timer? timer;
  @override
  void initState() {
    super.initState();
    _updateTime();
    timer =
        Timer.periodic(const Duration(seconds: 1), (Timer t) => _updateTime());
    _fetchWeather();
  }

  void _updateTime() {
    final now = DateTime.now();
    final hour =
        now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final ampm = now.hour >= 12 ? "PM" : "AM";
    final min = now.minute.toString().padLeft(2, '0');
    if (mounted)
      setState(() {
        timeString = "$hour:$min $ampm";
      });
  }

  Future<void> _fetchWeather() async {
    try {
      final res = await http.get(Uri.parse(
          "https://api.open-meteo.com/v1/forecast?latitude=30.0444&longitude=31.2357&current_weather=true"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted)
          setState(() {
            tempString = "${data['current_weather']['temperature'].round()}°C";
          });
      }
    } catch (e) {}
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wb_sunny, color: Colors.amber, size: 14),
        const SizedBox(width: 4),
        Text(tempString,
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        const Icon(Icons.access_time, color: Colors.white, size: 14),
        const SizedBox(width: 4),
        Text(timeString,
            style: GoogleFonts.poppins(
                color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))
      ]),
    );
  }
}
