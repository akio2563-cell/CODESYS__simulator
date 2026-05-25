import 'package:flutter/material.dart';
import '../models/axis_model.dart';

class AxisStatusPanel extends StatelessWidget {
  final AxisModel axis;
  final String? title;

  const AxisStatusPanel({super.key, required this.axis, this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.precision_manufacturing,
                  color: Colors.blueAccent, size: 16),
              const SizedBox(width: 6),
              Text(title ?? axis.name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13)),
            ],
          ),
          const SizedBox(height: 10),
          _stateChip(axis),
          const SizedBox(height: 8),
          _row('Position', '${axis.actualPosition.toStringAsFixed(3)} mm'),
          _row('Velocity', '${axis.actualVelocity.toStringAsFixed(2)} mm/s'),
          if (axis.hasError) ...[
            const Divider(color: Colors.red, height: 16),
            _row('Error ID', '0x${axis.errorId.toRadixString(16).toUpperCase()}',
                color: Colors.redAccent),
            _row('Description', axis.errorDescription,
                color: Colors.redAccent),
          ],
        ],
      ),
    );
  }

  Widget _stateChip(AxisModel axis) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Color(axis.stateColor).withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(axis.stateColor)),
      ),
      child: Text(
        axis.stateLabel,
        style: TextStyle(
            color: Color(axis.stateColor),
            fontWeight: FontWeight.bold,
            fontSize: 12),
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
          Text(value,
              style: TextStyle(
                  color: color ?? Colors.white,
                  fontSize: 11,
                  fontFamily: 'monospace')),
        ],
      ),
    );
  }
}

// Compact FB output status display
class FbOutputPanel extends StatelessWidget {
  final String fbName;
  final bool? done;
  final bool? busy;
  final bool? active;
  final bool? commandAborted;
  final bool? error;
  final int? errorId;
  final Map<String, bool>? extras; // Additional bool outputs like InVelocity, InGear

  const FbOutputPanel({
    super.key,
    required this.fbName,
    this.done,
    this.busy,
    this.active,
    this.commandAborted,
    this.error,
    this.errorId,
    this.extras,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E2E),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$fbName Outputs',
              style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.bold,
                  fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (done != null) _boolChip('Done', done!),
              if (busy != null) _boolChip('Busy', busy!),
              if (active != null) _boolChip('Active', active!),
              if (commandAborted != null)
                _boolChip('CmdAborted', commandAborted!, warningOn: true),
              if (error != null) _boolChip('Error', error!, errorOn: true),
              if (extras != null)
                for (final e in extras!.entries)
                  _boolChip(e.key, e.value, accentOn: true),
            ],
          ),
          if (error == true && errorId != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'ErrorID: 0x${errorId!.toRadixString(16).toUpperCase()}',
                style: const TextStyle(color: Colors.red, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  Widget _boolChip(String label, bool value,
      {bool warningOn = false, bool errorOn = false, bool accentOn = false}) {
    Color onColor = accentOn
        ? Colors.orangeAccent
        : warningOn
            ? Colors.amber
            : errorOn
                ? Colors.red
                : Colors.greenAccent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: value ? onColor.withOpacity(0.15) : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: value ? onColor : Colors.white24,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? onColor : Colors.white24,
            ),
          ),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: value ? onColor : Colors.white38,
                  fontSize: 11,
                  fontWeight:
                      value ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}
