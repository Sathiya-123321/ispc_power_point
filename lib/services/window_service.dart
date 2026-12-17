import 'dart:io';

/// Real Windows window operations used by View > Window.
///
/// The app does not link a native window-enumeration plugin, so spawned
/// windows are tracked by PID and arranged/activated through small PowerShell
/// Win32 calls. Every method returns a human-readable result for the ribbon.
class WindowService {
  WindowService._();

  static final List<int> _spawnedPids = [];

  static List<int> get spawnedPids => List.unmodifiable(_spawnedPids);

  /// Finds every currently open window belonging to this application.
  static Future<List<int>> getOpenWindowPids() async {
    final exe = _psLiteral(Platform.resolvedExecutable);
    final script =
        '''
\$exe = $exe
Get-Process | Where-Object {
  \$_.MainWindowHandle -ne 0 -and \$_.Path -eq \$exe
} | ForEach-Object {
  Write-Output \$_.Id
}
''';
    final result = await _runPowerShell(script);
    if (!result.ok) return <int>[];
    return RegExp(r'\d+')
        .allMatches(result.output)
        .map((match) => int.parse(match.group(0)!))
        .toSet()
        .toList();
  }

  static int get currentPid => pid;

  /// Launches a second copy of the application (PowerPoint's New Window).
  static Future<int?> openNewWindow() async {
    try {
      final process = await Process.start(
        Platform.resolvedExecutable,
        const [],
        mode: ProcessStartMode.detached,
      );
      _spawnedPids.add(process.pid);
      return process.pid;
    } catch (_) {
      return null;
    }
  }

  /// Tiles every open ISPC POWER POINT window across the primary display.
  static Future<String> arrangeAll() async {
    final exe = _psLiteral(Platform.resolvedExecutable);
    final script =
        '''
Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class IspcArrange {
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int X, int Y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
}
"@
\$exe = $exe
\$procs = @(Get-Process | Where-Object { \$_.MainWindowHandle -ne 0 -and \$_.Path -eq \$exe })
\$count = \$procs.Count
if (\$count -eq 0) { Write-Output 'OK:0'; exit }
\$area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
\$width = [int](\$area.Width / \$count)
\$index = 0
foreach (\$p in \$procs) {
  [void][IspcArrange]::ShowWindow(\$p.MainWindowHandle, 9)
  [void][IspcArrange]::SetWindowPos(\$p.MainWindowHandle, [IntPtr]::Zero, \$area.X + (\$index * \$width), \$area.Y, \$width, \$area.Height, 0x0040)
  \$index++
}
Write-Output ("OK:" + \$count)
''';
    final result = await _runPowerShell(script);
    if (result.output.contains('OK:0') || !result.output.contains('OK:')) {
      return 'No open presentation windows were found to arrange.';
    }
    final count = result.output
        .split(RegExp(r'OK:'))
        .last
        .trim()
        .split(RegExp(r'\s+'))
        .first;
    return 'Arranged $count presentation window${count == '1' ? '' : 's'}.';
  }

  /// Brings the window with [targetPid] to the foreground.
  static Future<bool> activateWindow(int targetPid) async {
    final script =
        '''
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class IspcActivate {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
}
"@
\$p = Get-Process -Id $targetPid -ErrorAction SilentlyContinue
if (\$null -eq \$p) { Write-Output 'MISSING'; exit }
[void][IspcActivate]::ShowWindow(\$p.MainWindowHandle, 9)
[void][IspcActivate]::SetForegroundWindow(\$p.MainWindowHandle)
try {
  \$shell = New-Object -ComObject WScript.Shell
  [void]\$shell.AppActivate(\$p.Id)
} catch { }
Write-Output 'OK'
''';
    final result = await _runPowerShell(script);
    return result.output.contains('OK');
  }

  static Future<({bool ok, String output})> _runPowerShell(
    String script,
  ) async {
    try {
      final result = await Process.run(
        'powershell.exe',
        [
          '-NoProfile',
          '-NonInteractive',
          '-ExecutionPolicy',
          'Bypass',
          '-Command',
          script,
        ],
        stdoutEncoding: const SystemEncoding(),
        stderrEncoding: const SystemEncoding(),
      ).timeout(const Duration(seconds: 12));
      final output = '${result.stdout}\n${result.stderr}';
      return (ok: result.exitCode == 0, output: output);
    } catch (error) {
      return (ok: false, output: '$error');
    }
  }

  static String _psLiteral(String value) {
    return "'${value.replaceAll("'", "''")}'";
  }
}
