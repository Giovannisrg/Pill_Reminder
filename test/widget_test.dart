import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilula_roxa/data/repositories/medication_repository.dart';
import 'package:pilula_roxa/data/services/notification_service.dart';
import 'package:pilula_roxa/data/services/storage_service.dart';
import 'package:pilula_roxa/domain/models/medication.dart';
import 'package:pilula_roxa/main.dart';
import 'package:pilula_roxa/ui/core/theme/app_theme.dart';
import 'package:pilula_roxa/ui/features/medications/view_models/medication_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAlarmScheduler implements AlarmScheduler {
  final StreamController<AlarmNotificationEvent> _controller =
      StreamController<AlarmNotificationEvent>.broadcast();

  final List<String> scheduledIds = [];
  final List<String> cancelledIds = [];
  final List<String> snoozedIds = [];
  bool permissionRequested = false;

  @override
  Stream<AlarmNotificationEvent> get events => _controller.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async {
    permissionRequested = true;
    return true;
  }

  @override
  Future<void> scheduleMedicationAlarms(Medication medication) async {
    if (medication.enabled) {
      scheduledIds.add(medication.id);
    } else {
      cancelledIds.add(medication.id);
    }
  }

  @override
  Future<void> cancelMedicationAlarms(Medication medication) async {
    cancelledIds.add(medication.id);
  }

  @override
  Future<void> scheduleSnooze(
    Medication medication, {
    Duration delay = const Duration(minutes: 10),
  }) async {
    snoozedIds.add(medication.id);
  }

  @override
  Future<void> showInstantTestAlarm(Medication medication) async {}

  @override
  Future<void> silenceActiveNotification(int notificationId) async {}

  @override
  Future<void> syncAll(List<Medication> medications) async {
    for (final med in medications) {
      await scheduleMedicationAlarms(med);
    }
  }

  void emitEvent(AlarmNotificationEvent event) => _controller.add(event);
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('pt_BR');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Starts completely empty before onboarding and schedules user alarms',
      () async {
    final scheduler = FakeAlarmScheduler();
    final repo = MedicationRepository(
      storageService: StorageService(),
      alarmScheduler: scheduler,
    );
    final vm = MedicationViewModel(repository: repo);
    await vm.initialize();

    expect(vm.onboardingCompleted, isFalse);
    expect(vm.medications, isEmpty);

    const med = Medication(
      id: 'med_custom_1',
      name: 'Vitamina C',
      dosage: '500 mg',
      hour: 9,
      minute: 0,
      weekdays: [1, 2, 3, 4, 5, 6, 7],
    );
    await vm.completeOnboarding(userName: 'Giovanni', firstMedication: med);

    expect(vm.onboardingCompleted, isTrue);
    expect(vm.userName, 'Giovanni');
    expect(vm.medications.length, 1);
    expect(scheduler.scheduledIds, contains('med_custom_1'));

    final today = DateTime.now();
    await vm.markDose('med_custom_1', today, DoseStatus.taken);
    expect(vm.statusFor('med_custom_1', today), DoseStatus.taken);
  });

  testWidgets(
      'Full first-run onboarding flow -> Calendar -> Alarms -> Ringing confirmation',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final scheduler = FakeAlarmScheduler();
    final repo = MedicationRepository(
      storageService: StorageService(),
      alarmScheduler: scheduler,
    );
    final vm = MedicationViewModel(repository: repo);
    await vm.initialize();

    await tester.pumpWidget(PillReminderApp(viewModel: vm));
    await tester.pumpAndSettle();

    // Step 1: Welcome screen
    expect(find.text('Bem-vindo ao Pill Reminder!'), findsOneWidget);
    await tester.tap(find.text('Começar configuração'));
    await tester.pumpAndSettle();

    // Step 2: Name, theme selection & notification permissions
    expect(find.text('Vamos deixar com a sua cara'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Giovanni');

    // Select Palmeiras Green theme live during onboarding
    await tester.ensureVisible(find.text('Verde e Branco'));
    await tester.tap(find.text('Verde e Branco'));
    await tester.pumpAndSettle();
    expect(vm.themeId, AppThemeId.palmeirasGreen);

    await tester.ensureVisible(find.text('Permitir notificações e alarmes'));
    await tester.tap(find.text('Permitir notificações e alarmes'));
    await tester.pumpAndSettle();
    expect(scheduler.permissionRequested, isTrue);
    expect(find.text('Notificações ativadas!'), findsOneWidget);

    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 3: Register first medication
    expect(find.text('Cadastre seu primeiro remédio'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Dipirona');
    await tester.enterText(fields.at(1), '1 comprimido');

    await tester.ensureVisible(find.text('Salvar e entrar no app'));
    await tester.tap(find.text('Salvar e entrar no app'));
    await tester.pumpAndSettle();

    // Entered Calendar screen personalized with user's name and first med
    expect(find.text('Olá, Giovanni!'), findsOneWidget);
    expect(find.text('Dipirona'), findsOneWidget);
    expect(vm.medications.length, 1);

    // Switch to Alarms tab
    await tester.tap(find.text('Alarmes'));
    await tester.pumpAndSettle();
    expect(find.text('Meus Alarmes'), findsOneWidget);
    expect(find.text('08:00'), findsOneWidget);

    // Toggle alarm mode pill between "Alarme" and "Notificação"
    expect(find.text('Alarme'), findsOneWidget);
    await tester.tap(find.text('Alarme'));
    await tester.pumpAndSettle();
    expect(find.text('Notificação'), findsOneWidget);
    expect(vm.medications.first.ringLikeAlarm, isFalse);

    // Toggle back to "Alarme"
    await tester.tap(find.text('Notificação'));
    await tester.pumpAndSettle();
    expect(vm.medications.first.ringLikeAlarm, isTrue);

    // Trigger alarm ringing screen via notification event
    final medId = vm.medications.first.id;
    scheduler.emitEvent(AlarmNotificationEvent(medicationId: medId));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('HORA DO REMÉDIO'), findsOneWidget);
    expect(find.text('Sim, já tomei!'), findsOneWidget);

    await tester.tap(find.text('Sim, já tomei!'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(vm.ringingMedication, isNull);
    expect(vm.statusFor(medId, DateTime.now()), DoseStatus.taken);
  });
}
