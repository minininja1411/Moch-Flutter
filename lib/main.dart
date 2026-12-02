import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

void main() {
  runApp(const MochiCatchApp());
}

class MochiCatchApp extends StatelessWidget {
  const MochiCatchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mochi Catch',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF8FAB),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
      ),
      home: const MochiGameScreen(),
    );
  }
}

enum ItemType { strawberry, cupcake, macaron, star, bomb }

enum HatStyle { bow, crown, bunny }

class FallingItem {
  final int id;
  final ItemType type;
  double x;
  double y;
  double speed;
  double wobblePhase;
  double rotation;

  FallingItem({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    required this.speed,
    required this.wobblePhase,
    this.rotation = 0,
  });
}

class CuteParticle {
  final int id;
  final String symbol;
  final Color color;
  double x;
  double y;
  double vx;
  double vy;
  double life; // 1.0 -> 0.0
  double scale;

  CuteParticle({
    required this.id,
    required this.symbol,
    required this.color,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    this.life = 1.0,
    this.scale = 1.0,
  });
}

class FloatingText {
  final int id;
  final String text;
  final Color color;
  double x;
  double y;
  double opacity;

  FloatingText({
    required this.id,
    required this.text,
    required this.color,
    required this.x,
    required this.y,
    this.opacity = 1.0,
  });
}

class MochiGameScreen extends StatefulWidget {
  const MochiGameScreen({super.key});

  @override
  State<MochiGameScreen> createState() => _MochiGameScreenState();
}

class _MochiGameScreenState extends State<MochiGameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  final Random _random = Random();

  // Estado do jogo
  bool _isPlaying = false;
  bool _isGameOver = false;
  int _score = 0;
  int _highScore = 0;
  int _lives = 5;
  int _combo = 0;

  // Barrinha de Fofura & Modo Estrelinha Mágica (2x pontos!)
  double _cuteMeter = 0.0; // 0.0 a 1.0
  double _dreamModeTimer = 0.0; // segundos restantes no modo mágico

  // Acessório do Mochi
  HatStyle _hatStyle = HatStyle.bow;

  // Posição e expressões do Mochi
  double _catX = 0.5;
  double _catBobPhase = 0.0;
  double _happyTimer = 0.0;
  double _sadTimer = 0.0;
  double _loveTimer = 0.0;

  // Entidades em tela
  final List<FallingItem> _items = [];
  final List<CuteParticle> _particles = [];
  final List<FloatingText> _floatingTexts = [];
  double _spawnTimer = 0.0;
  int _nextId = 0;

  bool get _isDreamMode => _dreamModeTimer > 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _isPlaying = true;
      _isGameOver = false;
      _score = 0;
      _lives = 5;
      _combo = 0;
      _cuteMeter = 0.0;
      _dreamModeTimer = 0.0;
      _catX = 0.5;
      _happyTimer = 0.0;
      _sadTimer = 0.0;
      _loveTimer = 0.0;
      _items.clear();
      _particles.clear();
      _floatingTexts.clear();
      _spawnTimer = 0.0;
    });
  }

  void _petMochi() {
    setState(() {
      _loveTimer = 0.9;
      _happyTimer = 0.9;
      _sadTimer = 0.0;
    });
    _spawnBurst(_catX, 0.78, const ['💖', '✨', '🌸', '💕'], count: 7);
    _addFloatingText('Miau~ 💖', const Color(0xFFFF4D6D), _catX, 0.72);
  }

  void _cycleHat() {
    setState(() {
      final nextIndex = (_hatStyle.index + 1) % HatStyle.values.length;
      _hatStyle = HatStyle.values[nextIndex];
      _loveTimer = 0.6;
    });
    _spawnBurst(_catX, 0.76, const ['✨', '🎀', '🌸'], count: 5);
  }

  void _onTick(Duration elapsed) {
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }

    final double dt =
        ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.05);
    _lastTick = elapsed;

    if (!mounted) return;

    setState(() {
      _catBobPhase += dt * (_isDreamMode ? 9.5 : 6.2);
      if (_happyTimer > 0) _happyTimer = max(0, _happyTimer - dt);
      if (_sadTimer > 0) _sadTimer = max(0, _sadTimer - dt);
      if (_loveTimer > 0) _loveTimer = max(0, _loveTimer - dt);

      if (_dreamModeTimer > 0) {
        _dreamModeTimer = max(0, _dreamModeTimer - dt);
        _cuteMeter = (_dreamModeTimer / 7.0).clamp(0.0, 1.0);
      }

      // Atualiza partículas fofinhas
      for (int i = _particles.length - 1; i >= 0; i--) {
        final p = _particles[i];
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vy += 0.25 * dt; // leve gravidade
        p.life -= dt * 1.45;
        if (p.life <= 0) {
          _particles.removeAt(i);
        }
      }

      // Atualiza textos flutuantes
      for (int i = _floatingTexts.length - 1; i >= 0; i--) {
        final ft = _floatingTexts[i];
        ft.y -= dt * 0.14;
        ft.opacity -= dt * 1.25;
        if (ft.opacity <= 0) {
          _floatingTexts.removeAt(i);
        }
      }

      if (!_isPlaying || _isGameOver) return;

      final double difficultyMultiplier = 1.0 + (_score / 750.0).clamp(0.0, 1.6);
      final double spawnInterval =
          (0.88 / difficultyMultiplier).clamp(0.35, 0.88);

      _spawnTimer += dt;
      if (_spawnTimer >= spawnInterval) {
        _spawnTimer = 0.0;
        _spawnItem(difficultyMultiplier);
      }

      const double catY = 0.84;
      const double catchRadiusX = 0.12;
      const double catchRadiusY = 0.07;

      for (int i = _items.length - 1; i >= 0; i--) {
        final item = _items[i];
        item.y += item.speed * dt;
        item.wobblePhase += dt * 4.5;
        item.rotation = sin(item.wobblePhase) * 0.22;

        final bool hitX = (item.x - _catX).abs() < catchRadiusX;
        final bool hitY = (item.y - catY).abs() < catchRadiusY;

        if (hitX && hitY) {
          _handleCatch(item);
          _items.removeAt(i);
          continue;
        }

        if (item.y > 1.06) {
          if (item.type != ItemType.bomb) {
            _combo = 0;
          }
          _items.removeAt(i);
        }
      }
    });
  }

  void _spawnItem(double difficulty) {
    final double roll = _random.nextDouble();
    ItemType type;

    if (!_isDreamMode && roll < 0.17) {
      type = ItemType.bomb;
    } else if (roll < 0.28) {
      type = ItemType.star;
    } else if (roll < 0.52) {
      type = ItemType.macaron;
    } else if (roll < 0.76) {
      type = ItemType.cupcake;
    } else {
      type = ItemType.strawberry;
    }

    _items.add(
      FallingItem(
        id: _nextId++,
        type: type,
        x: 0.12 + _random.nextDouble() * 0.76,
        y: -0.06,
        speed: (0.25 + _random.nextDouble() * 0.13) * difficulty,
        wobblePhase: _random.nextDouble() * pi * 2,
      ),
    );
  }

  void _spawnBurst(
    double x,
    double y,
    List<String> symbols, {
    int count = 8,
  }) {
    for (int i = 0; i < count; i++) {
      final double angle = (pi * 2 * i) / count + _random.nextDouble() * 0.4;
      final double speed = 0.18 + _random.nextDouble() * 0.24;
      _particles.add(
        CuteParticle(
          id: _nextId++,
          symbol: symbols[i % symbols.length],
          color: const Color(0xFFFF4D6D),
          x: x,
          y: y,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed - 0.12,
          scale: 0.8 + _random.nextDouble() * 0.5,
        ),
      );
    }
  }

  void _handleCatch(FallingItem item) {
    if (item.type == ItemType.bomb) {
      _lives -= 1;
      _combo = 0;
      _sadTimer = 0.75;
      _happyTimer = 0.0;
      _loveTimer = 0.0;
      _cuteMeter = (_cuteMeter - 0.2).clamp(0.0, 1.0);
      _spawnBurst(item.x, 0.78, const ['💨', '💫', '🫧'], count: 6);
      _addFloatingText('Puff! -1 ❤️', const Color(0xFFE63946), item.x, 0.77);

      if (_lives <= 0) {
        _lives = 0;
        _isGameOver = true;
        _isPlaying = false;
        _dreamModeTimer = 0.0;
        if (_score > _highScore) {
          _highScore = _score;
        }
      }
      return;
    }

    _combo += 1;
    _happyTimer = 0.65;
    _sadTimer = 0.0;

    int basePoints = 10;
    double meterGain = 0.14;
    String emoji = '🍓';
    Color color = const Color(0xFFFF4D6D);
    List<String> burst = const ['💖', '✨', '🍓'];

    switch (item.type) {
      case ItemType.strawberry:
        basePoints = 10;
        meterGain = 0.14;
        emoji = '🍓';
        color = const Color(0xFFFF4D6D);
        burst = const ['💖', '✨', '🍓'];
        break;
      case ItemType.cupcake:
        basePoints = 25;
        meterGain = 0.22;
        emoji = '🧁';
        color = const Color(0xFF9D4EDD);
        burst = const ['🌸', '✨', '🧁'];
        break;
      case ItemType.macaron:
        basePoints = 35;
        meterGain = 0.28;
        emoji = '🍡';
        color = const Color(0xFFFF758F);
        burst = const ['💕', '🎀', '✨'];
        break;
      case ItemType.star:
        basePoints = 50;
        meterGain = 0.35;
        emoji = '🌟';
        color = const Color(0xFFF48C06);
        burst = const ['🌟', '✨', '💛'];
        if (_lives < 5) {
          _lives += 1;
        }
        break;
      case ItemType.bomb:
        break;
    }

    final int comboBonus = (_combo ~/ 5) * 5;
    final int multiplier = _isDreamMode ? 2 : 1;
    final int totalPoints = (basePoints + comboBonus) * multiplier;

    _score += totalPoints;
    if (_score > _highScore) {
      _highScore = _score;
    }

    if (!_isDreamMode) {
      _cuteMeter = (_cuteMeter + meterGain).clamp(0.0, 1.0);
      if (_cuteMeter >= 1.0) {
        _dreamModeTimer = 7.0;
        _loveTimer = 1.2;
        _addFloatingText('MODO SONHO 2X! ✨', const Color(0xFF9D4EDD), 0.5, 0.58);
      }
    }

    _spawnBurst(item.x, 0.78, burst, count: _isDreamMode ? 11 : 7);

    final String label = (item.type == ItemType.star && _lives <= 5)
        ? '+$totalPoints $emoji +❤️'
        : '+$totalPoints $emoji';
    _addFloatingText(label, color, item.x, 0.77);
  }

  void _addFloatingText(String text, Color color, double x, double y) {
    _floatingTexts.add(
      FloatingText(
        id: _nextId++,
        text: text,
        color: color,
        x: x.clamp(0.18, 0.82),
        y: y,
      ),
    );
  }

  void _updateCatPosition(double localX, double maxWidth) {
    if (!_isPlaying || _isGameOver) return;
    setState(() {
      _catX = (localX / maxWidth).clamp(0.11, 0.89);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double width = constraints.maxWidth;
          final double height = constraints.maxHeight;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (details) =>
                _updateCatPosition(details.localPosition.dx, width),
            onPanUpdate: (details) =>
                _updateCatPosition(details.localPosition.dx, width),
            child: Stack(
              children: [
                // 1. Cenário Pastel Mágico
                CustomPaint(
                  size: Size(width, height),
                  painter: CuteDreamBackgroundPainter(
                    phase: _catBobPhase * 0.14,
                    dreamMode: _isDreamMode,
                  ),
                ),

                // 2. Itens caindo
                ..._items.map((item) {
                  return Positioned(
                    left: item.x * width - 26,
                    top: item.y * height - 26,
                    child: Transform.rotate(
                      angle: item.rotation,
                      child: _buildItemWidget(item.type),
                    ),
                  );
                }),

                // 3. Partículas fofinhas
                ..._particles.map((p) {
                  return Positioned(
                    left: p.x * width - 14,
                    top: p.y * height - 14,
                    child: Opacity(
                      opacity: p.life.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: p.scale * (0.6 + p.life * 0.4),
                        child: Text(
                          p.symbol,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    ),
                  );
                }),

                // 4. Gatinho Mochi com chapéu e expressões
                Positioned(
                  left: _catX * width - 56,
                  top: 0.83 * height - 56 + sin(_catBobPhase) * 4.0,
                  child: SizedBox(
                    width: 112,
                    height: 112,
                    child: CustomPaint(
                      painter: MochiCatDeluxePainter(
                        isHappy: _happyTimer > 0,
                        isSad: _sadTimer > 0,
                        isLoving: _loveTimer > 0,
                        isDreamMode: _isDreamMode,
                        hatStyle: _hatStyle,
                        wiggle: sin(_catBobPhase * 1.4),
                      ),
                    ),
                  ),
                ),

                // 5. Textos flutuantes
                ..._floatingTexts.map((ft) {
                  return Positioned(
                    left: ft.x * width - 70,
                    top: ft.y * height,
                    child: Opacity(
                      opacity: ft.opacity.clamp(0.0, 1.0),
                      child: SizedBox(
                        width: 140,
                        child: Text(
                          ft.text,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: ft.color,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            shadows: const [
                              Shadow(
                                color: Colors.white,
                                blurRadius: 8,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),

                // 6. HUD Superior + Barrinha de Fofura
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Corações
                            _hudPill(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List.generate(5, (index) {
                                  final bool active = index < _lives;
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1.5,
                                    ),
                                    child: Icon(
                                      active
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      color: active
                                          ? const Color(0xFFFF4D6D)
                                          : const Color(0xFFFFCCD5),
                                      size: 20,
                                    ),
                                  );
                                }),
                              ),
                            ),

                            // Pontos e Combo
                            _hudPill(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (_isDreamMode) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE0AAFF),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        '✨ 2X',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF4A148C),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ] else if (_combo >= 3) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFD166),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${_combo}x',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF6D4C41),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  const Text(
                                    '💖 ',
                                    style: TextStyle(fontSize: 16),
                                  ),
                                  Text(
                                    '$_score',
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF593D3B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        // Barrinha de Fofura (Modo Sonho 2x)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _isDreamMode
                                  ? const Color(0xFFC77DFF)
                                  : const Color(0xFFFFCCD5),
                              width: 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _isDreamMode ? '🌈 SONHO' : '🌸 FOFURA',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: _isDreamMode
                                      ? const Color(0xFF7B2CBF)
                                      : const Color(0xFFFF4D6D),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: _cuteMeter,
                                    minHeight: 10,
                                    backgroundColor: const Color(0xFFFFF0F3),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      _isDreamMode
                                          ? const Color(0xFFC77DFF)
                                          : const Color(0xFFFF758F),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // 7. Botões rápidos de carinho e chapéu durante o jogo
                if (_isPlaying && !_isGameOver)
                  Positioned(
                    right: 14,
                    bottom: 20,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _miniActionButton(
                          label: '🎀 Chapéu',
                          onTap: _cycleHat,
                        ),
                        const SizedBox(height: 8),
                        _miniActionButton(
                          label: '💖 Carinho',
                          onTap: _petMochi,
                        ),
                      ],
                    ),
                  ),

                // 8. Menu Inicial / Fim de Jogo
                if (!_isPlaying) _buildOverlayMenu(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _hudPill({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFE5EC), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF8FAB).withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _miniActionButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFB3C6), width: 2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF8FAB).withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xFF6D4C41),
          ),
        ),
      ),
    );
  }

  Widget _buildItemWidget(ItemType type) {
    switch (type) {
      case ItemType.strawberry:
        return _cuteBadge('🍓', const Color(0xFFFFE5EC));
      case ItemType.cupcake:
        return _cuteBadge('🧁', const Color(0xFFF3D5FF));
      case ItemType.macaron:
        return _cuteBadge('🍡', const Color(0xFFFFF0F6));
      case ItemType.star:
        return _cuteBadge('🌟', const Color(0xFFFFF3B0));
      case ItemType.bomb:
        return _cuteBadge('💣', const Color(0xFFE2ECE9));
    }
  }

  Widget _cuteBadge(String emoji, Color bgColor) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.95),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF8FAB).withValues(alpha: 0.22),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        emoji,
        style: const TextStyle(fontSize: 27),
      ),
    );
  }

  String _hatName(HatStyle style) {
    switch (style) {
      case HatStyle.bow:
        return 'Laço Rosa 🎀';
      case HatStyle.crown:
        return 'Coroa Fofa 👑';
      case HatStyle.bunny:
        return 'Orelhas Coelho 🐰';
    }
  }

  Widget _buildOverlayMenu() {
    return Container(
      color: const Color(0xFFFFF0F3).withValues(alpha: 0.76),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(22),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 375),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: const Color(0xFFFFB3C6), width: 4),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF8FAB).withValues(alpha: 0.35),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 108,
              height: 108,
              child: CustomPaint(
                painter: MochiCatDeluxePainter(
                  isHappy: !_isGameOver,
                  isSad: _isGameOver,
                  isLoving: !_isGameOver,
                  isDreamMode: false,
                  hatStyle: _hatStyle,
                  wiggle: 0,
                ),
              ),
            ),
            const SizedBox(height: 6),
            // Seletor de chapéu fofinho
            GestureDetector(
              onTap: _cycleHat,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0F3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFCCD5)),
                ),
                child: Text(
                  'Chapéu: ${_hatName(_hatStyle)} (toque para trocar)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFFF4D6D),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _isGameOver ? 'Mochi tirou uma soneca!' : 'Mochi Catch',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFFFF4D6D),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isGameOver
                  ? 'Pontuação: $_score  •  Recorde: $_highScore 🏆'
                  : 'Encha a barrinha de fofura para ativar o Modo Sonho 2x e pegar muitos docinhos!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: Color(0xFF6D5959),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8F9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('🍓 +10', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  Text('🧁 +25', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  Text('🍡 +35', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  Text('🌟 +50', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _startGame,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF758F),
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shadowColor: const Color(0xFFFF4D6D).withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: Text(
                  _isGameOver ? 'Jogar de Novo! 💖' : 'Começar a Fofura! 💖',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CuteDreamBackgroundPainter extends CustomPainter {
  final double phase;
  final bool dreamMode;

  CuteDreamBackgroundPainter({required this.phase, required this.dreamMode});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect skyRect = Offset.zero & size;
    final Paint skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dreamMode
            ? const [
                Color(0xFFF3D5FF),
                Color(0xFFFFE5EC),
                Color(0xFFFFF3B0),
              ]
            : const [
                Color(0xFFFFE5EC),
                Color(0xFFFFF3E0),
                Color(0xFFE0F7FA),
              ],
      ).createShader(skyRect);
    canvas.drawRect(skyRect, skyPaint);

    // Estrelinhas decorativas no céu
    final Paint starPaint = Paint()
      ..color = Colors.white.withValues(alpha: dreamMode ? 0.9 : 0.65);
    for (int i = 0; i < 10; i++) {
      final double sx = size.width * ((i * 0.19 + 0.07) % 1.0);
      final double sy =
          size.height * (0.12 + ((i * 0.13) % 0.45)) + sin(phase + i) * 5;
      canvas.drawCircle(Offset(sx, sy), (i % 2 == 0) ? 3.2 : 2.0, starPaint);
    }

    // Nuvens fofas
    final Paint cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.82);
    final double drift1 = sin(phase) * 14;
    final double drift2 = cos(phase * 0.8) * 18;

    _drawCloud(
      canvas,
      Offset(size.width * 0.20 + drift1, size.height * 0.18),
      35,
      cloudPaint,
    );
    _drawCloud(
      canvas,
      Offset(size.width * 0.78 + drift2, size.height * 0.25),
      42,
      cloudPaint,
    );
    _drawCloud(
      canvas,
      Offset(size.width * 0.50 - drift1, size.height * 0.36),
      28,
      cloudPaint,
    );

    // Colina traseira
    final Paint backHillPaint = Paint()
      ..color = dreamMode ? const Color(0xFFE0AAFF) : const Color(0xFFBDE0FE);
    final Path backHill = Path()
      ..moveTo(0, size.height * 0.82)
      ..quadraticBezierTo(
        size.width * 0.30,
        size.height * 0.74,
        size.width * 0.65,
        size.height * 0.80,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.83,
        size.width,
        size.height * 0.78,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(backHill, backHillPaint);

    // Gramado frontal
    final Paint frontHillPaint = Paint()
      ..color = dreamMode ? const Color(0xFFFFC6FF) : const Color(0xFFCDEAC0);
    final Path frontHill = Path()
      ..moveTo(0, size.height * 0.86)
      ..quadraticBezierTo(
        size.width * 0.50,
        size.height * 0.81,
        size.width,
        size.height * 0.87,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(frontHill, frontHillPaint);
  }

  void _drawCloud(Canvas canvas, Offset center, double radius, Paint paint) {
    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(
      center + Offset(-radius * 0.75, radius * 0.15),
      radius * 0.72,
      paint,
    );
    canvas.drawCircle(
      center + Offset(radius * 0.75, radius * 0.15),
      radius * 0.72,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CuteDreamBackgroundPainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.dreamMode != dreamMode;
  }
}

class MochiCatDeluxePainter extends CustomPainter {
  final bool isHappy;
  final bool isSad;
  final bool isLoving;
  final bool isDreamMode;
  final HatStyle hatStyle;
  final double wiggle;

  MochiCatDeluxePainter({
    required this.isHappy,
    required this.isSad,
    required this.isLoving,
    required this.isDreamMode,
    required this.hatStyle,
    required this.wiggle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Offset center = Offset(w * 0.5, h * 0.58);

    // Aura mágica no Modo Sonho
    if (isDreamMode) {
      final Paint auraPaint = Paint()
        ..color = const Color(0xFFFFB3C6).withValues(alpha: 0.45);
      canvas.drawCircle(center, w * 0.44 + wiggle * 2, auraPaint);
    }

    final Paint bodyPaint = Paint()..color = Colors.white;
    final Paint outlinePaint = Paint()
      ..color = const Color(0xFF6D4C41)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round;

    final Paint innerEarPaint = Paint()..color = const Color(0xFFFFB3C6);
    final Paint blushPaint = Paint()
      ..color = const Color(0xFFFF758F).withValues(alpha: isLoving || isHappy ? 0.85 : 0.6);

    // Orelha esquerda
    final Path leftEar = Path()
      ..moveTo(w * 0.22, h * 0.44)
      ..lineTo(w * 0.24, h * 0.19)
      ..lineTo(w * 0.42, h * 0.33)
      ..close();
    canvas.drawPath(leftEar, bodyPaint);
    canvas.drawPath(leftEar, outlinePaint);

    final Path leftInnerEar = Path()
      ..moveTo(w * 0.25, h * 0.39)
      ..lineTo(w * 0.26, h * 0.24)
      ..lineTo(w * 0.37, h * 0.34)
      ..close();
    canvas.drawPath(leftInnerEar, innerEarPaint);

    // Orelha direita
    final Path rightEar = Path()
      ..moveTo(w * 0.78, h * 0.44)
      ..lineTo(w * 0.76, h * 0.19)
      ..lineTo(w * 0.58, h * 0.33)
      ..close();
    canvas.drawPath(rightEar, bodyPaint);
    canvas.drawPath(rightEar, outlinePaint);

    final Path rightInnerEar = Path()
      ..moveTo(w * 0.75, h * 0.39)
      ..lineTo(w * 0.74, h * 0.24)
      ..lineTo(w * 0.63, h * 0.34)
      ..close();
    canvas.drawPath(rightInnerEar, innerEarPaint);

    // Cabeça fofinha estilo mochi
    final RRect headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: w * 0.72, height: h * 0.58),
      const Radius.circular(36),
    );
    canvas.drawRRect(headRect, bodyPaint);
    canvas.drawRRect(headRect, outlinePaint);

    // Chapéu escolhido
    _drawHat(canvas, w, h);

    // Bochechas rosadas
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.28, h * 0.63), width: 17, height: 10),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.72, h * 0.63), width: 17, height: 10),
      blushPaint,
    );

    // Olhinhos
    final Paint eyePaint = Paint()
      ..color = const Color(0xFF4A3531)
      ..style = PaintingStyle.fill;

    final Paint eyeStroke = Paint()
      ..color = const Color(0xFF4A3531)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    if (isHappy || isDreamMode) {
      final Path leftArc = Path()
        ..moveTo(w * 0.31, h * 0.55)
        ..quadraticBezierTo(w * 0.36, h * 0.47, w * 0.41, h * 0.55);
      final Path rightArc = Path()
        ..moveTo(w * 0.59, h * 0.55)
        ..quadraticBezierTo(w * 0.64, h * 0.47, w * 0.69, h * 0.55);
      canvas.drawPath(leftArc, eyeStroke);
      canvas.drawPath(rightArc, eyeStroke);
    } else if (isSad) {
      canvas.drawLine(Offset(w * 0.32, h * 0.50), Offset(w * 0.40, h * 0.57), eyeStroke);
      canvas.drawLine(Offset(w * 0.40, h * 0.50), Offset(w * 0.32, h * 0.57), eyeStroke);
      canvas.drawLine(Offset(w * 0.60, h * 0.50), Offset(w * 0.68, h * 0.57), eyeStroke);
      canvas.drawLine(Offset(w * 0.68, h * 0.50), Offset(w * 0.60, h * 0.57), eyeStroke);
    } else {
      canvas.drawCircle(Offset(w * 0.36, h * 0.54), 5.4, eyePaint);
      canvas.drawCircle(Offset(w * 0.64, h * 0.54), 5.4, eyePaint);
      final Paint shinePaint = Paint()..color = Colors.white;
      canvas.drawCircle(Offset(w * 0.345, h * 0.52), 2.1, shinePaint);
      canvas.drawCircle(Offset(w * 0.625, h * 0.52), 2.1, shinePaint);
    }

    // Narizinho rosa
    final Paint nosePaint = Paint()..color = const Color(0xFFFF758F);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.59), width: 8.5, height: 5.5),
      nosePaint,
    );

    // Boquinha fofa (:3)
    final Path mouthPath = Path()
      ..moveTo(w * 0.43, h * 0.64)
      ..quadraticBezierTo(w * 0.465, h * 0.69, w * 0.50, h * 0.64)
      ..quadraticBezierTo(w * 0.535, h * 0.69, w * 0.57, h * 0.64);
    canvas.drawPath(mouthPath, eyeStroke);

    // Bigodinhos
    final Paint whiskerPaint = Paint()
      ..color = const Color(0xFF6D4C41).withValues(alpha: 0.6)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.12, h * 0.57), Offset(w * 0.21, h * 0.59), whiskerPaint);
    canvas.drawLine(Offset(w * 0.12, h * 0.64), Offset(w * 0.21, h * 0.63), whiskerPaint);
    canvas.drawLine(Offset(w * 0.88, h * 0.57), Offset(w * 0.79, h * 0.59), whiskerPaint);
    canvas.drawLine(Offset(w * 0.88, h * 0.64), Offset(w * 0.79, h * 0.63), whiskerPaint);
  }

  void _drawHat(Canvas canvas, double w, double h) {
    final Paint outline = Paint()
      ..color = const Color(0xFF6D4C41)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    if (hatStyle == HatStyle.bow) {
      final Paint bowPaint = Paint()..color = const Color(0xFFFF4D6D);
      final Path leftLoop = Path()
        ..moveTo(w * 0.50, h * 0.27)
        ..quadraticBezierTo(w * 0.34, h * 0.17, w * 0.36, h * 0.31)
        ..quadraticBezierTo(w * 0.42, h * 0.33, w * 0.50, h * 0.27);
      final Path rightLoop = Path()
        ..moveTo(w * 0.50, h * 0.27)
        ..quadraticBezierTo(w * 0.66, h * 0.17, w * 0.64, h * 0.31)
        ..quadraticBezierTo(w * 0.58, h * 0.33, w * 0.50, h * 0.27);
      canvas.drawPath(leftLoop, bowPaint);
      canvas.drawPath(leftLoop, outline);
      canvas.drawPath(rightLoop, bowPaint);
      canvas.drawPath(rightLoop, outline);
      canvas.drawCircle(Offset(w * 0.50, h * 0.27), 5.5, bowPaint);
      canvas.drawCircle(Offset(w * 0.50, h * 0.27), 5.5, outline);
    } else if (hatStyle == HatStyle.crown) {
      final Paint crownPaint = Paint()..color = const Color(0xFFFFD166);
      final Path crown = Path()
        ..moveTo(w * 0.35, h * 0.30)
        ..lineTo(w * 0.33, h * 0.17)
        ..lineTo(w * 0.43, h * 0.24)
        ..lineTo(w * 0.50, h * 0.15)
        ..lineTo(w * 0.57, h * 0.24)
        ..lineTo(w * 0.67, h * 0.17)
        ..lineTo(w * 0.65, h * 0.30)
        ..close();
      canvas.drawPath(crown, crownPaint);
      canvas.drawPath(crown, outline);
    } else {
      final Paint bunnyWhite = Paint()..color = Colors.white;
      final Paint bunnyPink = Paint()..color = const Color(0xFFFFCCD5);
      final RRect leftEar = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.39, h * 0.17), width: 13, height: 26),
        const Radius.circular(8),
      );
      final RRect rightEar = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.61, h * 0.17), width: 13, height: 26),
        const Radius.circular(8),
      );
      canvas.drawRRect(leftEar, bunnyWhite);
      canvas.drawRRect(leftEar, outline);
      canvas.drawRRect(rightEar, bunnyWhite);
      canvas.drawRRect(rightEar, outline);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.39, h * 0.17), width: 6, height: 14),
        bunnyPink,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.61, h * 0.17), width: 6, height: 14),
        bunnyPink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant MochiCatDeluxePainter oldDelegate) {
    return oldDelegate.isHappy != isHappy ||
        oldDelegate.isSad != isSad ||
        oldDelegate.isLoving != isLoving ||
        oldDelegate.isDreamMode != isDreamMode ||
        oldDelegate.hatStyle != hatStyle ||
        oldDelegate.wiggle != wiggle;
  }
}
