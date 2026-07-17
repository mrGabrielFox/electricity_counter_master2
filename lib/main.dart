// Импорт необходимых библиотек и модулей приложения
import 'package:electricity_counter_master2/model/background.dart';
import 'package:electricity_counter_master2/model/custom_user.dart';
import 'package:electricity_counter_master2/auth/auth_screen.dart';
import 'package:electricity_counter_master2/screens/dashboard_screen.dart';
import 'package:electricity_counter_master2/services/firebase_service.dart';
import 'package:electricity_counter_master2/services/state_manager.dart';
import 'package:electricity_counter_master2/services/telegram_service.dart';
import 'package:electricity_counter_master2/services/theme_provider.dart';
import 'package:electricity_counter_master2/widgets/telegram_safe_area.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

// Главная функция приложения - точка входа
Future<void> main() async {
  // Инициализация Flutter биндингов (обязательный шаг перед запуском приложения)
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Инициализация Firebase с конфигурацией из сгенерированных опций
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Настройка Firestore: включаем постоянное хранилище и неограниченный кэш
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (e) {
    // Обработка ошибок инициализации Firebase
    if (kDebugMode) {
      print("Firebase initialization error: $e");
    }
  }

  // Инициализация Telegram Web App если запущено в Telegram
  if (TelegramService.isWeb) {
    TelegramService.initTelegramWebApp();
  }

  // Запуск приложения с MultiProvider для управления состоянием
  runApp(
    MultiProvider(
      providers: [
        // Провайдер для управления темой приложения
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
        // Провайдер для управления состоянием приложения
        ChangeNotifierProvider(create: (context) => AppStateManager()),
        // Провайдер для работы с Firebase сервисами
        Provider(create: (context) => FirebaseService()),
      ],
      child: const MyApp(),
    ),
  );
}

// Основной виджет приложения
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final brightness =
            themeProvider.isDarkTheme ? Brightness.dark : Brightness.light;

        return CupertinoApp(
          title: 'Electricity Counter',
          theme: CupertinoThemeData(
            brightness: brightness,
            primaryColor: CupertinoColors.systemBlue,
            barBackgroundColor: brightness == Brightness.dark
                ? CupertinoColors.darkBackgroundGray
                : CupertinoColors.systemBackground,
            scaffoldBackgroundColor: brightness == Brightness.dark
                ? CupertinoColors.systemBackground.darkColor
                : CupertinoColors.systemBackground,
            textTheme: CupertinoTextThemeData(
              textStyle: TextStyle(
                color: brightness == Brightness.dark
                    ? CupertinoColors.white
                    : CupertinoColors.black,
              ),
              navTitleTextStyle: TextStyle(
                color: brightness == Brightness.dark
                    ? CupertinoColors.white
                    : CupertinoColors.black,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          home: WillPopScope(
            onWillPop: () async => false,
            child: TelegramSafeArea(
              enableBottom: true,
              enableTop: true,
              child: Background(
                isDarkTheme: themeProvider.isDarkTheme,
                child: const AuthWrapper(),
              ),
            ),
          ),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}

// Виджет-обертка для аутентификации
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Если в Telegram - показываем информацию о платформе
    if (TelegramService.isTelegramWebApp) {
      if (kDebugMode) {
        print(
            'Running in Telegram Web App on platform: ${TelegramService.getPlatform()}');
      }
      if (kDebugMode) {
        print('Init data: ${TelegramService.getInitData()}');
      }
    }

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Показываем индикатор загрузки во время ожидания
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CupertinoActivityIndicator());
        }

        // Если пользователь авторизован - загружаем его данные
        if (snapshot.hasData && snapshot.data != null) {
          return _UserDataLoader(uid: snapshot.data!.uid);
        } else {
          // Если не авторизован - показываем экран выбора способа входа
          return const AuthScreen();
        }
      },
    );
  }
}

// Приватный виджет для загрузки данных пользователя
class _UserDataLoader extends StatefulWidget {
  final String uid;

  const _UserDataLoader({required this.uid});

  @override
  State<_UserDataLoader> createState() => __UserDataLoaderState();
}

class __UserDataLoaderState extends State<_UserDataLoader> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CupertinoActivityIndicator());
        }

        if (snapshot.hasError) {
          if (kDebugMode) {
            print("User data error: ${snapshot.error}");
          }
          return _buildErrorWidget();
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _createDefaultUser(context);
        }

        try {
          final userData = snapshot.data!.data() as Map<String, dynamic>;
          final customUser = CustomUser.fromMap(userData);

          // ОТЛОЖЕННЫЙ ВЫЗОВ - после завершения построения
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final appState =
                Provider.of<AppStateManager>(context, listen: false);
            appState.setUser(customUser);
          });

          return DashboardScreen(user: customUser);
        } catch (e) {
          if (kDebugMode) {
            print("User parsing error: $e");
          }
          return _buildErrorWidget();
        }
      },
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            CupertinoIcons.exclamationmark_triangle,
            size: 64,
            color: CupertinoColors.systemRed,
          ),
          const SizedBox(height: 16),
          const Text(
            'Ошибка загрузки данных',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (TelegramService.isTelegramWebApp) ...[
            const SizedBox(height: 8),
            Text(
              'Платформа: ${TelegramService.getPlatform()}',
              style: TextStyle(
                fontSize: 12,
                color: CupertinoColors.systemGrey,
              ),
            ),
          ],
          const SizedBox(height: 8),
          CupertinoButton(
            onPressed: () => FirebaseAuth.instance.signOut(),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
  }

  Widget _createDefaultUser(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      FirebaseAuth.instance.signOut();
      return const AuthScreen();
    }

    final defaultUser = CustomUser(
      uid: currentUser.uid,
      name: "Имя",
      surname: "Фамилия",
      email: currentUser.email ?? 'user@example.com',
      phone: "Не указан",
      status: "Арендодатель",
      createdAt: DateTime.now(),
    );

    FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .set(defaultUser.toMap())
        // ignore: avoid_print
        .catchError((e) => print("Error creating user: $e"));

    // ОТЛОЖЕННЫЙ ВЫЗОВ - после завершения построения
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = Provider.of<AppStateManager>(context, listen: false);
      appState.setUser(defaultUser);
    });

    return DashboardScreen(user: defaultUser);
  }
}
