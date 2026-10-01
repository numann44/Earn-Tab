import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/constants/usa_locations.dart';
import '../data/constants/work_travel_jobs.dart';
import '../models/onboarding_data.dart';
import '../providers/auth_provider.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _totalSteps = 6;
  static const Color _green = Color(0xFF047A43);
  static const Color _navy = Color(0xFF06183D);
  static const Color _softGreen = Color(0xFFEFFAF4);

  int _step = 0;
  String? _state = 'California';
  String? _city = 'Los Angeles';
  String? _mainJobType = 'Restaurant Server';
  double _hourlyWage = 15;
  int _weeklyHours = 50;
  String? _housingType;
  double _savingsGoal = 6000;

  bool get _canContinue {
    switch (_step) {
      case 0:
        return _state?.isNotEmpty == true && _city?.isNotEmpty == true;
      case 1:
        return _mainJobType?.isNotEmpty == true;
      case 4:
        return _housingType?.isNotEmpty == true;
      default:
        return true;
    }
  }

  void _back() {
    if (_step == 0) return;
    setState(() => _step--);
  }

  Future<void> _continue() async {
    if (!_canContinue) {
      _showMessage('Please complete this step before continuing.');
      return;
    }

    if (_step < _totalSteps - 1) {
      setState(() => _step++);
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.completeOnboarding(
      OnboardingData(
        state: _state!,
        city: _city!,
        mainJobType: _mainJobType!,
        hourlyWage: _hourlyWage,
        weeklyHours: _weeklyHours,
        housingType: _housingType!,
        savingsGoal: _savingsGoal,
      ),
    );

    if (!mounted || success) return;
    _showMessage(
      authProvider.error ??
          'We could not save your setup. Please check your connection and try again.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade500,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isCompleting = authProvider.isLoading && _step == _totalSteps - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(
                      step: _step,
                      totalSteps: _totalSteps,
                      canGoBack: _step > 0,
                      onBack: _back,
                    ),
                    const SizedBox(height: 30),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: _buildStep(),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
              child: _ContinueButton(
                enabled: _canContinue && !isCompleting,
                loading: isCompleting,
                onPressed: _continue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _StepShell(
          key: const ValueKey('location'),
          title: 'Where are you spending your summer?',
          subtitle: 'This helps us give you local insights and better tips.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DropdownField(
                label: 'Select your state',
                value: _state,
                icon: '🇺🇸',
                items: usaStates,
                onChanged: (value) {
                  setState(() {
                    _state = value;
                    final cities = getCitiesForState(value);
                    _city = cities.contains(_city)
                        ? _city
                        : (cities.isNotEmpty ? cities.first : null);
                  });
                },
              ),
              const SizedBox(height: 22),
              _DropdownField(
                label: 'Select your city',
                value: _city,
                iconWidget: const Icon(Icons.location_on, color: Colors.red),
                items: getCitiesForState(_state),
                onChanged: (value) => setState(() => _city = value),
              ),
              const SizedBox(height: 36),
              _InsightCard(
                icon: Icons.bar_chart_rounded,
                text:
                    'Students in ${_state ?? 'your state'} spend 34% more on transport.',
              ),
            ],
          ),
        );
      case 1:
        return _StepShell(
          key: const ValueKey('job'),
          title: "What's your main job?",
          subtitle: 'You can change this later.',
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.18,
            children: workTravelJobOptions
                .map(
                  (choice) => _SelectableTile(
                    title: choice.title,
                    visual: Text(
                      choice.emoji,
                      style: TextStyle(
                        fontSize: choice.emoji == '•••' ? 28 : 34,
                        color: Colors.grey,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    selected: _mainJobType == choice.title,
                    onTap: () => setState(() => _mainJobType = choice.title),
                  ),
                )
                .toList(),
          ),
        );
      case 2:
        final monthly = (_hourlyWage * _weeklyHours * 4).round();
        return _StepShell(
          key: const ValueKey('wage'),
          title: "What's your hourly wage?",
          subtitle: 'Include base pay before tips.',
          child: Column(
            children: [
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    '\$',
                    style: TextStyle(
                      color: _green,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: _cardShadow,
                    ),
                    child: Text(
                      _hourlyWage.round().toString(),
                      style: const TextStyle(
                        color: _green,
                        fontSize: 76,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 13),
                    child: Text(
                      '.00 /hr',
                      style: TextStyle(
                        color: _green,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 34),
              Row(
                children: [
                  _RoundIconButton(
                    icon: Icons.remove,
                    onTap: () => setState(
                      () => _hourlyWage = (_hourlyWage - 1).clamp(8, 40),
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      value: _hourlyWage,
                      min: 8,
                      max: 40,
                      divisions: 32,
                      activeColor: _green,
                      inactiveColor: Colors.grey.shade200,
                      onChanged: (value) =>
                          setState(() => _hourlyWage = value.roundToDouble()),
                    ),
                  ),
                  _RoundIconButton(
                    icon: Icons.add,
                    onTap: () => setState(
                      () => _hourlyWage = (_hourlyWage + 1).clamp(8, 40),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 44),
              _InsightCard(
                icon: Icons.savings_rounded,
                text:
                    'At \$${_hourlyWage.round()}/hr and ${_weeklyHours}h/week, your estimated monthly income could be about \$${_formatMoney(monthly)}.',
              ),
            ],
          ),
        );
      case 3:
        final monthlyLow = (_hourlyWage * _weeklyHours * 4).round();
        final monthlyHigh = (monthlyLow * 1.12).round();
        return _StepShell(
          key: const ValueKey('hours'),
          title: 'How many hours will you work per week?',
          subtitle: 'Be realistic, you can adjust later.',
          child: Column(
            children: [
              const SizedBox(height: 20),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: _weeklyHours.toString(),
                      style: const TextStyle(
                        color: _green,
                        fontSize: 84,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const TextSpan(
                      text: ' hrs',
                      style: TextStyle(
                        color: _green,
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Slider(
                value: _weeklyHours.toDouble(),
                min: 20,
                max: 80,
                divisions: 60,
                activeColor: _green,
                inactiveColor: Colors.grey.shade200,
                onChanged: (value) =>
                    setState(() => _weeklyHours = value.round()),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('20h', style: TextStyle(color: Colors.grey.shade600)),
                    Text('80h', style: TextStyle(color: Colors.grey.shade600)),
                  ],
                ),
              ),
              const SizedBox(height: 42),
              _InsightCard(
                icon: Icons.timer_outlined,
                text:
                    'At ${_weeklyHours}h/week, you could earn around \$${_formatMoney(monthlyLow)} - \$${_formatMoney(monthlyHigh)} per month.',
              ),
            ],
          ),
        );
      case 4:
        return _StepShell(
          key: const ValueKey('housing'),
          title: 'Where will you be staying?',
          subtitle: 'Your biggest expense is usually housing.',
          child: Column(
            children: [
              _HousingChoice(
                icon: Icons.home_work_outlined,
                label: 'Employer housing',
                selected: _housingType == 'Employer housing',
                onTap: () => setState(() => _housingType = 'Employer housing'),
              ),
              _HousingChoice(
                icon: Icons.groups_2_outlined,
                label: 'Shared apartment',
                selected: _housingType == 'Shared apartment',
                onTap: () => setState(() => _housingType = 'Shared apartment'),
              ),
              _HousingChoice(
                icon: Icons.house_siding_outlined,
                label: 'Airbnb / temporary',
                selected: _housingType == 'Airbnb / temporary',
                onTap: () =>
                    setState(() => _housingType = 'Airbnb / temporary'),
              ),
              _HousingChoice(
                icon: Icons.diversity_3_outlined,
                label: 'With friends',
                selected: _housingType == 'With friends',
                onTap: () => setState(() => _housingType = 'With friends'),
              ),
              _HousingChoice(
                icon: Icons.help_outline_rounded,
                label: 'Not decided yet',
                selected: _housingType == 'Not decided yet',
                onTap: () => setState(() => _housingType = 'Not decided yet'),
              ),
            ],
          ),
        );
      default:
        final weeklyNeed = (_savingsGoal / 14).round();
        return _StepShell(
          key: const ValueKey('savings'),
          title: 'How much do you want to save this summer?',
          subtitle:
              "Set your target savings goal and we'll help you stay on track.",
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.grey.shade100),
                  boxShadow: _cardShadow,
                ),
                child: Column(
                  children: [
                    Text(
                      'My savings goal',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '\$${_formatMoney(_savingsGoal.round())}',
                      style: const TextStyle(
                        color: _green,
                        fontSize: 60,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Slider(
                      value: _savingsGoal,
                      min: 1000,
                      max: 20000,
                      divisions: 19,
                      activeColor: _green,
                      inactiveColor: Colors.grey.shade200,
                      onChanged: (value) =>
                          setState(() => _savingsGoal = value.roundToDouble()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children:
                          const [
                                Text('\$1,000'),
                                Text('\$7,000'),
                                Text('\$14,000'),
                                Text('\$20,000+'),
                              ]
                              .map(
                                (text) => DefaultTextStyle(
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  child: text,
                                ),
                              )
                              .toList(),
                    ),
                    const SizedBox(height: 24),
                    _InsightCard(
                      icon: Icons.track_changes_rounded,
                      text:
                          'To reach \$${_formatMoney(_savingsGoal.round())}, you need around \$${_formatMoney(weeklyNeed)} /week.',
                      compact: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Quick presets',
                style: TextStyle(color: _navy, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _PresetGoal(
                    emoji: '🐷',
                    amount: 2000,
                    selected: _savingsGoal == 2000,
                    onTap: () => setState(() => _savingsGoal = 2000),
                  ),
                  _PresetGoal(
                    emoji: '💼',
                    amount: 6000,
                    selected: _savingsGoal == 6000,
                    onTap: () => setState(() => _savingsGoal = 6000),
                  ),
                  _PresetGoal(
                    emoji: '⛳',
                    amount: 12000,
                    selected: _savingsGoal == 12000,
                    onTap: () => setState(() => _savingsGoal = 12000),
                  ),
                  _PresetGoal(
                    emoji: '🚀',
                    amount: 20000,
                    selected: _savingsGoal == 20000,
                    onTap: () => setState(() => _savingsGoal = 20000),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4FF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info, color: Color(0xFF1687F3), size: 30),
                    SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'You can always change your goal later as your plans evolve.',
                        style: TextStyle(
                          color: _navy,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }

  static List<BoxShadow> get _cardShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];

  static String _formatMoney(num value) {
    final text = value.round().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }
}

class _Header extends StatelessWidget {
  final int step;
  final int totalSteps;
  final bool canGoBack;
  final VoidCallback onBack;

  const _Header({
    required this.step,
    required this.totalSteps,
    required this.canGoBack,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 44,
              child: canGoBack
                  ? IconButton(
                      onPressed: onBack,
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: _OnboardingScreenState._green,
                      ),
                    )
                  : null,
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/icons/logoearntab.png',
                    width: 38,
                    height: 38,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'EarnTab',
                    style: TextStyle(
                      color: _OnboardingScreenState._navy,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: _OnboardingScreenState._green,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${step + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          'Step ${step + 1} of $totalSteps',
          style: const TextStyle(
            color: _OnboardingScreenState._green,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: List.generate(totalSteps, (index) {
            return Expanded(
              child: Container(
                height: 8,
                margin: EdgeInsets.only(right: index == totalSteps - 1 ? 0 : 8),
                decoration: BoxDecoration(
                  color: index <= step
                      ? _OnboardingScreenState._green
                      : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _StepShell extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _StepShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _OnboardingScreenState._navy,
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 16,
            height: 1.45,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 34),
        child,
      ],
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String? value;
  final String? icon;
  final Widget? iconWidget;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _DropdownField({
    required this.label,
    required this.value,
    this.icon,
    this.iconWidget,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveValue = items.contains(value) ? value : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: effectiveValue,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          decoration: InputDecoration(
            prefixIcon:
                iconWidget ??
                Center(
                  widthFactor: 1,
                  child: Text(icon ?? '', style: const TextStyle(fontSize: 24)),
                ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: _OnboardingScreenState._green,
                width: 1.5,
              ),
            ),
          ),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _SelectableTile extends StatelessWidget {
  final String title;
  final Widget visual;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableTile({
    required this.title,
    required this.visual,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: selected ? _OnboardingScreenState._softGreen : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? _OnboardingScreenState._green
                : Colors.grey.shade200,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            visual,
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _OnboardingScreenState._navy,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HousingChoice extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _HousingChoice({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _OnboardingScreenState._green, size: 34),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _OnboardingScreenState._navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? _OnboardingScreenState._green
                      : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: _OnboardingScreenState._green,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool compact;

  const _InsightCard({
    required this.icon,
    required this.text,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 20),
      decoration: BoxDecoration(
        color: _OnboardingScreenState._softGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: _OnboardingScreenState._green, size: 40),
          const SizedBox(width: 18),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: _OnboardingScreenState._navy,
                height: 1.45,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Icon(icon, color: _OnboardingScreenState._green),
      ),
    );
  }
}

class _PresetGoal extends StatelessWidget {
  final String emoji;
  final int amount;
  final bool selected;
  final VoidCallback onTap;

  const _PresetGoal({
    required this.emoji,
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: _SelectableTile(
          title: '\$${_OnboardingScreenState._formatMoney(amount)}',
          selected: selected,
          onTap: onTap,
          visual: Text(emoji, style: const TextStyle(fontSize: 28)),
        ),
      ),
    );
  }
}

class _ContinueButton extends StatelessWidget {
  final bool enabled;
  final bool loading;
  final VoidCallback onPressed;

  const _ContinueButton({
    required this.enabled,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: _OnboardingScreenState._green,
          disabledBackgroundColor: Colors.grey.shade300,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Continue',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(width: 22),
                  Icon(Icons.arrow_forward_rounded),
                ],
              ),
      ),
    );
  }
}
