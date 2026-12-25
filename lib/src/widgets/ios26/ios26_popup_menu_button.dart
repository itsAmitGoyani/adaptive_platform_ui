import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show PlatformViewHitTestBehavior;
import 'package:flutter/services.dart';

import 'route_settled_offstage.dart';

/// Base type for entries in a popup menu
abstract class AdaptivePopupMenuEntry {
  /// Const constructor for subclasses
  const AdaptivePopupMenuEntry();
}

/// A selectable item in a popup menu
class AdaptivePopupMenuItem<T> extends AdaptivePopupMenuEntry {
  /// Creates a selectable popup menu item
  const AdaptivePopupMenuItem({
    required this.label,
    this.icon,
    this.enabled = true,
    this.value,
    this.checked = false,
    this.destructive = false,
  });

  /// Display label for the item
  final String label;

  /// Optional icon (SF Symbol String for iOS 26+, IconData for iOS <26 and Android)
  final dynamic icon;

  /// Whether the item can be selected
  final bool enabled;

  /// Optional value of type T associated with this item
  final T? value;

  /// Shows the system check mark on the iOS 26+ menu (`UIAction.state = .on`),
  /// the way a picker menu marks its current value.
  final bool checked;

  /// Draws the item in the system red on the iOS 26+ menu
  /// (`UIMenuElement.Attributes.destructive`).
  final bool destructive;
}

/// A visual divider between popup menu items
class AdaptivePopupMenuDivider extends AdaptivePopupMenuEntry {
  /// Creates a visual divider between items
  const AdaptivePopupMenuDivider();
}

/// Button style for popup menu button
enum PopupButtonStyle {
  plain,
  gray,
  tinted,
  bordered,
  borderedProminent,
  filled,
  glass,
  prominentGlass,
}

/// Where the native iOS 26+ menu attaches to the button.
///
/// UIKit centers a button menu on its anchor and clamps it to the screen
/// edges, so a wide button gets a centered menu. [leading] and [trailing]
/// attach the menu to one end of the button instead. Ignored on iOS < 26 and
/// on Android.
enum AdaptiveMenuAnchor {
  /// UIKit's own placement: centered on the button.
  automatic,

  /// The menu attaches to the leading end of the button.
  leading,

  /// The menu attaches to the trailing end of the button.
  trailing,
}

/// Opens the native menu of an [IOS26PopupMenuButton] in widget mode from
/// Dart, for a trigger the native button cannot own: a Flutter long press on
/// a row whose tap belongs to Flutter.
///
/// Give it to the `controller` of [IOS26PopupMenuButton.widget] together with
/// `passive`, so the native layer takes no touch of its own. One controller
/// serves one button at a time.
class AdaptivePopupMenuController {
  _IOS26PopupMenuButtonState<dynamic>? _state;

  /// Presents the menu as a tap on the button would. Returns false when no
  /// native view can show it yet: before the view exists, or on a platform
  /// without the native menu. The caller then shows its own menu.
  Future<bool> showMenu() => _state?._showMenu() ?? Future<bool>.value(false);
}

/// Native iOS 26 popup menu button implementation using platform views
class IOS26PopupMenuButton<T> extends StatefulWidget {
  /// Creates a text-labeled popup menu button
  const IOS26PopupMenuButton({
    super.key,
    required this.buttonLabel,
    required this.items,
    required this.onSelected,
    this.tint,
    this.height = 32.0,
    this.shrinkWrap = false,
    this.buttonStyle = PopupButtonStyle.plain,
  }) : buttonIcon = null,
       child = null,
       width = null,
       round = false,
       menuAnchor = AdaptiveMenuAnchor.automatic,
       controller = null,
       passive = false,
       onMenuOpened = null,
       onMenuClosed = null;

  /// Creates a round, icon-only popup menu button
  const IOS26PopupMenuButton.icon({
    super.key,
    required this.buttonIcon,
    required this.items,
    required this.onSelected,
    this.tint,
    double size = 44.0,
    this.buttonStyle = PopupButtonStyle.glass,
    this.onMenuOpened,
    this.onMenuClosed,
  }) : buttonLabel = null,
       child = null,
       round = true,
       width = size,
       height = size,
       shrinkWrap = false,
       menuAnchor = AdaptiveMenuAnchor.automatic,
       controller = null,
       passive = false;

  /// Creates a popup menu button with a custom child widget
  const IOS26PopupMenuButton.widget({
    super.key,
    required this.items,
    required this.onSelected,
    this.tint,
    this.buttonStyle = PopupButtonStyle.plain,
    this.menuAnchor = AdaptiveMenuAnchor.automatic,
    this.controller,
    this.passive = false,
    this.onMenuOpened,
    this.onMenuClosed,
    required this.child,
  }) : buttonLabel = null,
       buttonIcon = null,
       round = false,
       width = null,
       height = 32.0,
       shrinkWrap = true;

  /// Text for the button (null when using icon)
  final String? buttonLabel;

  /// Icon for the button (non-null in icon mode)
  final String? buttonIcon;

  /// Custom child widget (non-null in widget mode)
  final Widget? child;

  /// Fixed width in icon mode
  final double? width;

  /// Whether this is the round icon variant
  final bool round;

  /// Entries that populate the popup menu
  final List<AdaptivePopupMenuEntry> items;

  /// Called with the selected index when the user makes a selection
  final void Function(int index, AdaptivePopupMenuItem<T> entry) onSelected;

  /// Tint color for the control
  final Color? tint;

  /// Control height; icon mode uses diameter semantics
  final double height;

  /// If true, sizes the control to its intrinsic width
  final bool shrinkWrap;

  /// Visual style to apply to the button
  final PopupButtonStyle buttonStyle;

  /// Where the native menu attaches to the button (widget mode, iOS 26+)
  final AdaptiveMenuAnchor menuAnchor;

  /// Opens the native menu from Dart (widget mode, iOS 26+); see
  /// [AdaptivePopupMenuController].
  final AdaptivePopupMenuController? controller;

  /// Widget mode, iOS 26+: the native layer takes no touch. The child under
  /// it keeps every tap, long press and drag, and only [controller] opens
  /// the menu. The layer is hit-test transparent on the Flutter side and its
  /// native container returns nothing from `hitTest`.
  final bool passive;

  /// Called when the native menu comes up (iOS 26+). UIKit draws the menu
  /// above Flutter, with no route and no overlay entry, so nothing else in
  /// Dart knows that it is open.
  final VoidCallback? onMenuOpened;

  /// Called when the native menu goes: before [onSelected] for a pick, and
  /// after a touch outside the menu. Each [onMenuOpened] gets one call of
  /// this. The exception is a button that leaves the tree while its menu is
  /// up: it calls nothing, so clear your own state in your `dispose`.
  final VoidCallback? onMenuClosed;

  /// Whether this instance is configured as an icon button variant
  bool get isIconButton => buttonIcon != null;

  @override
  State<IOS26PopupMenuButton<T>> createState() =>
      _IOS26PopupMenuButtonState<T>();
}

class _IOS26PopupMenuButtonState<T> extends State<IOS26PopupMenuButton<T>> {
  MethodChannel? _channel;

  /// Up while the native menu is: see [_showBarrier].
  OverlayEntry? _barrier;

  /// True from the native `menuWillShow` to the end of that menu.
  bool _menuOpen = false;
  bool? _lastIsDark;
  int? _lastTint;
  double? _intrinsicWidth;

  bool get _isDark =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark;
  Color? get _effectiveTint =>
      widget.tint ?? CupertinoTheme.of(context).primaryColor;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBrightnessIfNeeded();
  }

  @override
  void didUpdateWidget(IOS26PopupMenuButton<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) {
        oldWidget.controller?._state = null;
      }
      widget.controller?._state = this;
    }
    // Sync any changes to brightness or tint
    _syncBrightnessIfNeeded();

    // Check if menu items have changed
    if (_hasMenuItemsChanged(oldWidget.items, widget.items)) {
      _updateMenuItems();
    }

    if (oldWidget.menuAnchor != widget.menuAnchor) {
      _updateMenuAnchor();
    }

    // Check if button label or icon has changed
    if (oldWidget.buttonLabel != widget.buttonLabel ||
        oldWidget.buttonIcon != widget.buttonIcon) {
      _updateButtonContent();
    }
  }

  Future<void> _updateMenuAnchor() async {
    final ch = _channel;
    if (ch == null) return;

    try {
      await ch.invokeMethod('setMenuAnchor', {
        'menuAnchor': widget.menuAnchor.name,
      });
    } catch (_) {}
  }

  Future<void> _updateButtonContent() async {
    final ch = _channel;
    if (ch == null) return;

    try {
      await ch.invokeMethod('updateButtonContent', {
        if (widget.buttonLabel != null) 'buttonTitle': widget.buttonLabel,
        if (widget.buttonIcon != null) 'buttonIconName': widget.buttonIcon,
      });
    } catch (_) {}
  }

  bool _hasMenuItemsChanged(
    List<AdaptivePopupMenuEntry> oldItems,
    List<AdaptivePopupMenuEntry> newItems,
  ) {
    if (oldItems.length != newItems.length) return true;

    for (int i = 0; i < oldItems.length; i++) {
      final oldItem = oldItems[i];
      final newItem = newItems[i];

      if (oldItem.runtimeType != newItem.runtimeType) return true;

      if (oldItem is AdaptivePopupMenuItem<T> &&
          newItem is AdaptivePopupMenuItem<T>) {
        if (oldItem.label != newItem.label ||
            oldItem.icon != newItem.icon ||
            oldItem.enabled != newItem.enabled ||
            oldItem.value != newItem.value ||
            oldItem.checked != newItem.checked ||
            oldItem.destructive != newItem.destructive) {
          return true;
        }
      }
    }
    return false;
  }

  /// Flattens the entries into the parallel arrays the platform view reads,
  /// one slot per entry; a divider fills its slot with blanks.
  Map<String, List<Object>> _menuArrays() {
    final labels = <String>[];
    final symbols = <String>[];
    final isDivider = <bool>[];
    final enabled = <bool>[];
    final checked = <bool>[];
    final destructive = <bool>[];

    for (final e in widget.items) {
      if (e is AdaptivePopupMenuDivider) {
        labels.add('');
        symbols.add('');
        isDivider.add(true);
        enabled.add(false);
        checked.add(false);
        destructive.add(false);
      } else if (e is AdaptivePopupMenuItem<T>) {
        labels.add(e.label);
        symbols.add(e.icon is String ? e.icon as String : '');
        isDivider.add(false);
        enabled.add(e.enabled);
        checked.add(e.checked);
        destructive.add(e.destructive);
      }
    }

    return {
      'labels': labels,
      'sfSymbols': symbols,
      'isDivider': isDivider,
      'enabled': enabled,
      'checked': checked,
      'destructive': destructive,
    };
  }

  Future<void> _updateMenuItems() async {
    final ch = _channel;
    if (ch == null) return;

    try {
      await ch.invokeMethod('updateMenuItems', _menuArrays());
    } catch (_) {}
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller?._state = null;
    _removeBarrier();
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  int _colorToARGB(Color color) {
    return ((color.a * 255.0).round() & 0xff) << 24 |
        ((color.r * 255.0).round() & 0xff) << 16 |
        ((color.g * 255.0).round() & 0xff) << 8 |
        ((color.b * 255.0).round() & 0xff);
  }

  /// Whether this instance uses a custom child widget
  bool get isCustomWidget => widget.child != null;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb && Platform.isIOS) {
      final creationParams = <String, dynamic>{
        if (widget.buttonLabel != null) 'buttonTitle': widget.buttonLabel,
        if (widget.buttonIcon != null) 'buttonIconName': widget.buttonIcon,
        if (widget.isIconButton) 'round': true,
        if (isCustomWidget) 'customWidget': true, // Hide native button content
        'buttonStyle': widget.buttonStyle.name,
        'menuAnchor': widget.menuAnchor.name,
        if (widget.passive) 'passive': true,
        ..._menuArrays(),
        'isDark': _isDark,
        if (_effectiveTint != null) 'tint': _colorToARGB(_effectiveTint!),
      };

      // Create a unique key based on button label/icon and items to force recreation on change
      final itemsKey = widget.items
          .map((item) {
            if (item is AdaptivePopupMenuItem<T>) {
              return '${item.label}_${item.icon}_${item.enabled}_${item.value}_${item.checked}_${item.destructive}';
            }
            return 'divider';
          })
          .join('_');

      final viewKey = ValueKey(
        '${widget.buttonLabel}_${widget.buttonIcon}_${widget.child?.runtimeType}_$itemsKey',
      );

      final platformView = UiKitView(
        key: viewKey,
        viewType: 'adaptive_platform_ui/ios26_popup_menu_button',
        creationParams: creationParams,
        creationParamsCodec: const StandardMessageCodec(),
        onPlatformViewCreated: _onCreated,
        // A passive layer is hit-test transparent and claims no gesture, so
        // the Flutter child under it takes every touch. The native container
        // returns nothing from hitTest, so the button never gets one either.
        hitTestBehavior: widget.passive
            ? PlatformViewHitTestBehavior.transparent
            : PlatformViewHitTestBehavior.opaque,
        gestureRecognizers: widget.passive
            ? const <Factory<OneSequenceGestureRecognizer>>{}
            : <Factory<OneSequenceGestureRecognizer>>{
                Factory<TapGestureRecognizer>(() => TapGestureRecognizer()),
              },
      );

      // Custom widget mode: Stack with custom widget determining size
      if (isCustomWidget) {
        return Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child!, // Determines size and is visible
            Positioned.fill(
              // Native button overlay (transparent but catches touches). It
              // leaves the frames of a route transition: see
              // RouteSettledOffstage.
              child: RouteSettledOffstage(child: platformView),
            ),
          ],
        );
      }

      // Standard mode: Use LayoutBuilder for sizing
      return LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedWidth = constraints.hasBoundedWidth;
          final preferIntrinsic = widget.shrinkWrap || !hasBoundedWidth;

          double? width;
          if (widget.isIconButton) {
            width = widget.width ?? widget.height;
          } else if (preferIntrinsic) {
            width = _intrinsicWidth;
          }

          return SizedBox(
            height: widget.height,
            width:
                widget.width ??
                (preferIntrinsic
                    ? width
                    : (hasBoundedWidth ? constraints.maxWidth : null)),
            child: platformView,
          );
        },
      );
    }

    // Fallback to CupertinoButton with action sheet
    if (isCustomWidget) {
      return GestureDetector(
        onTap: () => _showContextMenu(context, Offset.zero),
        child: widget.child!,
      );
    }

    return SizedBox(
      height: widget.height,
      width: widget.isIconButton && widget.round
          ? (widget.width ?? widget.height)
          : null,
      child: CupertinoButton(
        padding: widget.isIconButton
            ? const EdgeInsets.all(4)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        onPressed: () => _showContextMenu(context, Offset.zero),
        child: widget.isIconButton
            ? const Icon(CupertinoIcons.ellipsis)
            : Text(widget.buttonLabel ?? ''),
      ),
    );
  }

  void _onCreated(int id) {
    final ch = MethodChannel(
      'adaptive_platform_ui/ios26_popup_menu_button_$id',
    );
    _channel = ch;
    ch.setMethodCallHandler(_onMethodCall);
    _lastTint = _effectiveTint != null ? _colorToARGB(_effectiveTint!) : null;
    _lastIsDark = _isDark;
    if (!widget.isIconButton) {
      _requestIntrinsicSize();
    }
  }

  Future<dynamic> _onMethodCall(MethodCall call) async {
    if (call.method == 'menuWillShow') {
      _showBarrier();
      _setMenuOpen(true);
      return null;
    }
    if (call.method == 'menuDidHide') {
      _removeBarrier();
      _setMenuOpen(false);
      return null;
    }
    if (call.method == 'itemSelected') {
      _removeBarrier();
      _setMenuOpen(false);
      final args = call.arguments as Map?;
      final idx = (args?['index'] as num?)?.toInt();

      if (idx != null) {
        // Native side skips dividers and only indexes selectable items
        final selectableItems = <AdaptivePopupMenuEntry>[];
        final originalIndices = <int>[];

        for (int i = 0; i < widget.items.length; i++) {
          if (widget.items[i] is AdaptivePopupMenuItem<T>) {
            selectableItems.add(widget.items[i]);
            originalIndices.add(i);
          }
        }

        if (idx >= 0 && idx < selectableItems.length) {
          final originalIndex = originalIndices[idx];
          final selectedEntry = widget.items[originalIndex];
          if (selectedEntry is AdaptivePopupMenuItem<T>) {
            widget.onSelected(originalIndex, selectedEntry);
          }
        }
      }
    }
    return null;
  }

  /// One [IOS26PopupMenuButton.onMenuOpened] and one
  /// [IOS26PopupMenuButton.onMenuClosed] for each menu: a pick sends both
  /// `itemSelected` and `menuDidHide`.
  void _setMenuOpen(bool open) {
    if (_menuOpen == open || !mounted) return;
    _menuOpen = open;
    (open ? widget.onMenuOpened : widget.onMenuClosed)?.call();
  }

  /// Inside a Flutter platform view, UIKit's own outside-touch dismissal does
  /// not reach the menu: the touches land on the Flutter view and on whatever
  /// lies under it. So while the native menu is up, a transparent barrier
  /// covers the root overlay and its first touch asks the native side to
  /// dismiss the menu. The UIKit menu sits above the Flutter view, so the
  /// barrier never covers the menu itself.
  void _showBarrier() {
    if (_barrier != null || !mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final entry = OverlayEntry(
      builder: (_) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _dismissMenu(),
        child: const SizedBox.expand(),
      ),
    );
    _barrier = entry;
    overlay.insert(entry);
  }

  void _removeBarrier() {
    _barrier?.remove();
    _barrier = null;
  }

  Future<void> _dismissMenu() async {
    try {
      await _channel?.invokeMethod('dismissMenu');
    } catch (_) {
      // An older native side has no handler; the barrier goes either way.
    } finally {
      _removeBarrier();
    }
  }

  /// See [AdaptivePopupMenuController.showMenu]. The native side presents
  /// the button's menu through `performPrimaryAction` (iOS 17.4 and later);
  /// the barrier then comes up through `menuWillShow`, as for a tap.
  Future<bool> _showMenu() async {
    final ch = _channel;
    if (ch == null || !mounted) return false;
    try {
      await ch.invokeMethod('showMenu');
      return true;
    } catch (_) {
      // An older native side has no handler, or the iOS version is too old.
      return false;
    }
  }

  Future<void> _requestIntrinsicSize() async {
    final ch = _channel;
    if (ch == null) return;
    try {
      final size = await ch.invokeMethod<Map>('getIntrinsicSize');
      final w = (size?['width'] as num?)?.toDouble();
      if (w != null && mounted) {
        setState(() => _intrinsicWidth = w);
      }
    } catch (_) {}
  }

  Future<void> _syncBrightnessIfNeeded() async {
    final ch = _channel;
    if (ch == null) return;

    final isDark = _isDark;
    final tint = _effectiveTint != null ? _colorToARGB(_effectiveTint!) : null;

    if (_lastIsDark != isDark) {
      try {
        await ch.invokeMethod('setBrightness', {'isDark': isDark});
        _lastIsDark = isDark;
      } catch (_) {}
    }

    if (_lastTint != tint && tint != null) {
      try {
        await ch.invokeMethod('setStyle', {'tint': tint});
        _lastTint = tint;
      } catch (_) {}
    }
  }

  Future<void> _showContextMenu(
    BuildContext context,
    Offset globalPosition,
  ) async {
    final selected = await showCupertinoModalPopup<int>(
      context: context,
      builder: (ctx) {
        return CupertinoActionSheet(
          actions: [
            for (var i = 0; i < widget.items.length; i++)
              if (widget.items[i] is AdaptivePopupMenuItem<T>)
                CupertinoActionSheetAction(
                  onPressed: () => Navigator.of(ctx).pop(i),
                  child: Text(
                    (widget.items[i] as AdaptivePopupMenuItem<T>).label,
                  ),
                )
              else
                const SizedBox(height: 8),
          ],
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(),
            isDefaultAction: true,
            child: Text(CupertinoLocalizations.of(ctx).cancelButtonLabel),
          ),
        );
      },
    );

    if (selected != null) {
      final selectedEntry = widget.items[selected];
      if (selectedEntry is AdaptivePopupMenuItem<T>) {
        widget.onSelected(selected, selectedEntry);
      }
    }
  }
}
