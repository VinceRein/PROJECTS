import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_native_timezone/flutter_native_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:table_calendar/table_calendar.dart';

import 'models/task.dart';
import 'screens/about_us_screen.dart';
import 'screens/faq_screen.dart';

// Define the warm color palette from the design
const Color kPrimaryColor = Color(0xFFD9B48C); // warm beige
const Color kSecondaryColor = Color(0xFFF2D398); // light yellow
const Color kHeaderFooterColor =
    Color(0xFFFFF7E0); // lighter yellow for header/footer
const Color kAccentColor = Color(0xFF7A5C3B); // brown
const Color kBackgroundColor = Color(0xFFF9F1E7); // cream background
const Color kButtonColor = Color(0xFFD9B48C); // same as primary
const Color kButtonTextColor = Colors.white;

// Wavy background widget
class WavyBackground extends StatelessWidget {
  final Widget child;
  const WavyBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Stack(
        children: [
          CustomPaint(
            painter: _WavyPainter(Theme.of(context).colorScheme.primary),
            child: Container(),
          ),
          child,
        ],
      ),
    );
  }
}

class _WavyPainter extends CustomPainter {
  final Color color;

  _WavyPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // First (background) wave
    final paint1 = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final path1 = Path();
    path1.moveTo(0, size.height * 0.7);
    path1.quadraticBezierTo(
      size.width * 0.25,
      size.height * 0.6,
      size.width * 0.5,
      size.height * 0.7,
    );
    path1.quadraticBezierTo(
      size.width * 0.75,
      size.height * 0.8,
      size.width,
      size.height * 0.7,
    );
    path1.lineTo(size.width, size.height);
    path1.lineTo(0, size.height);
    path1.close();
    canvas.drawPath(path1, paint1);

    // Second (foreground) wave
    final paint2 = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    final path2 = Path();
    path2.moveTo(0, size.height * 0.75);
    path2.quadraticBezierTo(
      size.width * 0.20,
      size.height * 0.7,
      size.width * 0.5,
      size.height * 0.75,
    );
    path2.quadraticBezierTo(
      size.width * 0.80,
      size.height * 0.8,
      size.width,
      size.height * 0.75,
    );
    path2.lineTo(size.width, size.height);
    path2.lineTo(0, size.height);
    path2.close();
    canvas.drawPath(path2, paint2);

    // Third (top) wave
    final paint3 = Paint()
      ..color = color.withValues(alpha: 0.15)
      ..style = PaintingStyle.fill;

    final path3 = Path();
    path3.moveTo(0, size.height * 0.65);
    path3.quadraticBezierTo(
      size.width * 0.25,
      size.height * 0.55,
      size.width * 0.5,
      size.height * 0.65,
    );
    path3.quadraticBezierTo(
      size.width * 0.75,
      size.height * 0.75,
      size.width,
      size.height * 0.65,
    );
    path3.lineTo(size.width, size.height);
    path3.lineTo(0, size.height);
    path3.close();
    canvas.drawPath(path3, paint3);
  }

  @override
  bool shouldRepaint(covariant _WavyPainter oldDelegate) =>
      color != oldDelegate.color;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(TaskPriorityAdapter());
  Hive.registerAdapter(TaskCategoryAdapter());
  Hive.registerAdapter(TaskAdapter());
  // Open the box once here and keep it open for the app lifecycle
  await Hive.openBox<Task>('tasks');
  runApp(const TaskDashboardApp());
}

class TaskDashboardApp extends StatefulWidget {
  const TaskDashboardApp({super.key});

  @override
  State<TaskDashboardApp> createState() => _TaskDashboardAppState();
}

class _TaskDashboardAppState extends State<TaskDashboardApp> {
  ThemeMode _themeMode = ThemeMode.light;
  bool _notificationsEnabled = true;
  final GlobalKey<_TaskDashboardState> _taskDashboardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _themeMode = prefs.getBool('is_dark_mode') ?? false
          ? ThemeMode.dark
          : ThemeMode.light;
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    });
  }

  void _toggleTheme(bool isDark) async {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode', isDark);
  }

  void _setNotificationPreference(bool enabled) async {
    setState(() {
      _notificationsEnabled = enabled;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', enabled);
  }

  // Removed _testNotification method

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Schedify: Note Integration',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: kPrimaryColor,
        scaffoldBackgroundColor: kBackgroundColor,
        colorScheme: const ColorScheme.light(
          primary: kPrimaryColor,
          secondary: kSecondaryColor,
          surface: kBackgroundColor,
          onPrimary: kButtonTextColor,
          onSecondary: kAccentColor,
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: kAccentColor,
          ),
          headlineMedium: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: kAccentColor,
          ),
          titleLarge: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: kAccentColor,
          ),
          bodyLarge: TextStyle(fontSize: 16, color: kAccentColor),
          bodyMedium: TextStyle(fontSize: 14, color: kAccentColor),
          bodySmall: TextStyle(fontSize: 12, color: kAccentColor),
        ),
        cardTheme: CardThemeData(
          color: kHeaderFooterColor,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kButtonColor,
            foregroundColor: kButtonTextColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kSecondaryColor.withValues(alpha: 0.3),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          labelStyle: const TextStyle(color: kAccentColor),
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: kPrimaryColor,
          secondary: kSecondaryColor,
          surface: Colors.black,
          onPrimary: kButtonTextColor,
          onSecondary: kAccentColor,
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Colors.white,
          ),
          headlineMedium: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.white,
          ),
          titleLarge: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
          bodyLarge: TextStyle(fontSize: 16, color: Colors.white70),
          bodyMedium: TextStyle(fontSize: 14, color: Colors.white70),
          bodySmall: TextStyle(fontSize: 12, color: Colors.white70),
        ),
        cardColor: const Color(0xFF1E1E1E),
        cardTheme: CardThemeData(
          color: const Color(0xFF2A2A2A),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimaryColor,
            foregroundColor: kButtonTextColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF3D3D3D),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          labelStyle: const TextStyle(color: kAccentColor),
        ),
        useMaterial3: true,
      ),
      themeMode: _themeMode,
      home: Builder(
        builder: (context) => TaskDashboard(
          key: _taskDashboardKey,
          themeMode: _themeMode,
          onThemeChanged: _toggleTheme,
          notificationsEnabled: _notificationsEnabled,
          onNotificationsChanged: _setNotificationPreference,
          // Removed onTestNotification parameter from TaskDashboard instantiation
          onSettings: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SettingsScreen(
                  themeMode: _themeMode,
                  onThemeChanged: _toggleTheme,
                  notificationsEnabled: _notificationsEnabled,
                  onNotificationsChanged: _setNotificationPreference,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class TaskDashboard extends StatefulWidget {
  final VoidCallback onSettings;
  final ThemeMode themeMode;
  final ValueChanged<bool> onThemeChanged;
  final bool notificationsEnabled;
  final ValueChanged<bool> onNotificationsChanged;
  // Removed onTestNotification parameter from TaskDashboard

  const TaskDashboard({
    super.key,
    required this.onSettings,
    required this.themeMode,
    required this.onThemeChanged,
    required this.notificationsEnabled,
    required this.onNotificationsChanged,
  });

  @override
  State<TaskDashboard> createState() => _TaskDashboardState();
}

class _TaskDashboardState extends State<TaskDashboard>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late TabController _tabController;
  late FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin;
  late AndroidInitializationSettings initializationSettingsAndroid;
  late InitializationSettings initializationSettings;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _initializeNotifications();
    tz.initializeTimeZones();
    _initializeTimezone();
    _requestPermissions();
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        setState(() {});
        _checkForDueTasks();
      }
    });
  }

  Future<void> _initializeNotifications() async {
    flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
    initializationSettingsAndroid = const AndroidInitializationSettings(
      '@drawable/notification_icon',
    );
    initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );
    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  }

  Future<void> _initializeTimezone() async {
    // Use device's local timezone for accurate notification scheduling
    final String timeZoneName = await FlutterNativeTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneName));
    debugPrint('Timezone set to local: ${tz.local}');
  }

  Future<void> _requestPermissions() async {
    debugPrint('Requesting notification permissions...');
    try {
      // Request notification permissions
      final bool? notificationsGranted = await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      debugPrint('Notification permission granted: $notificationsGranted');

      if (notificationsGranted != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Notification permission is required for task reminders. Please grant it in app settings.',
              ),
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.only(top: 80, left: 10, right: 10),
            ),
          );
        }
        return;
      }

      final bool? exactAlarmsGranted = await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestExactAlarmsPermission();
      debugPrint('Exact alarm permission granted: $exactAlarmsGranted');

      // Create notification channel for Android 8+
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(AndroidNotificationChannel(
            'task_reminder',
            'Task Reminder',
            description: 'Reminds you of upcoming tasks',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
          ));

      debugPrint('Notification channel created');

      // Schedule notifications for existing tasks
      _scheduleNotificationsForExistingTasks();
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to set up notifications. Please try again.'),
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.only(top: 80, left: 10, right: 10),
          ),
        );
      }
    }
  }

  // Removed _testNotification and testNotification methods from TaskDashboard

  @override
  void dispose() {
    _tabController.dispose();
    _timer.cancel();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    return InkWell(
      onTap: () => _onItemTapped(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: _selectedIndex == index
                ? Theme.of(context).colorScheme.primary
                : Colors.grey,
          ),
          Text(
            label,
            style: TextStyle(
              color: _selectedIndex == index
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WavyBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'SCHEDIFY',
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(letterSpacing: 2.0),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: widget.onSettings,
            ),
          ],
        ),
        body: IndexedStack(
          index: _selectedIndex,
          children: [
            _buildDashboard(),
            _buildTaskList(),
            _buildCalendar(),
            _buildProgress(),
          ],
        ),
        bottomNavigationBar: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          color: Theme.of(context).colorScheme.surface,
          child: Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildNavItem(Icons.dashboard, 'Dashboard', 0),
                    _buildNavItem(Icons.list, 'Tasks', 1),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildNavItem(Icons.calendar_today, 'Calendar', 2),
                    _buildNavItem(Icons.bar_chart, 'Progress', 3),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: Theme.of(context).colorScheme.primary,
          onPressed: () => _showTaskDialog(context),
          child: const Icon(Icons.add, color: Colors.white),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      ),
    );
  }

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('EEEE, MMMM d').format(DateTime.now()),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 20),
          StreamBuilder(
            stream: Hive.box<Task>('tasks').watch(),
            builder: (context, snapshot) {
              final tasks = Hive.box<Task>('tasks').values.toList();
              final todayTasks =
                  tasks.where((task) => task.isDueToday).toList();
              final completedTasks =
                  tasks.where((task) => task.isCompleted).toList();
              final overdueTasks =
                  tasks.where((task) => task.isOverdue).toList();

              return IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Today',
                        todayTasks.length.toString(),
                        Icons.today,
                        const Color(0xFFB08D57),
                        onTap: () => setState(() {
                          _selectedIndex = 1;
                          _tabController.index = 1;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatCard(
                        'Completed',
                        completedTasks.length.toString(),
                        Icons.check_circle,
                        const Color(0xFF6A8A82),
                        onTap: () => setState(() {
                          _selectedIndex = 1;
                          _tabController.index = 3;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildStatCard(
                        'Overdue',
                        overdueTasks.length.toString(),
                        Icons.warning,
                        const Color(0xFFC97B63),
                        onTap: () => setState(() {
                          _selectedIndex = 1;
                          _tabController.index = 4;
                        }),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          Text('Recent Tasks', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          StreamBuilder(
            stream: Hive.box<Task>('tasks').watch(),
            builder: (context, snapshot) {
              final tasks = Hive.box<Task>('tasks').values.toList()
                ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
              final recentTasks = tasks.take(5).toList();

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: recentTasks.length,
                itemBuilder: (context, index) {
                  final task = recentTasks[index];
                  return Card(
                    child: ListTile(
                      onTap: () => _showTaskInfoDialog(context, task),
                      leading: Checkbox(
                        value: task.isCompleted,
                        onChanged: (value) => _toggleTaskCompletion(task),
                      ),
                      title: Text(
                        task.title,
                        overflow: TextOverflow.visible,
                        style: task.isCompleted
                            ? const TextStyle(
                                decoration: TextDecoration.lineThrough,
                              )
                            : null,
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (task.description.isNotEmpty)
                            Text(
                              task.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            task.dueDate != null
                                ? DateFormat('MMM d, y, hh:mm a')
                                    .format(task.dueDate!)
                                : 'No due date',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (task.isOverdue) ...[
                            Icon(
                              Icons.warning,
                              color: Colors.orange.shade800,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Icon(
                            task.priority == TaskPriority.high
                                ? Icons.keyboard_double_arrow_up
                                : task.priority == TaskPriority.medium
                                    ? Icons.keyboard_arrow_up
                                    : Icons.remove,
                            color: task.priority == TaskPriority.high
                                ? Colors.red
                                : task.priority == TaskPriority.medium
                                    ? Colors.orange
                                    : Colors.blueGrey,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList() {
    return Column(
      children: [
        Container(
          color: Theme.of(context).colorScheme.surface,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabs: const [
              Tab(text: 'All'),
              Tab(text: 'Today'),
              Tab(text: 'Pending'),
              Tab(text: 'Completed'),
              Tab(text: 'Overdue'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildTaskListView(),
              _buildTaskListView(filter: 'today'),
              _buildTaskListView(filter: 'pending'),
              _buildTaskListView(filter: 'completed'),
              _buildTaskListView(filter: 'overdue'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTaskListView({String? filter}) {
    return StreamBuilder(
      stream: Hive.box<Task>('tasks').watch(),
      builder: (context, snapshot) {
        final tasks = Hive.box<Task>('tasks').values.toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        List<Task> filteredTasks;
        switch (filter) {
          case 'today':
            filteredTasks = tasks.where((task) => task.isDueToday).toList();
            break;
          case 'pending':
            filteredTasks = tasks.where((task) => !task.isCompleted).toList();
            break;
          case 'completed':
            filteredTasks = tasks.where((task) => task.isCompleted).toList();
            break;
          case 'overdue':
            filteredTasks = tasks.where((task) => task.isOverdue).toList();
            break;
          default:
            filteredTasks = tasks;
        }

        return ListView.builder(
          itemCount: filteredTasks.length,
          itemBuilder: (context, index) {
            final task = filteredTasks[index];
            return Card(
              child: ListTile(
                onTap: () => _showTaskInfoDialog(context, task),
                leading: Checkbox(
                  value: task.isCompleted,
                  onChanged: (value) => _toggleTaskCompletion(task),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        task.title,
                        overflow: TextOverflow.visible,
                        style: task.isCompleted
                            ? const TextStyle(
                                decoration: TextDecoration.lineThrough,
                              )
                            : null,
                      ),
                    ),
                    if (task.isOverdue) ...[
                      const SizedBox(width: 8),
                      Icon(
                        Icons.warning,
                        color: Colors.orange.shade800,
                        size: 16,
                      ),
                    ],
                    const SizedBox(width: 8),
                    Icon(
                      task.priority == TaskPriority.high
                          ? Icons.keyboard_double_arrow_up
                          : task.priority == TaskPriority.medium
                              ? Icons.keyboard_arrow_up
                              : Icons.remove,
                      color: task.priority == TaskPriority.high
                          ? Colors.red
                          : task.priority == TaskPriority.medium
                              ? Colors.orange
                              : Colors.blueGrey,
                      size: 16,
                    ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (task.description.isNotEmpty)
                      Text(
                        task.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      task.dueDate != null
                          ? DateFormat('MMM d, y, hh:mm a')
                              .format(task.dueDate!)
                          : 'No due date',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _showTaskDialog(context, task: task);
                    } else if (value == 'delete') {
                      _deleteTask(task);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete),
                          SizedBox(width: 8),
                          Text('Delete'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();

  List<Task> _getTasksForDay(DateTime day) {
    final tasks = Hive.box<Task>('tasks').values.toList();
    return tasks.where((task) {
      if (task.dueDate == null) return false;
      return task.dueDate!.year == day.year &&
          task.dueDate!.month == day.month &&
          task.dueDate!.day == day.day;
    }).toList();
  }

  Widget _buildCalendar() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: isDarkMode ? const Color(0xFF2A2A2A) : kHeaderFooterColor,
              borderRadius: BorderRadius.circular(16.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8.0,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TableCalendar<Task>(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2030, 12, 31),
              focusedDay: _focusedDay,
              headerStyle: HeaderStyle(
                formatButtonVisible: false,
                titleCentered: true,
                titleTextFormatter: (date, locale) =>
                    DateFormat.yMMMM(locale).format(date),
                titleTextStyle:
                    Theme.of(context).textTheme.titleLarge!.copyWith(
                          color: isDarkMode ? Colors.white : kAccentColor,
                        ),
                leftChevronIcon: Icon(
                  Icons.chevron_left,
                  color: isDarkMode ? Colors.white70 : kAccentColor,
                ),
                rightChevronIcon: Icon(
                  Icons.chevron_right,
                  color: isDarkMode ? Colors.white70 : kAccentColor,
                ),
              ),
              daysOfWeekStyle: DaysOfWeekStyle(
                weekdayStyle: TextStyle(
                  color: isDarkMode ? Colors.white70 : kAccentColor,
                ),
                weekendStyle: TextStyle(
                  color: isDarkMode ? Colors.white70 : kAccentColor,
                ),
              ),
              selectedDayPredicate: (day) {
                return isSameDay(_selectedDay, day);
              },
              eventLoader: _getTasksForDay,
              calendarStyle: CalendarStyle(
                outsideTextStyle: TextStyle(
                  color: isDarkMode
                      ? Colors.grey.withValues(alpha: 0.4)
                      : Colors.grey.withValues(alpha: 0.6),
                ),
                todayDecoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                selectedDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                markerDecoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary,
                  shape: BoxShape.circle,
                ),
                defaultTextStyle: TextStyle(
                  color: isDarkMode ? Colors.white : kAccentColor,
                ),
                weekendTextStyle: TextStyle(
                  color: isDarkMode ? Colors.white70 : kAccentColor,
                ),
                todayTextStyle: TextStyle(
                  color: isDarkMode ? Colors.white : kAccentColor,
                  fontWeight: FontWeight.bold,
                ),
                selectedTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
            ),
          ), // Container
          const SizedBox(height: 8),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: Hive.box<Task>('tasks').listenable(),
              builder: (context, Box<Task> box, _) {
                final tasks = _selectedDay == null
                    ? <Task>[]
                    : _getTasksForDay(_selectedDay!);
                tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
                if (tasks.isEmpty) {
                  return const Center(child: Text('No tasks for this day.'));
                }
                return ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return Card(
                      child: ListTile(
                        leading: Checkbox(
                          value: task.isCompleted,
                          onChanged: (value) {
                            _toggleTaskCompletion(task);
                          },
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                task.title,
                                overflow: TextOverflow.visible,
                                style: task.isCompleted
                                    ? const TextStyle(
                                        decoration: TextDecoration.lineThrough,
                                      )
                                    : null,
                              ),
                            ),
                            if (task.isOverdue) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.warning,
                                color: Colors.orange.shade800,
                                size: 16,
                              ),
                            ],
                            const SizedBox(width: 8),
                            Icon(
                              task.priority == TaskPriority.high
                                  ? Icons.keyboard_double_arrow_up
                                  : task.priority == TaskPriority.medium
                                      ? Icons.keyboard_arrow_up
                                      : Icons.remove,
                              color: task.priority == TaskPriority.high
                                  ? Colors.red
                                  : task.priority == TaskPriority.medium
                                      ? Colors.orange
                                      : Colors.blueGrey,
                              size: 16,
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (task.description.isNotEmpty)
                              Text(
                                task.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            Text(
                              task.dueDate != null
                                  ? DateFormat('MMM d, y, hh:mm a')
                                      .format(task.dueDate!)
                                  : 'No due date',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _showTaskDialog(context, task: task);
                            } else if (value == 'delete') {
                              _deleteTask(task);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete),
                                  SizedBox(width: 8),
                                  Text('Delete'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Widget _buildProgress() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'Task Progress',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 20),
          StreamBuilder(
            stream: Hive.box<Task>('tasks').watch(),
            builder: (context, snapshot) {
              final tasks = Hive.box<Task>('tasks').values.toList();
              final completedTasks =
                  tasks.where((task) => task.isCompleted).toList();
              final pendingTasks =
                  tasks.where((task) => !task.isCompleted).toList();
              final progress =
                  tasks.isNotEmpty ? completedTasks.length / tasks.length : 0.0;

              return Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          Text(
                            'Overall Progress',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 150,
                            width: 150,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 12,
                                  backgroundColor:
                                      Colors.grey.withValues(alpha: 0.3),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                Center(
                                  child: Text(
                                    '${(progress * 100).round()}%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            '${completedTasks.length} of ${tasks.length} tasks completed',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const Divider(
                            height: 40,
                            thickness: 1,
                            indent: 20,
                            endIndent: 20,
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildProgressStat(
                                'Total',
                                tasks.length,
                                Icons.list_alt,
                              ),
                              _buildProgressStat(
                                'Completed',
                                completedTasks.length,
                                Icons.check_circle_outline,
                              ),
                              _buildProgressStat(
                                'Pending',
                                pendingTasks.length,
                                Icons.hourglass_empty,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _buildWeeklyCompletionChart(completedTasks),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCompletionChart(List<Task> completedTasks) {
    final today = _normalizeDate(DateTime.now());
    final weekStart = today.subtract(const Duration(days: 6));
    final Map<DateTime, int> weeklyCompletions = {
      for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i)): 0
    };

    for (final task in completedTasks) {
      if (task.completedAt != null) {
        final completedDay = _normalizeDate(task.completedAt!);
        if (weeklyCompletions.containsKey(completedDay)) {
          weeklyCompletions[completedDay] =
              weeklyCompletions[completedDay]! + 1;
        }
      }
    }

    final maxCompletions =
        weeklyCompletions.values.fold(0, (max, v) => v > max ? v : max);

    final dayLabels = weeklyCompletions.keys
        .map((date) => DateFormat('E').format(date))
        .toList();
    final completionCounts = weeklyCompletions.values.toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly Completion',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 20),
            if (maxCompletions == 0)
              const SizedBox(
                height: 150,
                child: Center(
                  child: Text('No tasks completed this week.'),
                ),
              )
            else
              SizedBox(
                height: 150,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(7, (index) {
                    final count = completionCounts[index];
                    final dayLabel = dayLabels[index];
                    final barHeight = (count / maxCompletions) * 100.0;

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          count.toString(),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: barHeight,
                          width: 20,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          dayLabel,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressStat(String label, int count, IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          count.toString(),
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color,
      {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [color.withValues(alpha: 0.7), color],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 32, color: Colors.white),
                const Spacer(),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.white),
                  softWrap: false,
                  overflow: TextOverflow.visible,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showTaskDialog(BuildContext context, {Task? task}) async {
    await showDialog(
      context: context,
      builder: (context) => TaskDialog(
        task: task,
        onSave: (newTask) {
          if (task != null) {
            _updateTask(task, newTask);
          } else {
            _addTask(newTask);
          }
        },
      ),
    );
  }

  void _addTask(Task task) {
    final box = Hive.box<Task>('tasks');
    box.add(task);
    _scheduleNotification(task);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Task added successfully'),
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.only(top: 80, left: 10, right: 10),
        ),
      );
    }
  }

  void _updateTask(Task oldTask, Task newTask) {
    final box = Hive.box<Task>('tasks');
    final index = box.values.toList().indexOf(oldTask);
    if (index != -1) {
      box.putAt(index, newTask);
      _scheduleNotification(newTask);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task updated successfully'),
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.only(top: 80, left: 10, right: 10),
          ),
        );
      }
    }
  }

  void _deleteTask(Task task) {
    final box = Hive.box<Task>('tasks');
    final index = box.values.toList().indexOf(task);
    if (index != -1) {
      box.deleteAt(index);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task deleted successfully'),
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.only(top: 80, left: 10, right: 10),
          ),
        );
      }
    }
  }

  void _toggleTaskCompletion(Task task) {
    final updatedTask = Task(
      id: task.id,
      title: task.title,
      description: task.description,
      dueDate: task.dueDate,
      priority: task.priority,
      category: task.category,
      isCompleted: !task.isCompleted,
      createdAt: task.createdAt,
      completedAt: !task.isCompleted ? DateTime.now() : null,
    );
    _updateTask(task, updatedTask);
  }

  void _scheduleNotification(Task task) async {
    debugPrint('Scheduling notification for task: ${task.title}');
    debugPrint('Notifications enabled: ${widget.notificationsEnabled}');
    if (!widget.notificationsEnabled) {
      debugPrint('Notifications disabled, skipping');
      return;
    }
    if (task.dueDate == null) {
      debugPrint('No due date, skipping');
      return;
    }
    if (task.dueDate!.isBefore(DateTime.now())) {
      debugPrint('Due date is in the past: ${task.dueDate}, skipping');
      return;
    }
    debugPrint('Due date: ${task.dueDate}');
    debugPrint('Current time: ${DateTime.now()}');
    debugPrint('Local timezone: ${tz.local}');

    try {
      // Check if exact alarm permission is granted
      final hasExactAlarmPermission = await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.canScheduleExactNotifications();
      debugPrint('Has exact alarm permission: $hasExactAlarmPermission');
      if (hasExactAlarmPermission != true) {
        debugPrint('Exact alarm permission not granted or unknown');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Please grant exact alarm permission in app settings to receive notifications.',
              ),
              behavior: SnackBarBehavior.floating,
              margin: EdgeInsets.only(top: 80, left: 10, right: 10),
            ),
          );
        }
        return;
      }

      final AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
        'task_reminder',
        'Task Reminder',
        channelDescription: 'Reminds you of upcoming tasks',
        importance: Importance.max,
        priority: Priority.high,
        showWhen: false,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
      );
      final NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
      );

      final dueDate = task.dueDate!;
      final scheduledTime = tz.TZDateTime.from(dueDate, tz.local);
      debugPrint('Scheduled time: $scheduledTime');

      await flutterLocalNotificationsPlugin.zonedSchedule(
        task.id.hashCode,
        'Task Reminder',
        'Don\'t forget: ${task.title}',
        scheduledTime,
        platformChannelSpecifics,
        androidScheduleMode: AndroidScheduleMode.exact,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('Notification scheduled successfully');
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Failed to schedule notification. Check permissions.'),
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.only(top: 80, left: 10, right: 10),
          ),
        );
      }
    }
  }

  void _scheduleNotificationsForExistingTasks() {
    final tasks = Hive.box<Task>('tasks').values.toList();
    for (final task in tasks) {
      if (!task.isCompleted && task.dueDate != null) {
        _scheduleNotification(task);
      }
    }
  }

  void _checkForDueTasks() async {
    final tasks = Hive.box<Task>('tasks').values.toList();
    final now = DateTime.now();
    for (final task in tasks) {
      if (task.dueDate != null &&
          task.dueDate!.isAfter(now) &&
          task.dueDate!.isBefore(now.add(const Duration(minutes: 1))) &&
          !task.isCompleted) {
        final AndroidNotificationDetails androidPlatformChannelSpecifics =
            AndroidNotificationDetails(
          'task_reminder',
          'Task Reminder',
          channelDescription: 'Reminds you of upcoming tasks',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: false,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
        );
        final NotificationDetails platformChannelSpecifics =
            NotificationDetails(
          android: androidPlatformChannelSpecifics,
        );
        await flutterLocalNotificationsPlugin.show(
          task.id.hashCode,
          'Task Reminder',
          'Don\'t forget: ${task.title}',
          platformChannelSpecifics,
        );
      }
    }
  }

  void _showTaskInfoDialog(BuildContext context, Task task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(task.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (task.description.isNotEmpty) ...[
                Text(
                  'Description:',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(task.description),
                const SizedBox(height: 16),
              ],
              Text(
                'Due Date:',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                task.dueDate != null
                    ? DateFormat('MMM d, y, hh:mm a').format(task.dueDate!)
                    : 'No due date',
              ),
              const SizedBox(height: 16),
              Text(
                'Priority:',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    task.priority == TaskPriority.high
                        ? Icons.keyboard_double_arrow_up
                        : task.priority == TaskPriority.medium
                            ? Icons.keyboard_arrow_up
                            : Icons.remove,
                    color: task.priority == TaskPriority.high
                        ? Colors.red
                        : task.priority == TaskPriority.medium
                            ? Colors.orange
                            : Colors.blueGrey,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(task.priority.name.toUpperCase()),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Category:',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(task.category.name.toUpperCase()),
              const SizedBox(height: 16),
              Text(
                'Status:',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(task.isCompleted ? 'Completed' : 'Pending'),
              if (task.completedAt != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Completed At: ${DateFormat('MMM d, y, hh:mm a').format(task.completedAt!)}',
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Created At:',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(DateFormat('MMM d, y, hh:mm a').format(task.createdAt)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class TaskDialog extends StatefulWidget {
  final Task? task;
  final Function(Task) onSave;

  const TaskDialog({super.key, this.task, required this.onSave});

  @override
  State<TaskDialog> createState() => _TaskDialogState();
}

class _TaskDialogState extends State<TaskDialog> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TaskPriority _priority;
  late TaskCategory _category;
  late TimeOfDay _time;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.task?.dueDate;
    _titleController = TextEditingController(text: widget.task?.title ?? '');
    _descriptionController = TextEditingController(
      text: widget.task?.description ?? '',
    );
    _priority = widget.task?.priority ?? TaskPriority.medium;
    _category = widget.task?.category ?? TaskCategory.important;
    _time = widget.task != null && widget.task!.dueDate != null
        ? TimeOfDay.fromDateTime(widget.task!.dueDate!)
        : TimeOfDay.now();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.task == null ? 'Add Task' : 'Edit Task'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<TaskPriority>(
              initialValue: _priority,
              decoration: const InputDecoration(
                labelText: 'Priority',
                border: OutlineInputBorder(),
              ),
              items: TaskPriority.values.map((priority) {
                return DropdownMenuItem(
                  value: priority,
                  child: Row(
                    children: [
                      Icon(
                        priority == TaskPriority.high
                            ? Icons.keyboard_double_arrow_up
                            : priority == TaskPriority.medium
                                ? Icons.keyboard_arrow_up
                                : Icons.remove,
                        color: priority == TaskPriority.high
                            ? Colors.red
                            : priority == TaskPriority.medium
                                ? Colors.orange
                                : Colors.blueGrey,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(priority.name.toUpperCase()),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _priority = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<TaskCategory>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: TaskCategory.values.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category.name.toUpperCase()),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _category = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Due Date'),
              subtitle: Text(
                DateFormat('MMM d, y').format(_selectedDate ?? DateTime.now()),
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final pickedDate = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate ?? DateTime.now(),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (pickedDate != null) {
                  setState(() {
                    _selectedDate = pickedDate;
                  });
                }
              },
            ),
            ListTile(
              title: const Text('Time'),
              subtitle: Text(_time.format(context)),
              trailing: const Icon(Icons.access_time),
              onTap: () async {
                final pickedTime = await showTimePicker(
                  context: context,
                  initialTime: _time,
                );
                if (pickedTime != null) {
                  setState(() {
                    _time = pickedTime;
                  });
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _saveTask, child: const Text('Save')),
      ],
    );
  }

  DateTime? _selectedDate;

  void _saveTask() {
    if (_titleController.text.isEmpty) return;

    final dueDate = DateTime(
      _selectedDate?.year ?? DateTime.now().year,
      _selectedDate?.month ?? DateTime.now().month,
      _selectedDate?.day ?? DateTime.now().day,
      _time.hour,
      _time.minute,
    );

    final task = Task(
      id: widget.task?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text,
      description: _descriptionController.text,
      dueDate: dueDate,
      priority: _priority,
      category: _category,
      isCompleted: widget.task?.isCompleted ?? false,
      createdAt: widget.task?.createdAt ?? DateTime.now(),
      completedAt: widget.task?.completedAt,
    );

    widget.onSave(task);
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}

class SettingsScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<bool> onThemeChanged;
  final bool notificationsEnabled;
  final ValueChanged<bool> onNotificationsChanged;

  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
    required this.notificationsEnabled,
    required this.onNotificationsChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), centerTitle: true),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Dark Mode'),
            value: widget.themeMode == ThemeMode.dark,
            onChanged: widget.onThemeChanged,
          ),
          SwitchListTile(
            title: const Text('Notifications'),
            value: widget.notificationsEnabled,
            onChanged: widget.onNotificationsChanged,
          ),
          ListTile(
            title: const Text('About Us'),
            trailing: const Icon(Icons.info),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutUsScreen()),
              );
            },
          ),
          ListTile(
            title: const Text('FAQ'),
            trailing: const Icon(Icons.help),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FaqScreen()),
              );
            },
          ),
          ListTile(
            title: const Text('Clear All Tasks'),
            trailing: const Icon(Icons.delete_forever),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Clear All Tasks'),
                  content: const Text(
                    'Are you sure you want to delete all tasks? This action cannot be undone.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () {
                        Hive.box<Task>('tasks').clear();
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('All tasks cleared'),
                            behavior: SnackBarBehavior.floating,
                            margin:
                                EdgeInsets.only(top: 80, left: 10, right: 10),
                          ),
                        );
                      },
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
