import 'package:flutter/material.dart';
import 'models/report_model.dart';
import 'screens/home_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/report_screen.dart';
import 'services/api_config.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'screens/auth/login_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.instance.restoreSession();
  runApp(const SafeEduUserApp());
}

class SafeEduUserApp extends StatelessWidget {
  const SafeEduUserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SafeEdu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: AuthService.instance.isLoggedIn
          ? const MainNavigationShell()
          : const LoginScreen(),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  // Student reports state
  List<PengaduanModel> _reports = [];
  int? _totalReports;
  int _reportPage = 1;
  bool _hasMoreReports = true;
  bool _isLoadingMoreReports = false;
  bool _isFetchingReports = false;

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  Future<void> _fetchReports({bool loadMore = false}) async {
    final userId = AuthService.instance.userId;
    if (userId == null) return;
    if (_isFetchingReports ||
        (loadMore && (_isLoadingMoreReports || !_hasMoreReports))) {
      return;
    }

    final requestedPage = loadMore ? _reportPage + 1 : 1;
    _isFetchingReports = true;
    if (loadMore) {
      setState(() => _isLoadingMoreReports = true);
    }

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/pengaduan').replace(
        queryParameters: {
          'user_id': '$userId',
          'paginate': '1',
          'page': '$requestedPage',
          'per_page': '10',
        },
      );
      final res = await http.get(uri);
      if (res.statusCode == 200 && mounted) {
        final data = json.decode(res.body);
        if (data['success'] == true) {
          final List<dynamic> list = data['data'];
          setState(() {
            final reports =
                list.map((item) => PengaduanModel.fromMap(item)).toList();
            if (loadMore) {
              _reports = [..._reports, ...reports];
            } else {
              _reports = reports;
            }
            _reportPage = requestedPage;
            _hasMoreReports = data['pagination']?['has_more'] == true;
            _totalReports = data['pagination']?['total'] as int?;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching reports: $e');
    } finally {
      _isFetchingReports = false;
      if (loadMore && mounted) {
        setState(() => _isLoadingMoreReports = false);
      }
    }
  }

  void _handleNewReport(PengaduanModel report) {
    _fetchReports();
    setState(() {
      _currentIndex = 2; // Auto switch to Profile / History tab
    });
  }

  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeScreen(onNavigateToTab: _switchTab),
      ReportScreen(
        onReportSubmitted: _handleNewReport,
        existingReports: _reports,
      ),
      ProfileScreen(
        userReports: _reports,
        totalReportCount: _totalReports,
        onRefresh: () => _fetchReports(),
        onLoadMore: () => _fetchReports(loadMore: true),
        hasMoreReports: _hasMoreReports,
        isLoadingMoreReports: _isLoadingMoreReports,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _switchTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline_rounded),
            selectedIcon: Icon(Icons.add_circle_rounded),
            label: 'Pelaporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
