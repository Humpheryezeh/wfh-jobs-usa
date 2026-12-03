import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'models/job_listing.dart';
import 'screens/home_feed_screen.dart';
import 'screens/saved_jobs_screen.dart';
import 'screens/settings_screen.dart';
import 'services/ad_service.dart';
import 'services/job_api_service.dart';
import 'widgets/banner_ad_widget.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MobileAds.instance.initialize();
  AdService.instance.loadInterstitial();
  runApp(const WfhJobsApp());
}

class WfhJobsApp extends StatelessWidget {
  const WfhJobsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Work From Home Jobs USA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const MainShellScreen(),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  final JobApiService _apiService = JobApiService();
  int _currentIndex = 0;
  Set<String> _savedIds = {};
  int _savedRefreshKey = 0;

  static const List<String> _titles = [
    'WFH & Entry Jobs USA',
    'Saved Jobs',
    'Privacy & Info',
  ];

  @override
  void initState() {
    super.initState();
    _refreshSavedIds();
  }

  Future<void> _refreshSavedIds() async {
    final ids = await _apiService.getSavedJobIds();
    if (!mounted) return;
    setState(() {
      _savedIds = ids;
      _savedRefreshKey++;
    });
  }

  Future<void> _handleToggleSave(JobListing job) async {
    await _apiService.toggleSaveJob(job);
    await _refreshSavedIds();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeFeedScreen(
        savedIds: _savedIds,
        onToggleSave: _handleToggleSave,
      ),
      SavedJobsScreen(
        key: ValueKey(_savedRefreshKey),
        onSavedChanged: _refreshSavedIds,
      ),
      const SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
      ),
      body: Column(
        children: [
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: screens,
            ),
          ),
          const BannerAdWidget(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          if (index == 1) {
            _refreshSavedIds();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.work_outline),
            selectedIcon: Icon(Icons.work),
            label: 'Jobs',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.info_outline),
            selectedIcon: Icon(Icons.info),
            label: 'Info',
          ),
        ],
      ),
    );
  }
}
