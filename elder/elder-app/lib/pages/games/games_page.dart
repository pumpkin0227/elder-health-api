import 'package:flutter/material.dart';
import 'package:elder_app/pages/games/memory_match_page.dart';
import 'package:elder_app/pages/games/reaction_test_page.dart';
import 'package:elder_app/pages/games/bubble_match_page.dart';
import 'package:elder_app/pages/games/number_sort_page.dart';
import 'package:elder_app/pages/games/sound_memory_page.dart';
import 'package:elder_app/pages/games/vegetable_search_page.dart';

class GamesPage extends StatelessWidget {
  const GamesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('认知训练'),
        centerTitle: true,
        backgroundColor: const Color(0xFF50E3C2),
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 32),
              const Text(
                '选择训练游戏',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              const SizedBox(height: 48),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 24,
                  crossAxisSpacing: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildGameItem(
                      context,
                      '记忆配对',
                      Icons.grid_on,
                      const MemoryMatchPage(),
                      const Color(0xFF50E3C2),
                    ),
                    _buildGameItem(
                      context,
                      '反应测试',
                      Icons.timer,
                      const ReactionTestPage(),
                      const Color(0xFFF5A623),
                    ),
                    _buildGameItem(
                      context,
                      '彩色泡泡配对',
                      Icons.bubble_chart,
                      const BubbleMatchPage(),
                      const Color(0xFFE91E63),
                    ),
                    _buildGameItem(
                      context,
                      '数字排序',
                      Icons.sort,
                      const NumberSortPage(),
                      const Color(0xFF9C27B0),
                    ),
                    _buildGameItem(
                      context,
                      '声音记忆盒',
                      Icons.volume_up,
                      const SoundMemoryPage(),
                      const Color(0xFF2196F3),
                    ),
                    _buildGameItem(
                      context,
                      '蔬菜在哪里',
                      Icons.search,
                      const VegetableSearchPage(),
                      const Color(0xFF4CAF50),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 2,
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Text(
                  '定期进行认知训练有助于保持大脑活力',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF666666),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameItem(
    BuildContext context,
    String title,
    IconData icon,
    Widget page,
    Color color,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => page),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 4,
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(32),
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 32,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF333333),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
