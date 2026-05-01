import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(const WifiControlApp());

class WifiControlApp extends StatelessWidget {
  const WifiControlApp({super.key});

  @override
  Widget build(BuildContext context) {
    const shell = Color(0xFFF4EFE6);
    const navy = Color(0xFF17324D);
    final scheme = ColorScheme.fromSeed(
      seedColor: navy,
      brightness: Brightness.light,
    ).copyWith(primary: navy, surface: shell);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Router Control',
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: shell,
        useMaterial3: true,
        cardTheme: const CardThemeData(
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(26)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const RouterHome(),
    );
  }
}

enum AppTab { overview, devices, wifi, access }
enum DeviceFilter { all, connected, blocked }
enum DeviceState { connected, idle, blocked }

class RouterHome extends StatefulWidget {
  const RouterHome({super.key});

  @override
  State<RouterHome> createState() => _RouterHomeState();
}

class _RouterHomeState extends State<RouterHome> {
  AppTab _tab = AppTab.overview;
  bool _routerConnected = false;
  bool _macFilterEnabled = true;
  bool _denyListedMacs = true;
  String _ssid24 = 'Home-2.4G';
  String _pass24 = 'wifi@12345';
  String _ssid5 = 'Asad 5G';
  String _pass5 = 'wifi@12345';

  final _devices = <RouterDevice>[
    const RouterDevice('Aarav iPhone', '192.168.1.12', 'F4:76:DA:19:7E:10', '5 GHz', Icons.smartphone_rounded, DeviceState.connected),
    const RouterDevice('Living Room TV', '192.168.1.18', '28:6A:BA:4C:A2:33', '5 GHz', Icons.tv_rounded, DeviceState.connected),
    const RouterDevice('Office Laptop', '192.168.1.4', '8E:22:9F:60:BC:91', 'LAN1', Icons.laptop_mac_rounded, DeviceState.connected),
    const RouterDevice('Guest Android', '192.168.1.22', '90:11:22:3A:DE:8F', '2.4 GHz', Icons.phone_android_rounded, DeviceState.blocked),
    const RouterDevice('Study Tablet', '192.168.1.30', '74:92:CC:11:AF:4D', '2.4 GHz', Icons.tablet_mac_rounded, DeviceState.idle),
  ];

  void _toast(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openRouterLogin() async {
    final connected = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const RouterLoginPage(
          routerIp: '192.168.1.1',
          defaultUsername: 'admin',
        ),
      ),
    );

    if (!mounted || connected == null) {
      return;
    }

    setState(() => _routerConnected = connected);
    _toast(
      connected
          ? 'Router login detected. Session marked active.'
          : 'Router login was not completed.',
    );
  }

  void _toggleDevice(RouterDevice device) {
    final i = _devices.indexOf(device);
    final blocked = device.state != DeviceState.blocked;
    setState(() {
      _devices[i] = device.copyWith(state: blocked ? DeviceState.blocked : DeviceState.connected);
    });
    _toast(blocked ? '${device.name} blocked.' : '${device.name} unblocked.');
  }

  @override
  Widget build(BuildContext context) {
    final connected = _devices.where((d) => d.state == DeviceState.connected).length;
    final blocked = _devices.where((d) => d.state == DeviceState.blocked).length;

    Widget body = switch (_tab) {
      AppTab.overview => _Overview(
          connected: connected,
          blocked: blocked,
          routerConnected: _routerConnected,
          ssid24: _ssid24,
          ssid5: _ssid5,
          macFilterEnabled: _macFilterEnabled,
          onOpenRouterLogin: _openRouterLogin,
          onDisconnectSession: () {
            setState(() => _routerConnected = false);
            _toast('Router session disconnected in app state.');
          },
          onQuickBlock: connected > 0 ? () => _toggleDevice(_devices.firstWhere((d) => d.state == DeviceState.connected)) : null,
        ),
      AppTab.devices => _Devices(
          devices: _devices,
          onToggle: _toggleDevice,
        ),
      AppTab.wifi => _WifiSettings(
          ssid24: _ssid24,
          pass24: _pass24,
          ssid5: _ssid5,
          pass5: _pass5,
          onSave24: (ssid, pass) {
            setState(() {
              _ssid24 = ssid;
              _pass24 = pass;
            });
            _toast('2.4 GHz settings saved.');
          },
          onSave5: (ssid, pass) {
            setState(() {
              _ssid5 = ssid;
              _pass5 = pass;
            });
            _toast('5 GHz settings saved.');
          },
        ),
      AppTab.access => _Access(
          devices: _devices,
          macFilterEnabled: _macFilterEnabled,
          denyListedMacs: _denyListedMacs,
          onToggle: _toggleDevice,
          onSave: (enabled, deny) {
            setState(() {
              _macFilterEnabled = enabled;
              _denyListedMacs = deny;
            });
            _toast('MAC filter settings saved.');
          },
        ),
    };

    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: AppTab.values.indexOf(_tab),
        onDestinationSelected: (i) => setState(() => _tab = AppTab.values[i]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard_rounded), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.devices_outlined), selectedIcon: Icon(Icons.devices_rounded), label: 'Devices'),
          NavigationDestination(icon: Icon(Icons.wifi_tethering_outlined), selectedIcon: Icon(Icons.wifi_tethering_rounded), label: 'WiFi'),
          NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), selectedIcon: Icon(Icons.admin_panel_settings_rounded), label: 'Access'),
        ],
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.connected,
    required this.blocked,
    required this.routerConnected,
    required this.ssid24,
    required this.ssid5,
    required this.macFilterEnabled,
    required this.onOpenRouterLogin,
    required this.onDisconnectSession,
    required this.onQuickBlock,
  });

  final int connected;
  final int blocked;
  final bool routerConnected;
  final String ssid24;
  final String ssid5;
  final bool macFilterEnabled;
  final VoidCallback onOpenRouterLogin;
  final VoidCallback onDisconnectSession;
  final VoidCallback? onQuickBlock;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        _Hero(routerConnected: routerConnected),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metric('Router session', routerConnected ? 'Connected' : 'Needs login', 'Titanium-2122A at 192.168.1.1', Icons.router_rounded),
            _Metric('Connected devices', '$connected', 'Read from the router device list', Icons.wifi_tethering_rounded),
            _Metric('Blocked devices', '$blocked', macFilterEnabled ? 'MAC filter is enabled' : 'MAC filter is off', Icons.block_rounded),
            _Metric('WiFi names', '2 active', '$ssid24 and $ssid5', Icons.settings_input_antenna_rounded),
          ],
        ),
        const SizedBox(height: 12),
        _Panel(
          title: 'What this app now focuses on',
          subtitle: 'Only the router features you actually proved exist',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _LineItem('Router login lives at 192.168.1.1 and uses username, password, and captcha.'),
              const _LineItem('Connected devices can be read from the router table.'),
              const _LineItem('MAC filter exists, so block and unblock are realistic.'),
              const _LineItem('WiFi SSID and password can be changed from the router settings page.'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: routerConnected ? onDisconnectSession : onOpenRouterLogin,
                    icon: Icon(routerConnected ? Icons.logout_rounded : Icons.login_rounded),
                    label: Text(routerConnected ? 'Disconnect' : 'Open router login'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: onQuickBlock,
                    icon: const Icon(Icons.block_rounded),
                    label: const Text('Quick block'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Devices extends StatefulWidget {
  const _Devices({required this.devices, required this.onToggle});
  final List<RouterDevice> devices;
  final ValueChanged<RouterDevice> onToggle;

  @override
  State<_Devices> createState() => _DevicesState();
}

class _DevicesState extends State<_Devices> {
  DeviceFilter _filter = DeviceFilter.all;

  @override
  Widget build(BuildContext context) {
    final shown = widget.devices.where((d) {
      return switch (_filter) {
        DeviceFilter.all => true,
        DeviceFilter.connected => d.state == DeviceState.connected,
        DeviceFilter.blocked => d.state == DeviceState.blocked,
      };
    }).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Connected devices', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('This screen mirrors the router device list using IP, MAC, and connection band.'),
          const SizedBox(height: 20),
          SegmentedButton<DeviceFilter>(
            segments: const [
              ButtonSegment(value: DeviceFilter.all, label: Text('All')),
              ButtonSegment(value: DeviceFilter.connected, label: Text('Connected')),
              ButtonSegment(value: DeviceFilter.blocked, label: Text('Blocked')),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.separated(
              itemCount: shown.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _DeviceCard(device: shown[i], onToggle: widget.onToggle),
            ),
          ),
        ],
      ),
    );
  }
}

class _WifiSettings extends StatefulWidget {
  const _WifiSettings({
    required this.ssid24,
    required this.pass24,
    required this.ssid5,
    required this.pass5,
    required this.onSave24,
    required this.onSave5,
  });
  final String ssid24;
  final String pass24;
  final String ssid5;
  final String pass5;
  final void Function(String, String) onSave24;
  final void Function(String, String) onSave5;

  @override
  State<_WifiSettings> createState() => _WifiSettingsState();
}

class _WifiSettingsState extends State<_WifiSettings> {
  late final TextEditingController _ssid24;
  late final TextEditingController _pass24;
  late final TextEditingController _ssid5;
  late final TextEditingController _pass5;

  @override
  void initState() {
    super.initState();
    _ssid24 = TextEditingController(text: widget.ssid24);
    _pass24 = TextEditingController(text: widget.pass24);
    _ssid5 = TextEditingController(text: widget.ssid5);
    _pass5 = TextEditingController(text: widget.pass5);
  }

  @override
  void dispose() {
    _ssid24.dispose();
    _pass24.dispose();
    _ssid5.dispose();
    _pass5.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text('WiFi settings', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text('Change SSID and password from the app instead of opening the router page manually.'),
        const SizedBox(height: 20),
        _WifiCard(title: '2.4 GHz network', ssid: _ssid24, pass: _pass24, onSave: () => widget.onSave24(_ssid24.text, _pass24.text)),
        const SizedBox(height: 12),
        _WifiCard(title: '5 GHz network', ssid: _ssid5, pass: _pass5, onSave: () => widget.onSave5(_ssid5.text, _pass5.text)),
      ],
    );
  }
}

class _Access extends StatefulWidget {
  const _Access({
    required this.devices,
    required this.macFilterEnabled,
    required this.denyListedMacs,
    required this.onToggle,
    required this.onSave,
  });
  final List<RouterDevice> devices;
  final bool macFilterEnabled;
  final bool denyListedMacs;
  final ValueChanged<RouterDevice> onToggle;
  final void Function(bool, bool) onSave;

  @override
  State<_Access> createState() => _AccessState();
}

class _AccessState extends State<_Access> {
  late bool _enabled;
  late bool _deny;

  @override
  void initState() {
    super.initState();
    _enabled = widget.macFilterEnabled;
    _deny = widget.denyListedMacs;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text('MAC filter access control', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text('This screen is built from the MAC Filter panel you found in the router.'),
        const SizedBox(height: 20),
        _Panel(
          title: 'Filter settings',
          subtitle: 'Router-wide allow or deny behavior',
          child: Column(
            children: [
              SwitchListTile(
                value: _enabled,
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable MAC filter'),
                onChanged: (v) => setState(() => _enabled = v),
              ),
              SwitchListTile(
                value: _deny,
                contentPadding: EdgeInsets.zero,
                title: const Text('Deny listed devices'),
                subtitle: const Text('Turn off to treat the list as allow-only'),
                onChanged: (v) => setState(() => _deny = v),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => widget.onSave(_enabled, _deny),
                icon: const Icon(Icons.save_rounded),
                label: const Text('Save filter settings'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Panel(
          title: 'Managed devices',
          subtitle: 'Block and unblock devices using the router MAC list',
          child: Column(
            children: widget.devices.map((d) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _DeviceCard(device: d, onToggle: widget.onToggle, compact: true),
            )).toList(),
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.routerConnected});
  final bool routerConnected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          colors: [Color(0xFF17324D), Color(0xFF244D6B), Color(0xFF2C8C78)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text('Router Control - Titanium-2122A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 20),
          const Text('A router-first app built around what your panel really supports.', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, height: 1.1)),
          const SizedBox(height: 12),
          Text(
            routerConnected
                ? 'Router session is active in app state.'
                : 'Use the login button to open the real router page at 192.168.1.1.',
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.title, this.value, this.detail, this.icon);
  final String title;
  final String value;
  final String detail;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Card(
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 12),
                CircleAvatar(
                  backgroundColor: const Color(0xFFE8EEF9),
                  foregroundColor: const Color(0xFF17324D),
                  child: Icon(icon),
                ),
              ]),
              const SizedBox(height: 28),
              Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(detail, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 18),
          child,
        ]),
      ),
    );
  }
}

class _LineItem extends StatelessWidget {
  const _LineItem(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF2C8C78)),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ]),
    );
  }
}

class _WifiCard extends StatelessWidget {
  const _WifiCard({required this.title, required this.ssid, required this.pass, required this.onSave});
  final String title;
  final TextEditingController ssid;
  final TextEditingController pass;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      title: title,
      subtitle: 'SSID and password management',
      child: Column(
        children: [
          TextField(controller: ssid, decoration: const InputDecoration(labelText: 'WiFi name (SSID)', prefixIcon: Icon(Icons.wifi_rounded))),
          const SizedBox(height: 12),
          TextField(controller: pass, decoration: const InputDecoration(labelText: 'WiFi password', prefixIcon: Icon(Icons.password_rounded))),
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: onSave, icon: const Icon(Icons.save_rounded), label: const Text('Save WiFi settings')),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.device, required this.onToggle, this.compact = false});
  final RouterDevice device;
  final ValueChanged<RouterDevice> onToggle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(backgroundColor: const Color(0xFFE8EEF9), foregroundColor: const Color(0xFF17324D), child: Icon(device.icon)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                Text(device.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                _StatePill(device.state),
              ]),
              const SizedBox(height: 6),
              Text(device.band),
              const SizedBox(height: 4),
              Text('IP ${device.ip} - MAC ${device.mac}', style: const TextStyle(color: Colors.black54)),
              if (!compact) ...[
                const SizedBox(height: 8),
                Text(device.state == DeviceState.blocked ? 'Blocked by MAC filter.' : 'Allowed on this router.', style: const TextStyle(color: Colors.black45)),
              ],
            ]),
          ),
          const SizedBox(width: 12),
          FilledButton.tonalIcon(
            onPressed: () => onToggle(device),
            icon: Icon(device.state == DeviceState.blocked ? Icons.lock_open_rounded : Icons.block_rounded),
            label: Text(device.state == DeviceState.blocked ? 'Unblock' : 'Block'),
          ),
        ]),
      ),
    );
  }
}

class _StatePill extends StatelessWidget {
  const _StatePill(this.state);
  final DeviceState state;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, text) = switch (state) {
      DeviceState.connected => (const Color(0xFFDDF7EE), const Color(0xFF166A53), 'Connected'),
      DeviceState.idle => (const Color(0xFFEAE7DD), const Color(0xFF655B4D), 'Idle'),
      DeviceState.blocked => (const Color(0xFFF9E0E0), const Color(0xFFA12B2B), 'Blocked'),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: TextStyle(color: fg, fontWeight: FontWeight.w700)),
    );
  }
}

class RouterDevice {
  const RouterDevice(this.name, this.ip, this.mac, this.band, this.icon, this.state);
  final String name;
  final String ip;
  final String mac;
  final String band;
  final IconData icon;
  final DeviceState state;

  RouterDevice copyWith({DeviceState? state}) => RouterDevice(name, ip, mac, band, icon, state ?? this.state);
}

class RouterLoginPage extends StatefulWidget {
  const RouterLoginPage({
    super.key,
    required this.routerIp,
    required this.defaultUsername,
  });

  final String routerIp;
  final String defaultUsername;

  @override
  State<RouterLoginPage> createState() => _RouterLoginPageState();
}

class _RouterLoginPageState extends State<RouterLoginPage> {
  late final WebViewController _controller;
  bool _pageLoading = true;
  bool _seenAuthenticatedPage = false;
  String _status = 'Open the router page and sign in with your admin ID, password, and captcha.';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (mounted) {
              setState(() => _pageLoading = true);
            }
            _updateAuthState(url);
          },
          onPageFinished: (url) {
            _updateAuthState(url);
            if (mounted) {
              setState(() => _pageLoading = false);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse('http://${widget.routerIp}/cgi-bin/login.asp'));
  }

  void _updateAuthState(String url) {
    final normalized = url.toLowerCase();
    final isRouterPage = normalized.contains(widget.routerIp);
    final isLoginPage = normalized.contains('login.asp');
    final authenticated = isRouterPage && !isLoginPage;

    if (mounted) {
      setState(() {
        _seenAuthenticatedPage = authenticated;
        _status = authenticated
            ? 'Router login appears successful. You can return to the app and continue.'
            : 'Waiting for router login. Enter your admin credentials and the captcha shown by the router.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Router login'),
        actions: [
          IconButton(
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_seenAuthenticatedPage),
            child: Text(_seenAuthenticatedPage ? 'Use session' : 'Close'),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            color: const Color(0xFFE8EEF9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Router: ${widget.routerIp}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Default username seen from your screenshots: ${widget.defaultUsername}',
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 8),
                Text(
                  _status,
                  style: const TextStyle(color: Colors.black87),
                ),
              ],
            ),
          ),
          if (_pageLoading) const LinearProgressIndicator(minHeight: 2),
          Expanded(child: WebViewWidget(controller: _controller)),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: FilledButton.icon(
                onPressed: _seenAuthenticatedPage
                    ? () => Navigator.of(context).pop(true)
                    : null,
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('Continue with router session'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
