import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:yul_harakat/admob_service.dart';
import 'package:yul_harakat/screens/services/supabase_service.dart';

class RatingScreen extends StatefulWidget {
  final String username;
  const RatingScreen({super.key, required this.username});

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> leaderboard = [];
  int myRank = 0;
  int myScore = 0;
  bool isLoading = true;

  // Reklamalar
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  InterstitialAd? _interstitialAd;
  bool _hasShownEntryAd = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadBannerAd();
    _loadInterstitialAd();
    _showEntryAd();
    _loadData();
  }

  // Banner reklamani yuklash
  void _loadBannerAd() {
    _bannerAd = AdMobService.createBannerAd(
      onAdLoaded: (ad) {
        if (mounted) setState(() => _isBannerAdLoaded = true);
      },
      onAdFailedToLoad: (ad, error) {
        print('Banner ad failed: $error');
        ad.dispose();
      },
    );
    _bannerAd?.load();
  }

  // Interstitial reklamani yuklash
  Future<void> _loadInterstitialAd() async {
    final ad = await AdMobService.loadInterstitialAd();
    if (mounted) setState(() => _interstitialAd = ad);
  }

  // Reytingga kirganda reklama ko'rsatish
  Future<void> _showEntryAd() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (_interstitialAd != null && !_hasShownEntryAd && mounted) {
      _hasShownEntryAd = true;
      AdMobService.showInterstitialAd(
        _interstitialAd,
        onAdDismissed: () => _loadInterstitialAd(),
      );
    }
  }

  Future<void> _loadData() async {
    final data = await SupabaseService.getLeaderboard();
    final userRank = await SupabaseService.getUserRank(widget.username);
    final userScore = await SupabaseService.getUserScore(widget.username);

    if (mounted) {
      setState(() {
        leaderboard = data;
        myRank = userRank;
        myScore = userScore;
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Orqaga qaytishda reklama ko'rsatish
        if (_interstitialAd != null) {
          AdMobService.showInterstitialAd(
            _interstitialAd,
            onAdDismissed: () => Navigator.pop(context),
          );
          return false;
        }
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reyting', style: TextStyle(color: Colors.white)),
          backgroundColor: const Color(0xFF667eea),
          iconTheme: const IconThemeData(color: Colors.white),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: 'Top 100', icon: Icon(Icons.emoji_events_rounded)),
              Tab(text: 'Mening O\'rnim', icon: Icon(Icons.person_rounded)),
            ],
          ),
        ),
        body: Column(
          children: [
            // Banner reklama
            if (_isBannerAdLoaded && _bannerAd != null)
              Container(
                width: double.infinity,
                height: 60,
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: AdWidget(ad: _bannerAd!),
                ),
              ),

            // Content
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      controller: _tabController,
                      children: [_buildLeaderboardTab(), _buildMyRankTab()],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaderboardTab() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF667eea).withOpacity(0.1), Colors.white],
        ),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: leaderboard.length,
        itemBuilder: (context, index) {
          final user = leaderboard[index];
          final rank = index + 1;
          final isCurrentUser = user['username'] == widget.username;

          return _buildRankCard(
            rank: rank,
            username: user['username'],
            score: user['score'],
            isOnline: user['is_online'] ?? false,
            isCurrentUser: isCurrentUser,
          );
        },
      ),
    );
  }

  Widget _buildMyRankTab() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.amber.shade100, Colors.white],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Big rank display
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.amber.shade400, Colors.orange.shade600],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.amber.withOpacity(0.5),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      '#$myRank',
                      style: const TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Text(
                      'O\'RNINGIZ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // User info card
              Card(
                elevation: 12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.person_rounded,
                        size: 64,
                        color: Color(0xFF667eea),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.username,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 32),
                          const SizedBox(width: 8),
                          Text(
                            '$myScore ball',
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Motivational message
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.tips_and_updates, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        myRank <= 10
                            ? 'Ajoyib! Siz top 10 da!'
                            : myRank <= 50
                            ? 'Yaxshi natija! Davom eting!'
                            : 'Test topshirib, reytingni oshiring!',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRankCard({
    required int rank,
    required String username,
    required int score,
    required bool isOnline,
    required bool isCurrentUser,
  }) {
    Color rankColor = Colors.grey;
    IconData rankIcon = Icons.emoji_events_rounded;

    if (rank == 1) {
      rankColor = Colors.amber;
    } else if (rank == 2) {
      rankColor = Colors.grey.shade400;
    } else if (rank == 3) {
      rankColor = Colors.orange.shade700;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isCurrentUser ? 12 : 4,
      color: isCurrentUser ? Colors.blue.shade50 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isCurrentUser
            ? BorderSide(color: Colors.blue.shade300, width: 2)
            : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Rank
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: rank <= 3 ? rankColor : Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: rank <= 3
                    ? Icon(rankIcon, color: Colors.white, size: 24)
                    : Text(
                        '$rank',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 16),

            // Username
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          username,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isCurrentUser ? Colors.blue.shade900 : null,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isOnline) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (isCurrentUser)
                    const Text(
                      'Siz',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),

            // Score
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 20),
                const SizedBox(width: 8),
                Text(
                  '$score',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }
}
