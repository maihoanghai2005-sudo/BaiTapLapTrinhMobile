import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'core/database/news_cache_database.dart';
import 'core/firebase/firebase_service.dart';
import 'core/network/api_client.dart';
import 'core/notifications/app_notification_service.dart';
import 'core/storage/secure_token_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'data/datasources/firestore_data_source.dart';
import 'data/models/student.dart';
import 'data/repositories/attendance_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/exam_repository.dart';
import 'data/repositories/grade_repository.dart';
import 'data/repositories/news_repository.dart';
import 'data/repositories/schedule_repository.dart';
import 'features/auth/presentation/login_page.dart';
import 'features/news/presentation/news_page.dart';
import 'shared/widgets/main_shell.dart';

class EHutechApp extends StatefulWidget {
  const EHutechApp({
    super.key,
    this.tokenStorage,
    this.newsCacheDatabase,
    this.httpClient,
    this.baseUrl,
    this.urlLauncher,
    this.nowProvider,
    this.notificationService,
    this.enableQrCamera = true,
  });

  final TokenStorage? tokenStorage;
  final NewsCacheStore? newsCacheDatabase;
  final http.Client? httpClient;
  final String? baseUrl;
  final ArticleUrlLauncher? urlLauncher;
  final DateTime Function()? nowProvider;
  final AppNotificationService? notificationService;
  final bool enableQrCamera;

  @override
  State<EHutechApp> createState() => _EHutechAppState();
}

class _EHutechAppState extends State<EHutechApp> {
  final ThemeController _themeController = ThemeController();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  late final TokenStorage _tokenStorage;
  late final NewsCacheStore _newsCacheDatabase;
  late final ApiClient _apiClient;
  late final FirestoreDataSource? _firestoreDataSource;
  late final AuthRepository _authRepository;
  late final NewsRepository _newsRepository;
  late final ScheduleRepository _scheduleRepository;
  late final ExamRepository _examRepository;
  late final AttendanceRepository _attendanceRepository;
  late final GradeRepository _gradeRepository;
  late final AppNotificationService _notificationService;

  bool _isRestoringSession = true;
  Student? _currentStudent;
  String? _loginMessage;
  int _sessionGeneration = 0;

  @override
  void initState() {
    super.initState();
    _tokenStorage = widget.tokenStorage ?? SecureTokenStorage();
    _newsCacheDatabase = widget.newsCacheDatabase ?? NewsCacheDatabase();
    _apiClient = ApiClient(
      tokenStorage: _tokenStorage,
      httpClient: widget.httpClient,
      baseUrl: widget.baseUrl,
    );
    final firestore = FirebaseService.firestore;
    _firestoreDataSource = firestore != null
        ? FirestoreDataSource(
            firestore: firestore,
            tokenStorage: _tokenStorage,
            onUnauthorized: _handleUnauthorized,
          )
        : null;

    _authRepository = AuthRepository(
      apiClient: _apiClient,
      tokenStorage: _tokenStorage,
      newsCacheDatabase: _newsCacheDatabase,
      firestoreDataSource: _firestoreDataSource,
    );
    _newsRepository = NewsRepository(
      apiClient: _apiClient,
      cacheDatabase: _newsCacheDatabase,
      firestoreDataSource: _firestoreDataSource,
    );
    _scheduleRepository = ScheduleRepository(
      apiClient: _apiClient,
      firestoreDataSource: _firestoreDataSource,
    );
    _examRepository = ExamRepository(
      apiClient: _apiClient,
      firestoreDataSource: _firestoreDataSource,
    );
    _attendanceRepository = AttendanceRepository(
      apiClient: _apiClient,
      firestoreDataSource: _firestoreDataSource,
    );
    _gradeRepository = GradeRepository(
      apiClient: _apiClient,
      firestoreDataSource: _firestoreDataSource,
    );
    _notificationService =
        widget.notificationService ?? AppNotificationService();

    // Xử lý lỗi HTTP 401 tập trung từ ApiClient: quay về màn hình đăng nhập
    _apiClient.setUnauthorizedHandler(_handleUnauthorized);
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final restored = await _authRepository.restoreSession();
    if (!mounted) return;
    setState(() {
      _currentStudent = restored;
      _isRestoringSession = false;
    });
  }

  void _handleUnauthorized(String message) {
    if (!mounted) return;
    _notificationService.clearAll();
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _currentStudent = null;
      _loginMessage = message;
      _sessionGeneration++;
    });
  }

  void _handleLoginSuccess(Student student) {
    setState(() {
      _currentStudent = student;
      _loginMessage = null;
      _sessionGeneration++;
    });
  }

  Future<void> _handleLogout() async {
    await _authRepository.logout();
    _notificationService.clearAll();
    if (!mounted) return;
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    setState(() {
      _currentStudent = null;
      _loginMessage = null;
      _sessionGeneration++;
    });
  }

  @override
  void dispose() {
    _apiClient.setUnauthorizedHandler(null);
    _firestoreDataSource?.onUnauthorized = null;
    if (widget.httpClient == null) {
      _apiClient.dispose();
    }
    if (widget.newsCacheDatabase == null) {
      _newsCacheDatabase.close();
    }
    if (widget.notificationService == null) {
      _notificationService.dispose();
    }
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeController,
      builder: (context, themeMode, _) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'E-Hutech',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    if (_isRestoringSession) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text('Đang kiểm tra phiên đăng nhập...'),
            ],
          ),
        ),
      );
    }

    final student = _currentStudent;
    if (student == null) {
      return LoginPage(
        key: ValueKey('login_$_sessionGeneration'),
        authRepository: _authRepository,
        onLoginSuccess: _handleLoginSuccess,
        initialErrorMessage: _loginMessage,
      );
    }

    return MainShell(
      key: ValueKey('shell_${student.studentId}_$_sessionGeneration'),
      student: student,
      apiClient: _apiClient,
      authRepository: _authRepository,
      newsRepository: _newsRepository,
      scheduleRepository: _scheduleRepository,
      examRepository: _examRepository,
      attendanceRepository: _attendanceRepository,
      gradeRepository: _gradeRepository,
      notificationService: _notificationService,
      themeController: _themeController,
      onLogout: _handleLogout,
      urlLauncher: widget.urlLauncher,
      nowProvider: widget.nowProvider,
      enableQrCamera: widget.enableQrCamera,
    );
  }
}
