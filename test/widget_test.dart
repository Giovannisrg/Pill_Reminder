import 'dart:async';
import 'dart:convert';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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
import 'package:pilula_roxa/ui/features/medications/views/full_calendar_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAlarmScheduler implements AlarmScheduler {
  final StreamController<AlarmNotificationEvent> _controller =
      StreamController<AlarmNotificationEvent>.broadcast();

  final List<String> scheduledIds = [];
  final List<String> restoredIds = [];
  final List<String> cancelledIds = [];
  final List<String> snoozedIds = [];
  bool permissionRequested = false;
  int cancelAllCount = 0;
  AlarmNotificationEvent? pendingLaunchEvent;
  AlarmNotificationEvent? activeRingingEvent;

  @override
  Stream<AlarmNotificationEvent> get events => _controller.stream;

  @override
  Future<void> initialize() async {}

  @override
  AlarmNotificationEvent? consumePendingLaunchEvent() {
    final pending = pendingLaunchEvent;
    pendingLaunchEvent = null;
    return pending;
  }

  @override
  Future<AlarmNotificationEvent?> findActiveRingingAlarm(
    List<Medication> medications,
  ) async {
    return activeRingingEvent;
  }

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
  Future<void> rescheduleRecurringOnly(Medication medication) async {
    if (medication.enabled) {
      restoredIds.add(medication.id);
    }
  }

  @override
  Future<void> cancelMedicationAlarms(Medication medication) async {
    cancelledIds.add(medication.id);
  }

  @override
  Future<void> cancelAllAlarms() async {
    cancelAllCount++;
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
  Future<void> silenceActiveNotification(int notificationId) async {
    if (activeRingingEvent?.notificationId == notificationId) {
      activeRingingEvent = null;
    }
  }

  @override
  Future<void> syncAll(List<Medication> medications) async {
    cancelAllCount++;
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

  test('Clears stale OS alarms on init and handles cold-start & full-screen alarms',
      () async {
    final storage = StorageService();
    const med = Medication(
      id: 'med_real_1',
      name: 'Remédio Real',
      dosage: '1 comprimido',
      hour: 21,
      minute: 0,
      weekdays: [1, 2, 3, 4, 5, 6, 7],
    );
    await storage.setOnboardingCompleted(true);
    await storage.saveUserName('Giovanni');
    await storage.saveMedications([med]);

    // Case 1: cold-start notification tap is preserved and opens ringing screen
    final scheduler1 = FakeAlarmScheduler()
      ..pendingLaunchEvent = const AlarmNotificationEvent(
        medicationId: 'med_real_1',
        notificationId: 42,
      );
    final vm1 = MedicationViewModel(
      repository: MedicationRepository(
        storageService: storage,
        alarmScheduler: scheduler1,
      ),
    );
    await vm1.initialize();

    expect(scheduler1.cancelAllCount, 1);
    expect(vm1.ringingMedication?.id, 'med_real_1');
    expect(scheduler1.permissionRequested, isFalse);

    // Case 2: full-screen intent wakes app while already open in background
    final scheduler2 = FakeAlarmScheduler();
    final vm2 = MedicationViewModel(
      repository: MedicationRepository(
        storageService: storage,
        alarmScheduler: scheduler2,
      ),
    );
    await vm2.initialize();
    expect(vm2.ringingMedication, isNull);

    scheduler2.activeRingingEvent = const AlarmNotificationEvent(
      medicationId: 'med_real_1',
      notificationId: 99,
    );
    await vm2.checkActiveRingingAlarm();
    expect(vm2.ringingMedication?.id, 'med_real_1');
    // Silencing the active notification MUST restore next week's recurring alarm!
    expect(scheduler2.restoredIds, contains('med_real_1'));
  });

  test('Background notification action persists dose and onAppResumed reloads it',
      () async {
    final storage = StorageService();
    const med = Medication(
      id: 'med_bg_1',
      name: 'Vitamina B12',
      dosage: '1 cápsula',
      hour: 8,
      minute: 0,
      weekdays: [1, 2, 3, 4, 5, 6, 7],
    );
    await storage.setOnboardingCompleted(true);
    await storage.saveMedications([med]);

    final scheduler = FakeAlarmScheduler();
    final vm = MedicationViewModel(
      repository: MedicationRepository(
        storageService: storage,
        alarmScheduler: scheduler,
      ),
    );
    await vm.initialize();

    final today = DateTime.now();
    expect(vm.statusFor('med_bg_1', today), DoseStatus.pending);

    // Simulate user tapping "Sim, já tomei!" directly on the notification in background isolate
    await handleBackgroundNotificationAction(
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: AlarmActionIds.markTaken,
        payload: jsonEncode({'medicationId': 'med_bg_1'}),
      ),
      storageService: storage,
      scheduler: scheduler,
    );

    // Resuming the app reloads SharedPreferences and sees the background mark immediately
    await vm.onAppResumed();
    expect(vm.statusFor('med_bg_1', today), DoseStatus.taken);

    // Also verify background snooze action schedules a 10m snooze
    await handleBackgroundNotificationAction(
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotificationAction,
        actionId: AlarmActionIds.snooze10,
        payload: jsonEncode({'medicationId': 'med_bg_1'}),
      ),
      storageService: storage,
      scheduler: scheduler,
    );
    expect(scheduler.snoozedIds, contains('med_bg_1'));
  });

  test('Medication color serialization and deterministic FNV-1a notification IDs',
      () {
    const medA = Medication(
      id: 'med_stable_id_123',
      name: 'Colágeno',
      dosage: '2 cápsulas',
      hour: 16,
      minute: 0,
      weekdays: [1, 3, 5],
      color: MedicationColorId.pink,
    );
    const medB = Medication(
      id: 'med_stable_id_123',
      name: 'Colágeno',
      dosage: '2 cápsulas',
      hour: 16,
      minute: 0,
      weekdays: [1, 3, 5],
    );

    expect(medA.notificationBaseId, medB.notificationBaseId);
    expect(medA.notificationBaseId, greaterThan(0));

    final roundTrip = Medication.fromJson(medA.toJson());
    expect(roundTrip.color, MedicationColorId.pink);

    // Missing color field falls back to themeDefault
    final legacyJson = medA.toJson()..remove('color');
    expect(
      Medication.fromJson(legacyJson).color,
      MedicationColorId.themeDefault,
    );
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

    // Step 1: Welcome screen with live theme selector & pill-icon hint
    expect(find.text('Bem-vindo ao Pill Reminder!'), findsOneWidget);
    expect(
      find.text(
        'Você pode alterar o tema depois tocando no ícone da pílula no topo da tela.',
      ),
      findsOneWidget,
    );

    // Select Palmeiras Green theme live right on the first screen
    await tester.ensureVisible(find.text('Verde e Branco'));
    await tester.tap(find.text('Verde e Branco'));
    await tester.pumpAndSettle();
    expect(vm.themeId, AppThemeId.palmeirasGreen);

    await tester.ensureVisible(find.text('Começar configuração'));
    await tester.tap(find.text('Começar configuração'));
    await tester.pumpAndSettle();

    // Step 2: Name & notification permissions
    expect(find.text('Vamos deixar com a sua cara'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Giovanni');

    await tester.ensureVisible(find.text('Permitir notificações e alarmes'));
    await tester.tap(find.text('Permitir notificações e alarmes'));
    await tester.pumpAndSettle();
    expect(scheduler.permissionRequested, isTrue);
    expect(find.text('Notificações ativadas!'), findsOneWidget);

    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Step 3: Register first medication (with custom per-medication color "Rosa")
    expect(find.text('Cadastre seu primeiro remédio'), findsOneWidget);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Dipirona');
    await tester.enterText(fields.at(1), '1 comprimido');

    await tester.ensureVisible(find.text('Rosa'));
    await tester.tap(find.text('Rosa'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Salvar e entrar no app'));
    await tester.tap(find.text('Salvar e entrar no app'));
    await tester.pumpAndSettle();

    // Entered Calendar screen personalized with user's name and first med
    expect(find.text('Olá, Giovanni!'), findsOneWidget);
    expect(find.text('Dipirona'), findsOneWidget);
    expect(vm.medications.length, 1);
    expect(vm.medications.first.color, MedicationColorId.pink);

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

  testWidgets(
      'Full monthly calendar navigates month by month, enforces ±3 years limit, and selects date',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = StorageService();
    const med = Medication(
      id: 'med_cal_1',
      name: 'Magnésio',
      dosage: '1 comprimido',
      hour: 21,
      minute: 0,
      weekdays: [1, 2, 3, 4, 5, 6, 7],
    );
    await storage.setOnboardingCompleted(true);
    await storage.saveUserName('Giovanni');
    await storage.saveMedications([med]);

    final fixedToday = DateTime(2026, 12, 22);
    final vm = MedicationViewModel(
      repository: MedicationRepository(
        storageService: storage,
        alarmScheduler: FakeAlarmScheduler(),
      ),
      initialDate: fixedToday,
    );
    await vm.initialize();

    // 1. Verify Home screen opens FullCalendarSheet when tapping the month pill button
    await tester.pumpWidget(PillReminderApp(viewModel: vm));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('open_full_calendar_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('open_full_calendar_button')));
    await tester.pumpAndSettle();
    expect(find.text('Calendário Completo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('full_calendar_close_button')));
    await tester.pumpAndSettle();

    // 2. Test FullCalendarSheet deterministically with fixed referenceToday (2026-12-22)
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildTheme(AppPalettes.purpleDark),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: FullCalendarSheet(
              viewModel: vm,
              referenceToday: fixedToday,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Dezembro 2026'), findsOneWidget);
    expect(find.text('Mês atual'), findsOneWidget);

    // Move +1 month -> Janeiro 2027, select day 15
    await tester.tap(find.byKey(const Key('full_calendar_next_month')));
    await tester.pumpAndSettle();
    expect(find.text('Janeiro 2027'), findsOneWidget);
    expect(find.byKey(const Key('full_calendar_today_button')), findsOneWidget);

    // Move +35 more months (+36 total = +3 years -> Dezembro 2029)
    for (int i = 0; i < 35; i++) {
      await tester.tap(find.byKey(const Key('full_calendar_next_month')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Dezembro 2029'), findsOneWidget);
    expect(find.text('Limite máximo (+3 anos)'), findsOneWidget);

    // Extra tap must NOT go past Dezembro 2029
    await tester.tap(find.byKey(const Key('full_calendar_next_month')));
    await tester.pumpAndSettle();
    expect(find.text('Dezembro 2029'), findsOneWidget);

    // Jump straight back to today via "Hoje" shortcut
    await tester.tap(find.byKey(const Key('full_calendar_today_button')));
    await tester.pumpAndSettle();
    expect(find.text('Dezembro 2026'), findsOneWidget);
    expect(find.text('Mês atual'), findsOneWidget);

    // Move -36 months (-3 years -> Dezembro 2023)
    for (int i = 0; i < 36; i++) {
      await tester.tap(find.byKey(const Key('full_calendar_prev_month')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Dezembro 2023'), findsOneWidget);
    expect(find.text('Limite mínimo (-3 anos)'), findsOneWidget);

    // Extra tap must NOT go before Dezembro 2023
    await tester.tap(find.byKey(const Key('full_calendar_prev_month')));
    await tester.pumpAndSettle();
    expect(find.text('Dezembro 2023'), findsOneWidget);

    // Tap day 15 of Dezembro 2023 and confirm
    await tester.tap(find.byKey(const Key('calendar_day_2023_12_15')));
    await tester.pumpAndSettle();
    expect(find.text('Ir para 15/12/2023'), findsOneWidget);

    await tester.tap(find.byKey(const Key('full_calendar_confirm_button')));
    await tester.pumpAndSettle();
    expect(vm.selectedDate, DateTime(2023, 12, 15));
  });
}
