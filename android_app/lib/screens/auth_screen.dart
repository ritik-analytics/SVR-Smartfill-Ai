import 'package:material_ui/material_ui.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  final AppState state;
  const AuthScreen({super.key, required this.state});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  bool isRegister = false;
  bool obscure = true;
  String? errorMsg;
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _orgCtrl = TextEditingController();
  late final AnimationController _orb;

  @override
  void initState() {
    super.initState();
    _orb = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _orb.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _orgCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => errorMsg = null);
    try {
      if (isRegister) {
        await widget.state.register(
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passCtrl.text,
          organization: _orgCtrl.text,
        );
      } else {
        await widget.state.login(_emailCtrl.text, _passCtrl.text);
      }
    } catch (e) {
      setState(() => errorMsg = e.toString());
    }
  }

  void _showApiSheet() {
    final ctrl = TextEditingController(text: widget.state.apiUrl);
    String? pingResult;
    bool pinging = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.state.s.serverSettings,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(
                'Use http://10.0.2.2:8000 for Android Emulator or your FastAPI HTTPS / LAN URL.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.muted(ctx)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Backend Base URL',
                  prefixIcon: Icon(Icons.dns_rounded),
                ),
              ),
              if (pingResult != null) ...[
                const SizedBox(height: 10),
                Text(pingResult!, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: pinging
                          ? null
                          : () async {
                              setModal(() => pinging = true);
                              await widget.state.updateApiUrl(ctrl.text);
                              final r = await widget.state.pingServer();
                              setModal(() {
                                pingResult = r;
                                pinging = false;
                              });
                            },
                      icon: const Icon(Icons.wifi_tethering_rounded, size: 18),
                      label: Text(pinging ? 'Testing...' : 'Ping API'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await widget.state.updateApiUrl(ctrl.text);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(widget.state.s.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final dark = AppTheme.isDark(context);

    return Scaffold(
      body: Stack(
        children: [
          // Deep navy dynamic brand backdrop
          AnimatedBuilder(
            animation: _orb,
            builder: (context, _) {
              final t = _orb.value;
              return Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [SvrColors.navy, Color(0xFF122140), Color(0xFF0A1224)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -70 + (t * 25),
                      right: -50 - (t * 15),
                      child: Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: SvrColors.lime.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 110 - (t * 30),
                      left: -65,
                      child: Container(
                        width: 210,
                        height: 210,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: SvrColors.cobalt.withValues(alpha: 0.18),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top utility controls
                  Row(
                    children: [
                      const SvrLogo(size: 40),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SVR SmartFill AI',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            'V5 Mobile Workspace',
                            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5),
                          ),
                        ],
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: widget.state.toggleLanguage,
                        style: TextButton.styleFrom(
                          foregroundColor: SvrColors.lime,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                        child: Text(widget.state.isHindi ? 'English' : 'हिन्दी',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                      IconButton(
                        onPressed: widget.state.toggleTheme,
                        icon: Icon(
                          dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          color: Colors.white70,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Text(
                    s.welcomeTitle,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 29,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.tagline,
                    style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 14, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  // Highlight CTA: Launch Interactive Demo instantly!
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: SvrColors.lime.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: SvrColors.lime.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: SvrColors.lime,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.bolt_rounded, color: SvrColors.navy, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.tryDemo,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                s.demoNote,
                                style: const TextStyle(color: Color(0xFFD9F99D), fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filled(
                          onPressed: widget.state.launchDemo,
                          style: IconButton.styleFrom(
                            backgroundColor: SvrColors.lime,
                            foregroundColor: SvrColors.navy,
                          ),
                          icon: const Icon(Icons.arrow_forward_rounded),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Auth card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: dark ? SvrColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 28,
                          offset: Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Segmented switch
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: dark ? SvrColors.darkCardAlt : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _SegmentBtn(
                                    label: s.signIn,
                                    selected: !isRegister,
                                    onTap: () => setState(() {
                                      isRegister = false;
                                      errorMsg = null;
                                    }),
                                  ),
                                ),
                                Expanded(
                                  child: _SegmentBtn(
                                    label: s.createWorkspace,
                                    selected: isRegister,
                                    onTap: () => setState(() {
                                      isRegister = true;
                                      errorMsg = null;
                                    }),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          if (isRegister) ...[
                            TextFormField(
                              controller: _nameCtrl,
                              decoration: InputDecoration(
                                labelText: s.fullName,
                                prefixIcon: const Icon(Icons.person_outline_rounded),
                              ),
                              validator: (v) => (v == null || v.trim().length < 2)
                                  ? 'Enter your full name'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: s.email,
                              prefixIcon: const Icon(Icons.mail_outline_rounded),
                            ),
                            validator: (v) =>
                                (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passCtrl,
                            obscureText: obscure,
                            decoration: InputDecoration(
                              labelText: s.password,
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => obscure = !obscure),
                                icon: Icon(
                                    obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                              ),
                            ),
                            validator: (v) => (v == null || v.length < 10)
                                ? 'Minimum 10 characters required'
                                : null,
                          ),
                          if (isRegister) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _orgCtrl,
                              decoration: InputDecoration(
                                labelText: s.organization,
                                prefixIcon: const Icon(Icons.apartment_rounded),
                              ),
                              validator: (v) => (v == null || v.trim().length < 2)
                                  ? 'Enter organization name'
                                  : null,
                            ),
                          ],
                          if (errorMsg != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: SvrColors.danger.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                errorMsg!,
                                style: const TextStyle(color: SvrColors.danger, fontSize: 12.5),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: widget.state.loading ? null : _submit,
                            child: widget.state.loading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2.2),
                                  )
                                : Text(isRegister ? s.createWorkspace : s.signIn),
                          ),
                          const SizedBox(height: 10),
                          TextButton.icon(
                            onPressed: _showApiSheet,
                            icon: const Icon(Icons.settings_ethernet_rounded, size: 17),
                            label: Text('${s.configureApi} (${widget.state.apiUrl})',
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    s.idMaskNotice,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11.5, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SegmentBtn({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? (dark ? SvrColors.lime : SvrColors.navy) : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected
                ? (dark ? SvrColors.navy : Colors.white)
                : AppTheme.muted(context),
          ),
        ),
      ),
    );
  }
}
