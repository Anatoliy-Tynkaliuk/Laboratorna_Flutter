import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const FootballApp());

class League {
  const League(this.code, this.name, {this.hasTable = true});

  final String code;
  final String name;
  final bool hasTable;
}

const leagues = [
  League('bl1', 'Бундесліга'),
  League('bl2', 'Друга Бундесліга'),
  League('pl', 'Прем’єр-ліга (Англія)'),
  League('la1', 'Ла Ліга (Іспанія)'),
  League('ucl', 'Ліга чемпіонів', hasTable: false),
];

class AppColors {
  static const background = Color(0xFFF3F5F7);
  static const surface = Colors.white;
  static const surfaceSoft = Color(0xFFF8FAFC);
  static const border = Color(0xFFE5E7EB);
  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF6B7280);
  static const accent = Color(0xFF2563EB);
  static const accentSoft = Color(0xFFE8F0FF);
  static const success = Color(0xFF16A34A);
  static const danger = Color(0xFFDC2626);
  static const warning = Color(0xFFF59E0B);
}

class FootballApi {
  static const root = 'https://api.openligadb.de';
  static const season = 2026;

  static Future<dynamic> get(String path) async {
    final response = await http
        .get(Uri.parse('$root/$path'))
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }

    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  static Future<List<dynamic>> matches(League league) async =>
      List<dynamic>.from(await get('getmatchdata/${league.code}/$season'));

  static Future<List<dynamic>> table(League league) async =>
      List<dynamic>.from(await get('getbltable/${league.code}/$season'));

  static Future<Map<String, dynamic>> match(int id) async =>
      object(await get('getmatchdata/$id'));
}

Map<String, dynamic> object(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

int number(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

String teamName(Map<String, dynamic> team) =>
    '${team['shortName'] ?? team['teamName'] ?? 'Команда'}';

String formatDate(dynamic raw) {
  final date = DateTime.tryParse('${raw ?? ''}');
  if (date == null) return 'Час невідомий';

  final local = date.toLocal();
  String two(int value) => value.toString().padLeft(2, '0');

  return '${two(local.day)}.${two(local.month)}.${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}

Map<String, dynamic>? resultOf(Map<String, dynamic> match, int type) {
  for (final raw in (match['matchResults'] as List? ?? [])) {
    final result = object(raw);
    if (number(result['resultTypeID']) == type) return result;
  }
  return null;
}

String scoreOf(Map<String, dynamic> match, {int type = 2}) {
  final result = resultOf(match, type);
  if (result == null) return '- : -';
  return '${number(result['pointsTeam1'])} : ${number(result['pointsTeam2'])}';
}

String matchStatusText(Map<String, dynamic> match) {
  if (match['matchIsFinished'] == true) return 'Завершено';
  final date = DateTime.tryParse('${match['matchDateTimeUTC'] ?? ''}');
  if (date != null && date.isBefore(DateTime.now().toUtc())) {
    return 'У процесі / оновлюється';
  }
  return 'Заплановано';
}

Color matchStatusColor(Map<String, dynamic> match) {
  if (match['matchIsFinished'] == true) return AppColors.success;
  final date = DateTime.tryParse('${match['matchDateTimeUTC'] ?? ''}');
  if (date != null && date.isBefore(DateTime.now().toUtc())) {
    return AppColors.warning;
  }
  return AppColors.accent;
}

Widget crest(String? url, {double size = 34}) {
  if (url == null || url.isEmpty) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(color: AppColors.border),
      ),
      child: Icon(
        Icons.shield_outlined,
        size: size * 0.55,
        color: AppColors.textSecondary,
      ),
    );
  }

  return ClipRRect(
    borderRadius: BorderRadius.circular(size / 2),
    child: Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surfaceSoft,
          borderRadius: BorderRadius.circular(size / 2),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(
          Icons.shield_outlined,
          size: size * 0.55,
          color: AppColors.textSecondary,
        ),
      ),
    ),
  );
}

// На широкому екрані контент займає не більше половини ширини.
// На телефоні та невеликому планшеті використовується вся ширина.
double responsiveContentWidth(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width > 1000) return width * 0.5;
  return width;
}

class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: responsiveContentWidth(context),
        child: child,
      ),
    );
  }
}

class FootballApp extends StatelessWidget {
  const FootballApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FootballHub',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.accent,
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.border),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  SharedPreferences? prefs;

  League league = leagues.first;
  List<dynamic> matches = [];
  List<dynamic> table = [];
  Set<String> favorites = {};

  int tab = 0;
  int? round;
  bool loading = true;
  String? error;
  String? tableError;

  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future<void> initialize() async {
    try {
      prefs = await SharedPreferences.getInstance();
      favorites = (prefs?.getStringList('favoriteTeams') ?? []).toSet();
    } catch (_) {}

    if (mounted) setState(() {});
    await loadLeague();
  }

  Future<void> loadLeague() async {
    setState(() {
      loading = true;
      error = null;
      tableError = null;
    });

    final requested = league;

    try {
      final loadedMatches = await FootballApi.matches(requested);

      List<dynamic> loadedTable = [];
      String? localTableError;

      if (requested.hasTable) {
        try {
          loadedTable = await FootballApi.table(requested);
        } catch (_) {
          localTableError = 'Не вдалося завантажити турнірну таблицю.';
        }
      }

      if (!mounted || requested.code != league.code) return;

      final groups = loadedMatches
          .map((m) => number(object(object(m)['group'])['groupOrderID']))
          .where((g) => g > 0)
          .toSet()
          .toList()
        ..sort();

      int? currentRound = groups.isEmpty ? null : groups.first;
      DateTime? latestDate;

      for (final raw in loadedMatches) {
        final match = object(raw);
        final date = DateTime.tryParse('${match['matchDateTimeUTC'] ?? ''}');
        final group = number(object(match['group'])['groupOrderID']);

        if (date != null &&
            !date.isAfter(DateTime.now().toUtc()) &&
            group > 0 &&
            (latestDate == null || date.isAfter(latestDate))) {
          latestDate = date;
          currentRound = group;
        }
      }

      setState(() {
        matches = loadedMatches;
        table = loadedTable;
        tableError = localTableError;
        round = currentRound;
        loading = false;
      });
    } catch (_) {
      if (!mounted || requested.code != league.code) return;

      setState(() {
        matches = [];
        table = [];
        loading = false;
        error = 'Не вдалося завантажити матчі. Перевір інтернет-з’єднання '
            'або наявність даних для цієї ліги.';
      });
    }
  }

  String favoriteKey(int teamId) => '${league.code}:$teamId';

  Future<void> toggleFavorite(int teamId) async {
    final key = favoriteKey(teamId);
    final updated = Set<String>.from(favorites);

    if (!updated.add(key)) {
      updated.remove(key);
    }

    setState(() => favorites = updated);

    try {
      await prefs?.setStringList('favoriteTeams', updated.toList());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не вдалося зберегти обране')),
      );
    }
  }

  Map<String, dynamic>? findTeam(int id) {
    for (final raw in table) {
      final team = object(raw);
      if (number(team['teamInfoId']) == id) return team;
    }

    for (final raw in matches) {
      final match = object(raw);
      for (final key in ['team1', 'team2']) {
        final team = object(match[key]);
        if (number(team['teamId']) == id) return team;
      }
    }

    return null;
  }

  void openTeam(Map<String, dynamic> team) {
    final id = number(team['teamInfoId'] ?? team['teamId']);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeamScreen(
          team: team,
          matches: matches,
          favorite: favorites.contains(favoriteKey(id)),
          onToggle: () => toggleFavorite(id),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  void openMatch(Map<String, dynamic> match) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MatchScreen(matchId: number(match['matchID'])),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'FootballHub',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800,),
            ),
            SizedBox(height: 2),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: IconButton(
              onPressed: loadLeague,
              tooltip: 'Оновити',
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
        ],
      ),
      body: ResponsiveContent(
        child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: DropdownButtonFormField<String>(
              value: league.code,
              decoration: const InputDecoration(
                labelText: 'Чемпіонат · сезон 2026/27',
              ),
              isExpanded: true,
              items: leagues
                  .map(
                    (item) => DropdownMenuItem(
                      value: item.code,
                      child: Text(item.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  league = leagues.firstWhere((item) => item.code == value);
                });
                loadLeague();
              },
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.wifi_off_rounded,
                                size: 46,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton(
                                onPressed: loadLeague,
                                child: const Text('Спробувати ще раз'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : IndexedStack(
                        index: tab,
                        children: [
                          matchesView(),
                          tableView(),
                          favoritesView(),
                        ],
                      ),
          ),
        ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: SizedBox(
            width: responsiveContentWidth(context),
            child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: NavigationBar(
              backgroundColor: Colors.transparent,
              indicatorColor: AppColors.accentSoft,
              selectedIndex: tab,
              onDestinationSelected: (value) => setState(() => tab = value),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.sports_soccer_outlined),
                  selectedIcon: Icon(Icons.sports_soccer),
                  label: 'Матчі',
                ),
                NavigationDestination(
                  icon: Icon(Icons.leaderboard_outlined),
                  selectedIcon: Icon(Icons.leaderboard),
                  label: 'Таблиця',
                ),
                NavigationDestination(
                  icon: Icon(Icons.favorite_border),
                  selectedIcon: Icon(Icons.favorite),
                  label: 'Обрані',
                ),
              ],
            ),
          ),
          ),
        ),
        ),
      ),
    );
  }

  Widget sectionHeader(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget matchesView() {
    final groups = matches
        .map((m) => number(object(object(m)['group'])['groupOrderID']))
        .where((g) => g > 0)
        .toSet()
        .toList()
      ..sort();

    final filtered = matches
        .where(
          (raw) =>
              round == null ||
              number(object(object(raw)['group'])['groupOrderID']) == round,
        )
        .map(object)
        .toList()
      ..sort(
        (a, b) => '${a['matchDateTimeUTC'] ?? ''}'
            .compareTo('${b['matchDateTimeUTC'] ?? ''}'),
      );

    return RefreshIndicator(
      onRefresh: loadLeague,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          sectionHeader(
            'Матчі',
            'Переглядай тури, рахунки та деталі обраного чемпіонату.',
          ),
          if (groups.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: DropdownButtonFormField<int>(
                value: groups.contains(round) ? round : null,
                decoration: const InputDecoration(
                  labelText: 'Тур / етап',
                ),
                items: groups
                    .map(
                      (group) => DropdownMenuItem(
                        value: group,
                        child: Text('Тур / етап $group'),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => round = value),
              ),
            ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            _emptyState(
              icon: Icons.event_busy_outlined,
              title: 'Матчів немає',
              subtitle: 'Для цього туру або етапу дані поки недоступні.',
            ),
          ...filtered.map(buildMatchCard),
        ],
      ),
    );
  }

  Widget buildMatchCard(Map<String, dynamic> match) {
    final home = object(match['team1']);
    final away = object(match['team2']);
    final statusColor = matchStatusColor(match);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => openMatch(match),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatDate(match['matchDateTimeUTC']),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        matchStatusText(match),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: clubCell(home, false)),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        scoreOf(match),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(child: clubCell(away, true)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: const [
                    Icon(
                      Icons.analytics_outlined,
                      size: 16,
                      color: AppColors.accent,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Натисни, щоб відкрити статистику матчу',
                      style: TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget clubCell(Map<String, dynamic> team, bool alignRight) {
    return Column(
      crossAxisAlignment:
          alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment:
              alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (alignRight) ...[
              Flexible(
                child: Text(
                  teamName(team),
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              crest('${team['teamIconUrl'] ?? ''}', size: 38),
            ] else ...[
              crest('${team['teamIconUrl'] ?? ''}', size: 38),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  teamName(team),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget tableView() {
    if (!league.hasTable) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          sectionHeader(
            'Турнірна таблиця',
            'Для цього турніру таблиця у стандартному форматі недоступна.',
          ),
          _emptyState(
            icon: Icons.table_chart_outlined,
            title: 'Таблиця не підтримується',
            subtitle: '',
          ),
        ],
      );
    }

    if (tableError != null || table.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          sectionHeader(
            'Турнірна таблиця',
            'Огляд позицій команд, перемог, поразок та очок.',
          ),
          _emptyState(
            icon: Icons.error_outline,
            title: 'Таблиця недоступна',
            subtitle: tableError ?? 'Дані поки не завантажилися.',
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: loadLeague,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          sectionHeader(
            'Турнірна таблиця',
            '',
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D000000),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 14,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceSoft,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: const Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text(
                          '#',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 6,
                        child: Text(
                          'Команда',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'ЗМ',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'W',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'D',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'L',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'GF',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'GA',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'РГ',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text(
                          'ОЧК',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ...table.asMap().entries.map(
                  (entry) => buildTableRow(entry.key + 1, object(entry.value),
                      isLast: entry.key == table.length - 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTableRow(int position, Map<String, dynamic> team,
      {required bool isLast}) {
    final id = number(team['teamInfoId'] ?? team['teamId']);
    final isFavorite = favorites.contains(favoriteKey(id));
    final goalsFor = number(team['goals']);
    final goalsAgainst = number(team['opponentGoals']);
    final goalDifference = goalsFor - goalsAgainst;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openTeam(team),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isLast ? Colors.transparent : AppColors.border,
              ),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  '$position',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Expanded(
                flex: 6,
                child: Row(
                  children: [
                    crest('${team['teamIconUrl'] ?? ''}', size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${team['teamName'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              isFavorite ? FontWeight.w800 : FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (isFavorite)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Icon(
                          Icons.favorite,
                          size: 15,
                          color: AppColors.danger,
                        ),
                      ),
                  ],
                ),
              ),
              tableNumber(team['matches']),
              tableNumber(team['won']),
              tableNumber(team['draw']),
              tableNumber(team['lost']),
              tableNumber(goalsFor),
              tableNumber(goalsAgainst),
              tableNumber(goalDifference),
              SizedBox(
                width: 44,
                child: Text(
                  '${team['points'] ?? 0}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget tableNumber(dynamic value) {
    return Expanded(
      child: Center(
        child: Text(
          '${value ?? 0}',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget favoritesView() {
    final ids = favorites
        .where((key) => key.startsWith('${league.code}:'))
        .map((key) => int.tryParse(key.split(':').last))
        .whereType<int>()
        .toList();

    final teams = ids.map(findTeam).whereType<Map<String, dynamic>>().toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        sectionHeader(
          'Обрані команди',
          'Швидкий доступ до клубів, які ти позначив як улюблені.',
        ),
        if (teams.isEmpty)
          _emptyState(
            icon: Icons.favorite_border,
            title: 'Немає обраних команд',
            subtitle: 'Додай команду з таблиці, і вона з’явиться тут.',
          ),
        ...teams.map(buildFavoriteCard),
      ],
    );
  }

  Widget buildFavoriteCard(Map<String, dynamic> team) {
    final points = team['points'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => openTeam(team),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                crest('${team['teamIconUrl'] ?? ''}', size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${team['teamName'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        points != null
                            ? 'Очки: $points · Натисни для деталей'
                            : 'Натисни, щоб переглянути матчі та статистику',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEEF0),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.favorite,
                    color: AppColors.danger,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.textSecondary),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class MatchScreen extends StatefulWidget {
  const MatchScreen({super.key, required this.matchId});

  final int matchId;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    future = FootballApi.match(widget.matchId);
  }

  Future<void> refresh() async {
    setState(() => future = FootballApi.match(widget.matchId));
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Статистика матчу')),
      body: ResponsiveContent(
        child: FutureBuilder<Map<String, dynamic>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 42,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    const Text('Не вдалося завантажити матч.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: refresh,
                      child: const Text('Повторити'),
                    ),
                  ],
                ),
              ),
            );
          }

          final match = snapshot.data!;
          final home = object(match['team1']);
          final away = object(match['team2']);
          final goals = (match['goals'] as List? ?? []).map(object).toList()
            ..sort((a, b) =>
                number(a['matchMinute']).compareTo(number(b['matchMinute'])));
          final location = object(match['location']);
          final finished = match['matchIsFinished'] == true;

          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${match['leagueName'] ?? 'Футбольний матч'}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatDate(match['matchDateTimeUTC']),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(child: matchTeamBlock(home)),
                          Column(
                            children: [
                              Text(
                                scoreOf(match),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                finished ? 'Завершено' : 'Не завершено',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          Expanded(child: matchTeamBlock(away, alignRight: true)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                infoTile(
                  icon: Icons.timer_outlined,
                  title: 'Перший тайм',
                  trailing: scoreOf(match, type: 1),
                ),
                if (location['locationStadium'] != null)
                  infoTile(
                    icon: Icons.stadium_outlined,
                    title: 'Стадіон',
                    trailing: '${location['locationStadium']}',
                  ),
                if (match['numberOfViewers'] != null)
                  infoTile(
                    icon: Icons.groups_outlined,
                    title: 'Глядачів',
                    trailing: '${match['numberOfViewers']}',
                  ),
                const SizedBox(height: 18),
                const Text(
                  'Голи',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                if (goals.isEmpty)
                  _detailEmpty(
                    'Інформація про голи поки недоступна для цього матчу.',
                  ),
                ...goals.map((goal) {
                  final ownGoal = goal['isOwnGoal'] == true;
                  final penalty = goal['isPenalty'] == true;
                  final player =
                      '${goal['goalGetterName'] ?? 'Невідомий автор'}';
                  final minute = number(goal['matchMinute']);

                  final subtitleParts = <String>[];
                  if (penalty) subtitleParts.add('Пенальті');
                  if (ownGoal) subtitleParts.add('Автогол');
                  if (subtitleParts.isEmpty) subtitleParts.add('Забитий м’яч');

                  return infoTile(
                    icon: Icons.sports_soccer,
                    title: '$minute′  $player',
                    subtitle: subtitleParts.join(' · '),
                    trailing:
                        '${number(goal['scoreTeam1'])} : ${number(goal['scoreTeam2'])}',
                  );
                }),
                const SizedBox(height: 16),
                _detailEmpty(
                  'Удари, володіння м’ячем, кутові та картки OpenLigaDB для цього матчу не надає.',
                ),
              ],
            ),
          );
        },
      ),
      ),
    );
  }

  Widget matchTeamBlock(Map<String, dynamic> team, {bool alignRight = false}) {
    return Column(
      crossAxisAlignment:
          alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment:
              alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            if (alignRight) ...[
              Flexible(
                child: Text(
                  teamName(team),
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              crest('${team['teamIconUrl'] ?? ''}', size: 54),
            ] else ...[
              crest('${team['teamIconUrl'] ?? ''}', size: 54),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  teamName(team),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget infoTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required String trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              trailing,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailEmpty(String text) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 13,
        ),
      ),
    );
  }
}

class TeamScreen extends StatefulWidget {
  const TeamScreen({
    super.key,
    required this.team,
    required this.matches,
    required this.favorite,
    required this.onToggle,
  });

  final Map<String, dynamic> team;
  final List<dynamic> matches;
  final bool favorite;
  final Future<void> Function() onToggle;

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  late bool favorite = widget.favorite;

  @override
  Widget build(BuildContext context) {
    final team = widget.team;
    final id = number(team['teamInfoId'] ?? team['teamId']);

    final games = widget.matches
        .map(object)
        .where(
          (match) =>
              number(object(match['team1'])['teamId']) == id ||
              number(object(match['team2'])['teamId']) == id,
        )
        .toList()
      ..sort(
        (a, b) => '${a['matchDateTimeUTC'] ?? ''}'
            .compareTo('${b['matchDateTimeUTC'] ?? ''}'),
      );

    return Scaffold(
      appBar: AppBar(title: const Text('Команда')),
      body: ResponsiveContent(
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Center(child: crest('${team['teamIconUrl'] ?? ''}', size: 90)),
                const SizedBox(height: 12),
                Text(
                  '${team['teamName'] ?? ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () async {
                    await widget.onToggle();
                    if (mounted) setState(() => favorite = !favorite);
                  },
                  icon: Icon(
                    favorite ? Icons.favorite : Icons.favorite_border,
                  ),
                  label: Text(
                    favorite ? 'Видалити з обраного' : 'Додати до обраного',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (team.containsKey('points'))
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Статистика сезону',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      statBadge('Очки', '${team['points'] ?? 0}'),
                      statBadge('Ігри', '${team['matches'] ?? 0}'),
                      statBadge('Перемоги', '${team['won'] ?? 0}'),
                      statBadge('Нічиї', '${team['draw'] ?? 0}'),
                      statBadge('Поразки', '${team['lost'] ?? 0}'),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const Text(
            'Матчі команди',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...games.map(
            (match) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.sports_soccer,
                  color: AppColors.accent,
                ),
                title: Text(
                  '${teamName(object(match['team1']))} — ${teamName(object(match['team2']))}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  formatDate(match['matchDateTimeUTC']),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                trailing: Text(
                  scoreOf(match),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MatchScreen(matchId: number(match['matchID'])),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget statBadge(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
