import 'package:material_ui/material_ui.dart';

import '../utils/host_app.dart';

/// The route of Dio Lens bottom sheets (settings, the simulation editor). Its
/// whole page gets Material localizations, so sheets also work in apps that
/// are not a `MaterialApp`.
class DioLensSheetRoute<T> extends ModalBottomSheetRoute<T> {
  /// Creates the route.
  DioLensSheetRoute({required super.builder, required super.barrierLabel})
    : super(
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: false,
        backgroundColor: Colors.transparent,
        modalBarrierColor: const Color(0x8C05060A),
      );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => withMaterialLocalizations(
    context,
    super.buildPage(context, animation, secondaryAnimation),
  );
}
