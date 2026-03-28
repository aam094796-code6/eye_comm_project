import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'core_services.dart';
import 'advanced_screens.dart';

class BaseGridPage extends StatefulWidget {
  final String title;
  final Color color;
  final List<Map<String, dynamic>> items;
  final Function(String eye, BuildContext context)? onAction;
  const BaseGridPage(
      {super.key,
      required this.title,
      required this.color,
      required this.items,
      this.onAction});
  @override
  State<BaseGridPage> createState() => _BaseGridPageState();
}

class _BaseGridPageState extends State<BaseGridPage> {
  String currentEye = "none";
  Timer? _timer;
  int countdown = 0;
  String stableEye = "none";
  DateTime? stableStartTime;
  bool isRequesting = false;
  Timer? _dialogTimer;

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
              int newCount = 5 - diff.inSeconds;
              if (newCount != countdown)
                setState(() => countdown = newCount > 0 ? newCount : 0);
              if (diff.inSeconds >= 5) {
                _timer?.cancel();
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

  void _executeAction(String eye) async {
    if (eye == "down") {
      VoiceService.speak(AppLanguage.t("back"));
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
      return;
    }
    if (widget.onAction != null) {
      await widget.onAction!(eye, context);
      _startPolling();
    } else {
      final target =
          widget.items.firstWhere((e) => e['eye'] == eye, orElse: () => {});
      if (target.isNotEmpty) {
        String spokenText = target['text']
            .toString()
            .split(' ')
            .skip(1)
            .join(' '); // يزيل الإيموجي في النطق
        if (spokenText.isEmpty) spokenText = target['text'];
        VoiceService.speak(spokenText);
        _showMessage(target['text']);
        _startPolling();
      }
    }
  }

  void _showMessage(String msg) {
    _dialogTimer?.cancel();
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
            title: Text(AppLanguage.t("confirmed")), content: Text(msg)));
    _dialogTimer = Timer(const Duration(seconds: 2), () {
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _dialogTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isAr = AppLanguage.current == "ar";
    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
            title: Text(widget.title,
                style: const TextStyle(color: Colors.white, fontSize: 14)),
            backgroundColor: widget.color,
            leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.pop(context))),
        body: Column(
          children: [
            CameraStatusWidget(
                currentEye: currentEye,
                countdown: countdown,
                color: widget.color),
            Expanded(
                child: GridView.count(
              crossAxisCount: widget.items.length > 4 ? 5 : 4,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              padding: const EdgeInsets.all(8),
              children: widget.items
                  .map((e) => Container(
                        decoration: BoxDecoration(
                            border: Border.all(color: e['color'], width: 1.5),
                            borderRadius: BorderRadius.circular(12)),
                        child: Stack(
                          children: [
                            Center(
                                child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                  Text(e['text'],
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 5),
                                  Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                          color: e['color'].withOpacity(0.2),
                                          borderRadius:
                                              BorderRadius.circular(8)),
                                      child: Text(e['eye_name'],
                                          style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: e['color']))),
                                ])),
                            if (e['is_nav'] == true)
                              Positioned(
                                  top: 6,
                                  right: isAr ? null : 6,
                                  left: isAr ? 6 : null,
                                  child: Icon(Icons.open_in_new,
                                      size: 14,
                                      color: e['color'].withOpacity(0.7))),
                          ],
                        ),
                      ))
                  .toList(),
            )),
          ],
        ),
      ),
    );
  }
}

// ==================== بناء الصفحات الجديدة والقديمة ====================
String getEyeName(String key) {
  bool isAr = AppLanguage.current == "ar";
  if (key == 'closed') return isAr ? 'مغلق 😌' : 'Closed 😌';
  if (key == 'left') return isAr ? 'يسار ⬅️' : 'Left ⬅️';
  if (key == 'right') return isAr ? 'يمين ➡️' : 'Right ➡️';
  if (key == 'up') return isAr ? 'أعلى ⬆️' : 'Up ⬆️';
  if (key == 'down') return isAr ? 'أسفل ⬇️' : 'Down ⬇️';
  return '';
}

class BasicNeedsPage extends StatelessWidget {
  const BasicNeedsPage({super.key});
  @override
  Widget build(BuildContext context) => BaseGridPage(
      title: AppLanguage.t("basic"),
      color: Colors.red,
      items: [
        {
          'eye': 'closed',
          'text': "🍔 ${AppLanguage.t('hungry')}",
          'eye_name': getEyeName('closed'),
          'color': Colors.red,
          'is_nav': true
        },
        {
          'eye': 'left',
          'text': "💧 ${AppLanguage.t('thirsty')}",
          'eye_name': getEyeName('left'),
          'color': Colors.blue,
          'is_nav': true
        },
        {
          'eye': 'right',
          'text': "🛋️ ${AppLanguage.t('comfort')}",
          'eye_name': getEyeName('right'),
          'color': Colors.green,
          'is_nav': true
        },
        {
          'eye': 'up',
          'text': "🌡️ ${AppLanguage.t('hotcold')}",
          'eye_name': getEyeName('up'),
          'color': Colors.orange,
          'is_nav': false
        },
        {
          'eye': 'down',
          'text': "⏸️ ${AppLanguage.t('back')}",
          'eye_name': getEyeName('down'),
          'color': Colors.grey,
          'is_nav': false
        }
      ],
      onAction: (eye, ctx) async {
        if (eye == "closed")
          await Navigator.push(
              ctx, MaterialPageRoute(builder: (_) => const FoodsPage()));
        else if (eye == "left")
          await Navigator.push(
              ctx, MaterialPageRoute(builder: (_) => const DrinksPage()));
        else if (eye == "right")
          await Navigator.push(
              ctx, MaterialPageRoute(builder: (_) => const ComfortPage()));
        else if (eye == "up") {
          VoiceService.speak(AppLanguage.t("hotcold"));
        }
      });
}

class ComfortPage extends StatelessWidget {
  const ComfortPage({super.key});
  @override
  Widget build(BuildContext context) => BaseGridPage(
          title: AppLanguage.t("comfort"),
          color: Colors.green,
          items: [
            {
              'eye': 'closed',
              'text': "🛏️ ${AppLanguage.t('adjust_bed')}",
              'eye_name': getEyeName('closed'),
              'color': Colors.red,
              'is_nav': false
            },
            {
              'eye': 'left',
              'text': "🧣 ${AppLanguage.t('blanket')}",
              'eye_name': getEyeName('left'),
              'color': Colors.blue,
              'is_nav': false
            },
            {
              'eye': 'right',
              'text': "☁️ ${AppLanguage.t('pillow')}",
              'eye_name': getEyeName('right'),
              'color': Colors.green,
              'is_nav': false
            },
            {
              'eye': 'up',
              'text': "🔄 ${AppLanguage.t('move_me')}",
              'eye_name': getEyeName('up'),
              'color': Colors.orange,
              'is_nav': false
            },
            {
              'eye': 'down',
              'text': "⏸️ ${AppLanguage.t('back')}",
              'eye_name': getEyeName('down'),
              'color': Colors.grey,
              'is_nav': false
            }
          ]);
}

class FoodsPage extends StatelessWidget {
  const FoodsPage({super.key});
  @override
  Widget build(BuildContext context) =>
      BaseGridPage(title: AppLanguage.t("hungry"), color: Colors.red, items: [
        {
          'eye': 'closed',
          'text': "🍞 ${AppLanguage.t('bread')}",
          'eye_name': getEyeName('closed'),
          'color': Colors.red,
          'is_nav': false
        },
        {
          'eye': 'left',
          'text': "🥚 ${AppLanguage.t('eggs')}",
          'eye_name': getEyeName('left'),
          'color': Colors.blue,
          'is_nav': false
        },
        {
          'eye': 'right',
          'text': "🐟 ${AppLanguage.t('fish')}",
          'eye_name': getEyeName('right'),
          'color': Colors.green,
          'is_nav': false
        },
        {
          'eye': 'up',
          'text': "🍗 ${AppLanguage.t('chicken')}",
          'eye_name': getEyeName('up'),
          'color': Colors.orange,
          'is_nav': false
        },
        {
          'eye': 'down',
          'text': "⏸️ ${AppLanguage.t('back')}",
          'eye_name': getEyeName('down'),
          'color': Colors.grey,
          'is_nav': false
        }
      ]);
}

class DrinksPage extends StatelessWidget {
  const DrinksPage({super.key});
  @override
  Widget build(BuildContext context) =>
      BaseGridPage(title: AppLanguage.t("thirsty"), color: Colors.blue, items: [
        {
          'eye': 'closed',
          'text': "💧 ${AppLanguage.t('water')}",
          'eye_name': getEyeName('closed'),
          'color': Colors.red,
          'is_nav': false
        },
        {
          'eye': 'left',
          'text': "🥛 ${AppLanguage.t('milk')}",
          'eye_name': getEyeName('left'),
          'color': Colors.blue,
          'is_nav': false
        },
        {
          'eye': 'right',
          'text': "🧃 ${AppLanguage.t('juice')}",
          'eye_name': getEyeName('right'),
          'color': Colors.green,
          'is_nav': false
        },
        {
          'eye': 'up',
          'text': "🍵 ${AppLanguage.t('tea')}",
          'eye_name': getEyeName('up'),
          'color': Colors.orange,
          'is_nav': false
        },
        {
          'eye': 'down',
          'text': "⏸️ ${AppLanguage.t('back')}",
          'eye_name': getEyeName('down'),
          'color': Colors.grey,
          'is_nav': false
        }
      ]);
}

class HealthPage extends StatelessWidget {
  const HealthPage({super.key});
  @override
  Widget build(BuildContext context) => BaseGridPage(
      title: AppLanguage.t("health"),
      color: Colors.orange,
      items: [
        {
          'eye': 'closed',
          'text': "🚨 ${AppLanguage.t('call911')}",
          'eye_name': getEyeName('closed'),
          'color': Colors.red,
          'is_nav': false
        },
        {
          'eye': 'left',
          'text': "💊 ${AppLanguage.t('medication_btn')}",
          'eye_name': getEyeName('left'),
          'color': Colors.blue,
          'is_nav': true
        },
        {
          'eye': 'right',
          'text': "🤒 ${AppLanguage.t('notwell')}",
          'eye_name': getEyeName('right'),
          'color': Colors.green,
          'is_nav': false
        },
        {
          'eye': 'up',
          'text': "💢 ${AppLanguage.t('pain')}",
          'eye_name': getEyeName('up'),
          'color': Colors.orange,
          'is_nav': true
        },
        {
          'eye': 'down',
          'text': "⏸️ ${AppLanguage.t('back')}",
          'eye_name': getEyeName('down'),
          'color': Colors.grey,
          'is_nav': false
        }
      ],
      onAction: (eye, ctx) async {
        if (eye == "left")
          await Navigator.push(ctx,
              MaterialPageRoute(builder: (_) => const MedicationAlarmPage()));
        else if (eye == "up")
          await Navigator.push(
              ctx, MaterialPageRoute(builder: (_) => const PainPage()));
        else if (eye == "closed")
          VoiceService.speak(AppLanguage.t('call911'));
        else if (eye == "right") VoiceService.speak(AppLanguage.t('notwell'));
      });
}

class PainPage extends StatelessWidget {
  const PainPage({super.key});
  @override
  Widget build(BuildContext context) =>
      BaseGridPage(title: AppLanguage.t('pain'), color: Colors.orange, items: [
        {
          'eye': 'closed',
          'text': "🤕 ${AppLanguage.t('head')}",
          'eye_name': getEyeName('closed'),
          'color': Colors.red,
          'is_nav': false
        },
        {
          'eye': 'left',
          'text': "❤️ ${AppLanguage.t('chest')}",
          'eye_name': getEyeName('left'),
          'color': Colors.blue,
          'is_nav': false
        },
        {
          'eye': 'right',
          'text': "🤢 ${AppLanguage.t('stomach')}",
          'eye_name': getEyeName('right'),
          'color': Colors.green,
          'is_nav': false
        },
        {
          'eye': 'up',
          'text': "🦵 ${AppLanguage.t('pain')}",
          'eye_name': getEyeName('up'),
          'color': Colors.orange,
          'is_nav': false
        },
        {
          'eye': 'down',
          'text': "⏸️ ${AppLanguage.t('back')}",
          'eye_name': getEyeName('down'),
          'color': Colors.grey,
          'is_nav': false
        }
      ]);
}

class SmartHomePage extends StatelessWidget {
  const SmartHomePage({super.key});
  @override
  Widget build(BuildContext context) =>
      BaseGridPage(title: AppLanguage.t('smart'), color: Colors.green, items: [
        {
          'eye': 'closed',
          'text': "💡 ${AppLanguage.t('lights')}",
          'eye_name': getEyeName('closed'),
          'color': Colors.red,
          'is_nav': false
        },
        {
          'eye': 'left',
          'text': "📺 ${AppLanguage.t('tv')}",
          'eye_name': getEyeName('left'),
          'color': Colors.blue,
          'is_nav': false
        },
        {
          'eye': 'right',
          'text': "🌡️ ${AppLanguage.t('temperature')}",
          'eye_name': getEyeName('right'),
          'color': Colors.green,
          'is_nav': false
        },
        {
          'eye': 'up',
          'text': "🚪 ${AppLanguage.t('door')}",
          'eye_name': getEyeName('up'),
          'color': Colors.orange,
          'is_nav': false
        },
        {
          'eye': 'down',
          'text': "⏸️ ${AppLanguage.t('back')}",
          'eye_name': getEyeName('down'),
          'color': Colors.grey,
          'is_nav': false
        }
      ]);
}

class SocialCommPage extends StatelessWidget {
  const SocialCommPage({super.key});
  @override
  Widget build(BuildContext context) => BaseGridPage(
      title: AppLanguage.t("social"),
      color: Colors.purple,
      items: [
        {
          'eye': 'closed',
          'text': "😊 ${AppLanguage.t('emotions')}",
          'eye_name': getEyeName('closed'),
          'color': Colors.red,
          'is_nav': true
        },
        {
          'eye': 'left',
          'text': "💬 ${AppLanguage.t('quick')}",
          'eye_name': getEyeName('left'),
          'color': Colors.blue,
          'is_nav': true
        },
        {
          'eye': 'right',
          'text': "👋 ${AppLanguage.t('greetings')}",
          'eye_name': getEyeName('right'),
          'color': Colors.green,
          'is_nav': true
        },
        {
          'eye': 'up',
          'text': "🎬 ${AppLanguage.t('entertainment')}",
          'eye_name': getEyeName('up'),
          'color': Colors.orange,
          'is_nav': true
        },
        {
          'eye': 'down',
          'text': "⏸️ ${AppLanguage.t('back')}",
          'eye_name': getEyeName('down'),
          'color': Colors.grey,
          'is_nav': false
        }
      ],
      onAction: (eye, ctx) async {
        if (eye == "closed")
          await Navigator.push(
              ctx, MaterialPageRoute(builder: (_) => const EmotionsPage()));
        else if (eye == "left")
          await Navigator.push(
              ctx, MaterialPageRoute(builder: (_) => const QuickPhrasesPage()));
        else if (eye == "right")
          await Navigator.push(
              ctx, MaterialPageRoute(builder: (_) => const GreetingsPage()));
        else if (eye == "up")
          await Navigator.push(ctx,
              MaterialPageRoute(builder: (_) => const EntertainmentPage()));
      });
}

class EmotionsPage extends StatelessWidget {
  const EmotionsPage({super.key});
  @override
  Widget build(BuildContext context) => BaseGridPage(
          title: AppLanguage.t("emotions"),
          color: Colors.purple,
          items: [
            {
              'eye': 'closed',
              'text': "😊 ${AppLanguage.t('happy')}",
              'eye_name': getEyeName('closed'),
              'color': Colors.red,
              'is_nav': false
            },
            {
              'eye': 'left',
              'text': "😢 ${AppLanguage.t('sad')}",
              'eye_name': getEyeName('left'),
              'color': Colors.blue,
              'is_nav': false
            },
            {
              'eye': 'right',
              'text': "❤️ ${AppLanguage.t('love')}",
              'eye_name': getEyeName('right'),
              'color': Colors.green,
              'is_nav': false
            },
            {
              'eye': 'up',
              'text': "😤 ${AppLanguage.t('frustrated')}",
              'eye_name': getEyeName('up'),
              'color': Colors.orange,
              'is_nav': false
            },
            {
              'eye': 'down',
              'text': "⏸️ ${AppLanguage.t('back')}",
              'eye_name': getEyeName('down'),
              'color': Colors.grey,
              'is_nav': false
            }
          ]);
}

class QuickPhrasesPage extends StatelessWidget {
  const QuickPhrasesPage({super.key});
  @override
  Widget build(BuildContext context) =>
      BaseGridPage(title: AppLanguage.t('quick'), color: Colors.purple, items: [
        {
          'eye': 'closed',
          'text': "✅ ${AppLanguage.t('yes')}",
          'eye_name': getEyeName('closed'),
          'color': Colors.red,
          'is_nav': false
        },
        {
          'eye': 'left',
          'text': "❌ ${AppLanguage.t('no')}",
          'eye_name': getEyeName('left'),
          'color': Colors.blue,
          'is_nav': false
        },
        {
          'eye': 'right',
          'text': "⏰ ${AppLanguage.t('maybe')}",
          'eye_name': getEyeName('right'),
          'color': Colors.green,
          'is_nav': false
        },
        {
          'eye': 'up',
          'text': "🆘 ${AppLanguage.t('help')}",
          'eye_name': getEyeName('up'),
          'color': Colors.orange,
          'is_nav': false
        },
        {
          'eye': 'down',
          'text': "⏸️ ${AppLanguage.t('back')}",
          'eye_name': getEyeName('down'),
          'color': Colors.grey,
          'is_nav': false
        }
      ]);
}

class GreetingsPage extends StatelessWidget {
  const GreetingsPage({super.key});
  @override
  Widget build(BuildContext context) => BaseGridPage(
          title: AppLanguage.t('greetings'),
          color: Colors.purple,
          items: [
            {
              'eye': 'closed',
              'text': "👋 ${AppLanguage.t('hello')}",
              'eye_name': getEyeName('closed'),
              'color': Colors.red,
              'is_nav': false
            },
            {
              'eye': 'left',
              'text': "🙏 ${AppLanguage.t('please')}",
              'eye_name': getEyeName('left'),
              'color': Colors.blue,
              'is_nav': false
            },
            {
              'eye': 'right',
              'text': "💖 ${AppLanguage.t('thank_you')}",
              'eye_name': getEyeName('right'),
              'color': Colors.green,
              'is_nav': false
            },
            {
              'eye': 'up',
              'text': "Excuse Me",
              'eye_name': getEyeName('up'),
              'color': Colors.orange,
              'is_nav': false
            },
            {
              'eye': 'down',
              'text': "⏸️ ${AppLanguage.t('back')}",
              'eye_name': getEyeName('down'),
              'color': Colors.grey,
              'is_nav': false
            }
          ]);
}

class EntertainmentPage extends StatelessWidget {
  const EntertainmentPage({super.key});
  @override
  Widget build(BuildContext context) => BaseGridPage(
          title: AppLanguage.t('entertainment'),
          color: Colors.purple,
          items: [
            {
              'eye': 'closed',
              'text': "🎵 ${AppLanguage.t('music')}",
              'eye_name': getEyeName('closed'),
              'color': Colors.red,
              'is_nav': false
            },
            {
              'eye': 'left',
              'text': "🎬 ${AppLanguage.t('movie')}",
              'eye_name': getEyeName('left'),
              'color': Colors.blue,
              'is_nav': false
            },
            {
              'eye': 'right',
              'text': "📚 ${AppLanguage.t('read')}",
              'eye_name': getEyeName('right'),
              'color': Colors.green,
              'is_nav': false
            },
            {
              'eye': 'up',
              'text': "🌳 ${AppLanguage.t('outside')}",
              'eye_name': getEyeName('up'),
              'color': Colors.orange,
              'is_nav': false
            },
            {
              'eye': 'down',
              'text': "⏸️ ${AppLanguage.t('back')}",
              'eye_name': getEyeName('down'),
              'color': Colors.grey,
              'is_nav': false
            }
          ]);
}
