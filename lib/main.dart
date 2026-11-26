import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final FlutterLocalNotificationsPlugin _notifications =
    FlutterLocalNotificationsPlugin();

const _blue = Color(0xFF168AAD);
const _navy = Color(0xFF173B52);
const _background = Color(0xFFF3FAFC);
const _reminderId = 1;

bool get _supportsNotifications =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_supportsNotifications) {
    await _notifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Aqua',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: _blue),
          scaffoldBackgroundColor: _background,
          fontFamily: 'Roboto',
        ),
        home: const WaterReminderPage(),
      );
}

class WaterReminderPage extends StatefulWidget {
  const WaterReminderPage({super.key});

  @override
  State<WaterReminderPage> createState() => _WaterReminderPageState();
}

class _WaterReminderPageState extends State<WaterReminderPage> {
  static const _dailyGoalMl = 2000;
  static const _glassSizes = [150, 250, 500];

  int _waterMl = 0;
  bool _reminderEnabled = false;
  bool _updatingReminder = false;

  Future<void> _toggleReminder(bool enabled) async {
    if (!_supportsNotifications) {
      _showMessage('Los recordatorios están disponibles en Android y iPhone.');
      return;
    }

    setState(() => _updatingReminder = true);
    try {
      if (enabled) {
        final granted = await _requestNotificationPermission();
        if (granted == false) {
          _showMessage('Activa los permisos de notificación en los ajustes.');
          return;
        }
        await _notifications.periodicallyShow(
          _reminderId,
          '💧 ¡Un sorbo de agua!',
          'Haz una pausa y toma un vaso de agua.',
          RepeatInterval.hourly,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'water_reminders',
              'Recordatorios de agua',
              channelDescription: 'Avisos para tomar agua cada hora',
              importance: Importance.high,
              priority: Priority.high,
              color: _blue,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } else {
        await _notifications.cancel(_reminderId);
      }

      if (mounted) {
        setState(() => _reminderEnabled = enabled);
        _showMessage(
          enabled
              ? 'Listo: recibirás un recordatorio cada hora.'
              : 'Recordatorios pausados.',
        );
      }
    } on PlatformException catch (error) {
      if (mounted) {
        _showMessage('No se pudo cambiar el recordatorio: ${error.message ?? error.code}');
      }
    } finally {
      if (mounted) setState(() => _updatingReminder = false);
    }
  }

  Future<bool?> _requestNotificationPermission() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
    return _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _addWater(int amount) {
    setState(() => _waterMl += amount);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_waterMl / _dailyGoalMl).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopBar(),
              const SizedBox(height: 22),
              _buildWelcomeCard(),
              const SizedBox(height: 20),
              _buildProgressCard(progress),
              const SizedBox(height: 24),
              const Text(
                'Registra un vaso',
                style: TextStyle(
                  color: _navy,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: _glassSizes
                    .map(
                      (amount) => Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: amount == _glassSizes.last ? 0 : 10,
                          ),
                          child: _buildAddButton(amount),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 22),
              _buildReminderCard(),
              const SizedBox(height: 16),
              Center(
                child: TextButton.icon(
                  onPressed: _waterMl == 0
                      ? null
                      : () => setState(() => _waterMl = 0),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Reiniciar registro de hoy'),
                  style: TextButton.styleFrom(foregroundColor: _blue),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() => Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color:               _blue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(Icons.water_drop_rounded, color: _blue, size: 26),
          ),
          const SizedBox(width: 11),
          const Text(
            'Aqua',
            style: TextStyle(
              color: _navy,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(Icons.wb_sunny_rounded, color: Color(0xFFF2A93B), size: 17),
                SizedBox(width: 6),
                Text(
                  'Tu día',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _buildWelcomeCard() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(21),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF168AAD), Color(0xFF52B7C7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: _blue.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pequeños sorbos,',
                    style: TextStyle(color: Colors.white, fontSize: 20),
                  ),
                  Text(
                    'grandes hábitos',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '¡Vas muy bien! Cuida de ti, un vaso a la vez.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.water_drop_rounded,
                color: Colors.white,
                size: 42,
              ),
            ),
          ],
        ),
      );

  Widget _buildProgressCard(double progress) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
                color: _navy.withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Tu hidratación',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'META  2 L',
                  style: TextStyle(
                    color: _blue.withValues(alpha: 0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: 148,
              height: 148,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 11,
                      strokeCap: StrokeCap.round,
                      backgroundColor: const Color(0xFFE7F3F6),
                      valueColor: const AlwaysStoppedAnimation<Color>(_blue),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_waterMl ml',
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'de 2.000 ml',
                        style: TextStyle(color: Color(0xFF8499A4), fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              progress >= 1
                  ? '¡Meta cumplida! Excelente trabajo 🎉'
                  : 'Llevas ${(progress * 100).round()}% de tu meta diaria',
              style: const TextStyle(
                color: _navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );

  Widget _buildAddButton(int amount) => OutlinedButton(
        onPressed: () => _addWater(amount),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          foregroundColor: _blue,
          backgroundColor: Colors.white,
          side: BorderSide(color: _blue.withValues(alpha: 0.18)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Text(
          '+$amount ml',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      );

  Widget _buildReminderCard() => Container(
        padding: const EdgeInsets.fromLTRB(16, 15, 11, 15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE5F0F3)),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                color: Color(0xFFEC9B32),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Recordatorio cada hora',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _supportsNotifications
                        ? 'Te avisamos aunque cierres la app'
                        : 'Disponible en Android y iPhone',
                    style: const TextStyle(
                      color: Color(0xFF8499A4),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (_updatingReminder)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              Switch.adaptive(
                value: _reminderEnabled,
                onChanged: _supportsNotifications ? _toggleReminder : null,
                activeThumbColor: _blue,
              ),
          ],
        ),
      );
}
