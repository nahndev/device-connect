import 'dart:async';

import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../../connection/domain/connection_status.dart';
import '../domain/tray_action.dart';
import '../domain/tray_repository.dart';

class TrayRepositoryImpl with TrayListener, WindowListener implements TrayRepository {
  final _actions = StreamController<TrayAction>.broadcast();

  @override
  Stream<TrayAction> get actions => _actions.stream;

  @override
  Future<void> init() async {
    trayManager.addListener(this);
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    await trayManager.setContextMenu(
      Menu(
        items: [
          MenuItem(key: TrayAction.open.name, label: 'Mở Leaneo Connect'),
          MenuItem(key: TrayAction.reconnect.name, label: 'Kết nối lại'),
          MenuItem.separator(),
          MenuItem(key: TrayAction.quit.name, label: 'Thoát'),
        ],
      ),
    );
  }

  @override
  Future<void> showStatus(ConnectionStatus status) async {
    final (icon, toolTip) = switch (status) {
      ConnectionStatus.connected => ('connected', 'Leaneo Connect - Đã kết nối'),
      ConnectionStatus.reconnecting => ('reconnecting', 'Leaneo Connect - Đang kết nối lại'),
      ConnectionStatus.failed => ('failed', 'Leaneo Connect - Không kết nối được'),
      ConnectionStatus.unpaired => ('failed', 'Leaneo Connect - Chưa ghép nối'),
    };
    await trayManager.setIcon('assets/tray/$icon.ico');
    await trayManager.setToolTip(toolTip);
  }

  @override
  Future<void> showWindow() async {
    await windowManager.show();
    await windowManager.focus();
  }

  @override
  Future<void> quit() async {
    await trayManager.destroy();
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  }

  @override
  Future<void> dispose() async {
    trayManager.removeListener(this);
    windowManager.removeListener(this);
    await _actions.close();
  }

  @override
  void onTrayIconMouseDown() => _actions.add(TrayAction.open);

  @override
  void onTrayIconRightMouseDown() => trayManager.popUpContextMenu();

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    final action = TrayAction.values.asNameMap()[menuItem.key];
    if (action != null) _actions.add(action);
  }

  @override
  void onWindowClose() => windowManager.hide();
}
