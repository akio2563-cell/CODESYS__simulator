import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/simulation_provider.dart';
import '../models/fbs/motion_fb_base.dart';
import '../widgets/waveform_chart.dart';
import '../widgets/axis_status_panel.dart';
import '../widgets/st_code_view.dart';

class FbLabScreen extends StatefulWidget {
  const FbLabScreen({super.key});

  @override
  State<FbLabScreen> createState() => _FbLabScreenState();
}

class _FbLabScreenState extends State<FbLabScreen> {
  // ── Per-FB parameter controllers ──
  final _posCtrl   = TextEditingController(text: '100.0');
  final _distCtrl  = TextEditingController(text: '50.0');
  final _velCtrl   = TextEditingController(text: '100.0');
  final _accelCtrl = TextEditingController(text: '500.0');
  final _decelCtrl = TextEditingController(text: '500.0');
  bool _velPositive = true;

  final List<String> _fbNames = [
    'MC_Power',
    'MC_Home',
    'MC_MoveAbsolute',
    'MC_MoveRelative',
    'MC_MoveVelocity',
    'MC_Stop',
  ];

  int _selectedFb = 0;

  @override
  void dispose() {
    _posCtrl.dispose(); _distCtrl.dispose(); _velCtrl.dispose();
    _accelCtrl.dispose(); _decelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sim = context.watch<SimulationProvider>();
    final axis = sim.axis1;

    return Row(
      children: [
        // ── Left panel: controls + FB outputs ──
        SizedBox(
          width: 280,
          child: Column(
            children: [
              // Axis status
              AxisStatusPanel(axis: axis),
              const SizedBox(height: 8),
              // FB output status
              _buildFbOutputs(sim),
              const SizedBox(height: 8),
              // Power toggle + reset
              _buildPowerRow(sim),
              const SizedBox(height: 8),
              // FB selector tabs
              _buildFbTabs(),
              const SizedBox(height: 8),
              // FB-specific controls
              Expanded(child: _buildFbControls(sim)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // ── Right panel: waveform + ST code ──
        Expanded(
          child: Column(
            children: [
              // Waveform chart
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('Waveform',
                            style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.bold)),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: sim.clearWaveform,
                          icon: const Icon(Icons.clear, size: 14),
                          label: const Text('Clear', style: TextStyle(fontSize: 11)),
                          style: TextButton.styleFrom(
                              foregroundColor: Colors.white38),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: WaveformChart(waveform: axis.waveform),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // ST code example
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ST コード例',
                        style: TextStyle(
                            color: Colors.white70,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Expanded(
                      child: SingleChildScrollView(
                        child: StCodeView(code: _getStExample(sim)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPowerRow(SimulationProvider sim) {
    final powered = sim.axis1.isPowered;
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => sim.setAxisPower(!powered),
            icon: Icon(powered ? Icons.power_off : Icons.power),
            label: Text(powered ? 'Disable (MC_Power)' : 'Enable (MC_Power)'),
            style: ElevatedButton.styleFrom(
              backgroundColor: powered
                  ? const Color(0xFF4CAF50).withOpacity(0.3)
                  : const Color(0xFF607D8B).withOpacity(0.3),
              foregroundColor: powered ? Colors.greenAccent : Colors.white70,
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
        const SizedBox(width: 6),
        IconButton(
          onPressed: sim.resetAxis,
          icon: const Icon(Icons.refresh, size: 18),
          tooltip: 'Reset (MC_Reset)',
          color: Colors.orangeAccent,
          style: IconButton.styleFrom(
            backgroundColor: Colors.orangeAccent.withOpacity(0.1),
          ),
        ),
      ],
    );
  }

  Widget _buildFbTabs() {
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _fbNames.length - 2, // exclude Power and Home from tabs
        separatorBuilder: (_, __) => const SizedBox(width: 4),
        itemBuilder: (ctx, i) {
          final idx = i + 2; // MC_MoveAbsolute starts at index 2
          final selected = _selectedFb == idx;
          return InkWell(
            onTap: () => setState(() => _selectedFb = idx),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.blueAccent.withOpacity(0.25)
                    : Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                    color: selected ? Colors.blueAccent : Colors.white12),
              ),
              child: Text(
                _fbNames[idx].replaceFirst('MC_', ''),
                style: TextStyle(
                    fontSize: 11,
                    color: selected ? Colors.blueAccent : Colors.white54,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFbControls(SimulationProvider sim) {
    return SingleChildScrollView(
      child: switch (_selectedFb) {
        2 => _MoveAbsolutePanel(sim: sim, posCtrl: _posCtrl, velCtrl: _velCtrl,
              accelCtrl: _accelCtrl, decelCtrl: _decelCtrl),
        3 => _MoveRelativePanel(sim: sim, distCtrl: _distCtrl, velCtrl: _velCtrl,
              accelCtrl: _accelCtrl, decelCtrl: _decelCtrl),
        4 => _MoveVelocityPanel(sim: sim, velCtrl: _velCtrl, accelCtrl: _accelCtrl,
              positive: _velPositive,
              onDirectionChanged: (v) => setState(() => _velPositive = v)),
        5 => _StopPanel(sim: sim, decelCtrl: _decelCtrl),
        _ => const SizedBox.shrink(),
      },
    );
  }

  Widget _buildFbOutputs(SimulationProvider sim) {
    final fb = switch (_selectedFb) {
      1 => null,
      2 => sim.fbMoveAbs,
      3 => sim.fbMoveRel,
      4 => sim.fbMoveVel,
      5 => sim.fbStop,
      _ => null,
    };
    if (fb == null) return const SizedBox.shrink();
    return FbOutputPanel(
      fbName: _fbNames[_selectedFb],
      done: fb.done,
      busy: fb.busy,
      active: fb.active,
      commandAborted: fb.commandAborted,
      error: fb.error,
      errorId: fb.errorId,
      extras: _selectedFb == 4
          ? {'InVelocity': sim.fbMoveVel.inVelocity}
          : null,
    );
  }

  String _getStExample(SimulationProvider sim) {
    return switch (_selectedFb) {
      1 => sim.fbHome.stExample,
      2 => sim.fbMoveAbs.stExample,
      3 => sim.fbMoveRel.stExample,
      4 => sim.fbMoveVel.stExample,
      5 => sim.fbStop.stExample,
      _ => sim.fbPower.stExample,
    };
  }
}

// ── Per-FB parameter panels ──────────────────────────────────────────

class _MoveAbsolutePanel extends StatelessWidget {
  final SimulationProvider sim;
  final TextEditingController posCtrl, velCtrl, accelCtrl, decelCtrl;
  const _MoveAbsolutePanel(
      {required this.sim, required this.posCtrl, required this.velCtrl,
       required this.accelCtrl, required this.decelCtrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ParamField(label: 'Position [mm]', ctrl: posCtrl),
        _ParamField(label: 'Velocity [mm/s]', ctrl: velCtrl),
        _ParamField(label: 'Acceleration [mm/s²]', ctrl: accelCtrl),
        _ParamField(label: 'Deceleration [mm/s²]', ctrl: decelCtrl),
        const SizedBox(height: 12),
        _ExecButton(
          label: 'Execute MC_MoveAbsolute',
          color: Colors.cyanAccent,
          onExecute: () => sim.triggerMoveAbsolute(
            position: double.tryParse(posCtrl.text) ?? 100,
            velocity: double.tryParse(velCtrl.text) ?? 100,
            accel: double.tryParse(accelCtrl.text) ?? 500,
            decel: double.tryParse(decelCtrl.text) ?? 500,
          ),
          onClear: sim.clearMoveAbsolute,
          isActive: sim.fbMoveAbs.execute,
        ),
      ],
    );
  }
}

class _MoveRelativePanel extends StatelessWidget {
  final SimulationProvider sim;
  final TextEditingController distCtrl, velCtrl, accelCtrl, decelCtrl;
  const _MoveRelativePanel(
      {required this.sim, required this.distCtrl, required this.velCtrl,
       required this.accelCtrl, required this.decelCtrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ParamField(label: 'Distance [mm]', ctrl: distCtrl, hint: '負で逆方向'),
        _ParamField(label: 'Velocity [mm/s]', ctrl: velCtrl),
        _ParamField(label: 'Acceleration [mm/s²]', ctrl: accelCtrl),
        _ParamField(label: 'Deceleration [mm/s²]', ctrl: decelCtrl),
        const SizedBox(height: 12),
        _ExecButton(
          label: 'Execute MC_MoveRelative',
          color: Colors.purpleAccent,
          onExecute: () => sim.triggerMoveRelative(
            distance: double.tryParse(distCtrl.text) ?? 50,
            velocity: double.tryParse(velCtrl.text) ?? 100,
            accel: double.tryParse(accelCtrl.text) ?? 500,
            decel: double.tryParse(decelCtrl.text) ?? 500,
          ),
          onClear: sim.clearMoveRelative,
          isActive: sim.fbMoveRel.execute,
        ),
      ],
    );
  }
}

class _MoveVelocityPanel extends StatelessWidget {
  final SimulationProvider sim;
  final TextEditingController velCtrl, accelCtrl;
  final bool positive;
  final ValueChanged<bool> onDirectionChanged;
  const _MoveVelocityPanel(
      {required this.sim, required this.velCtrl, required this.accelCtrl,
       required this.positive, required this.onDirectionChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ParamField(label: 'Velocity [mm/s]', ctrl: velCtrl),
        _ParamField(label: 'Acceleration [mm/s²]', ctrl: accelCtrl),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Direction:', style: TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('+ Positive'),
              selected: positive,
              onSelected: (_) => onDirectionChanged(true),
              selectedColor: Colors.green.withOpacity(0.3),
            ),
            const SizedBox(width: 6),
            ChoiceChip(
              label: const Text('- Negative'),
              selected: !positive,
              onSelected: (_) => onDirectionChanged(false),
              selectedColor: Colors.orange.withOpacity(0.3),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _ExecButton(
          label: 'Execute MC_MoveVelocity',
          color: Colors.orangeAccent,
          onExecute: () => sim.triggerMoveVelocity(
            velocity: double.tryParse(velCtrl.text) ?? 100,
            acceleration: double.tryParse(accelCtrl.text) ?? 500,
            positive: positive,
          ),
          onClear: sim.clearMoveVelocity,
          isActive: sim.fbMoveVel.execute,
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => sim.triggerStop(decel: 500),
            icon: const Icon(Icons.stop, size: 16),
            label: const Text('MC_Stop'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.redAccent,
              side: const BorderSide(color: Colors.redAccent),
            ),
          ),
        ),
      ],
    );
  }
}

class _StopPanel extends StatelessWidget {
  final SimulationProvider sim;
  final TextEditingController decelCtrl;
  const _StopPanel({required this.sim, required this.decelCtrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ParamField(label: 'Deceleration [mm/s²]', ctrl: decelCtrl),
        const SizedBox(height: 12),
        _ExecButton(
          label: 'Execute MC_Stop',
          color: Colors.redAccent,
          onExecute: () => sim.triggerStop(
              decel: double.tryParse(decelCtrl.text) ?? 500),
          onClear: sim.clearStop,
          isActive: sim.fbStop.execute,
        ),
      ],
    );
  }
}

// ── Reusable widgets ──────────────────────────────────────────────────

class _ParamField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final String? hint;
  const _ParamField({required this.label, required this.ctrl, this.hint});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(
            signed: true, decimal: true),
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: const TextStyle(color: Colors.white54, fontSize: 11),
          hintStyle: const TextStyle(color: Colors.white24, fontSize: 11),
          filled: true,
          fillColor: const Color(0xFF2A2A3E),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          isDense: true,
        ),
      ),
    );
  }
}

class _ExecButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onExecute;
  final VoidCallback onClear;
  final bool isActive;
  const _ExecButton({
    required this.label, required this.color,
    required this.onExecute, required this.onClear, required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            onPressed: isActive ? null : onExecute,
            style: ElevatedButton.styleFrom(
              backgroundColor: color.withOpacity(0.2),
              foregroundColor: color,
              side: BorderSide(color: isActive ? color : color.withOpacity(0.4)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: Text(label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ),
        ),
        if (isActive) ...[
          const SizedBox(width: 6),
          IconButton(
            onPressed: onClear,
            icon: const Icon(Icons.close, size: 16),
            tooltip: 'Execute = FALSE',
            color: Colors.white54,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white10,
            ),
          ),
        ],
      ],
    );
  }
}
