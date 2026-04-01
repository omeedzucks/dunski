import 'package:flutter/material.dart';
import 'app_goals_screen.dart';

const Color kPrimary = Color(0xFFF5956A);

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _slides = [
    _Slide(
      icon: Icons.timer_rounded,
      iconColor: Color(0xFFF5956A),
      bgColor: Color(0xFFFFF0E8),
      accentColor: Color(0xFFFFD4B3),
      title: 'You Set the Rules',
      subtitle:
          'Choose a daily time budget for apps like Instagram, TikTok, and YouTube.\n\nWhen your time is up — they lock.',
      step: '1 of 3',
    ),
    _Slide(
      icon: Icons.bolt_rounded,
      iconColor: Color(0xFFFF9F43),
      bgColor: Color(0xFFFFF4E8),
      accentColor: Color(0xFFFFDDB3),
      title: 'Earn Time by Doing',
      subtitle:
          'Set tasks for yourself — a workout, homework, reading, whatever.\n\nComplete the task, get a screen time reward.',
      step: '2 of 3',
    ),
    _Slide(
      icon: Icons.people_rounded,
      iconColor: Color(0xFF26C281),
      bgColor: Color(0xFFEAFAF3),
      accentColor: Color(0xFFB3EDD5),
      title: 'Your Buddy Keeps You Honest',
      subtitle:
          'Snap a photo as proof of your task. Your buddy approves or denies it.\n\nNo buddy? No problem — go solo anytime.',
      step: '3 of 3',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _slides.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppGoalsScreen()),
      );
    }
  }

  void _skip() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const AppGoalsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button row
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  GestureDetector(
                    onTap: _skip,
                    child: Text(
                      'Skip',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _slides.length,
                itemBuilder: (_, i) => _SlidePage(slide: _slides[i]),
              ),
            ),

            // Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? kPrimary : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),

            const SizedBox(height: 28),

            // CTA button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: kPrimary.withValues(alpha: 0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _next,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    elevation: 0,
                  ),
                  child: Text(
                    _page == _slides.length - 1
                        ? "Let's Set My Limits →"
                        : 'Next →',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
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

class _Slide {
  final IconData icon;
  final Color iconColor;
  final Color bgColor;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String step;

  const _Slide({
    required this.icon,
    required this.iconColor,
    required this.bgColor,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.step,
  });
}

class _SlidePage extends StatelessWidget {
  final _Slide slide;

  const _SlidePage({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step label
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: slide.accentColor.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              slide.step,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: slide.iconColor,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Big illustration box
          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: slide.bgColor,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Stack(
                children: [
                  // Background decorative circles
                  Positioned(
                    top: -20,
                    right: -20,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: slide.accentColor.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -10,
                    left: -10,
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: slide.accentColor.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                  // Main icon
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: slide.iconColor.withValues(alpha: 0.2),
                            blurRadius: 30,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(
                        slide.icon,
                        size: 72,
                        color: slide.iconColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Title
          Text(
            slide.title,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A1A2E),
              height: 1.2,
            ),
          ),

          const SizedBox(height: 12),

          // Subtitle
          Text(
            slide.subtitle,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey.shade500,
              height: 1.65,
            ),
          ),

          const Spacer(flex: 1),
        ],
      ),
    );
  }
}
