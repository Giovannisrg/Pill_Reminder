import 'dart:async';

import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'data/repositories/medication_repository.dart';
import 'data/services/notification_service.dart';
import 'data/services/storage_service.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/medications/view_models/medication_view_model.dart';
import 'ui/features/medications/views/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');

  final repository = MedicationRepository(
    storageService: StorageService(),
    alarmScheduler: NotificationService(),
  );
  final viewModel = MedicationViewModel(repository: repository);

  // Render immediately so cold-waking from a full-screen alarm over the lockscreen
  // never hangs waiting for plugin channels or OS dialogs before the first frame.
  runApp(PillReminderApp(viewModel: viewModel));
  unawaited(viewModel.initialize());
}

class PillReminderApp extends StatelessWidget {
  const PillReminderApp({super.key, required this.viewModel});

  final MedicationViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final palette = viewModel.palette;
        final overlayStyle = palette.isDark
            ? const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
              )
            : const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
              );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: MaterialApp(
            title: 'Pill Reminder',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildTheme(palette),
            home: HomeShell(viewModel: viewModel),
          ),
        );
      },
    );
  }
}
