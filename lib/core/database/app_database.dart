import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Local profile & clinical settings (sensitive flags stay local + RLS backend,
/// never stored in Clerk metadata).
class LocalProfiles extends Table {
  TextColumn get clerkUserId => text()();
  TextColumn get displayName => text()();
  IntColumn get age => integer().withDefault(const Constant(28))();
  TextColumn get language => text().withDefault(const Constant('en'))();
  TextColumn get conditionCode =>
      text().withDefault(const Constant('general'))();
  TextColumn get helperName => text().withDefault(const Constant('Nuru'))();
  BoolColumn get discreetMode =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get caregiverConsented =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get clinicianReportConsented =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get reduceMotion =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get highContrast =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get soundMuted => boolean().withDefault(const Constant(false))();
  TextColumn get sugarUnit => text().withDefault(const Constant('mmol/L'))();
  RealColumn get sugarLowThreshold =>
      real().withDefault(const Constant(3.9))();
  RealColumn get sugarHighThreshold =>
      real().withDefault(const Constant(10.0))();
  TextColumn get affirmationTimeHhMm =>
      text().withDefault(const Constant('08:00'))();
  TextColumn get quietHoursStart =>
      text().withDefault(const Constant('22:00'))();
  TextColumn get quietHoursEnd =>
      text().withDefault(const Constant('06:30'))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {clerkUserId};
}

class LocalMedications extends Table {
  TextColumn get id => text()();
  TextColumn get clerkUserId => text()();
  TextColumn get name => text()();
  TextColumn get dosage => text()();
  TextColumn get form => text().withDefault(const Constant('pill'))();
  TextColumn get scheduleTimesJson =>
      text().withDefault(const Constant('["08:00"]'))();
  TextColumn get daysOfWeekJson =>
      text().withDefault(const Constant('[1,2,3,4,5,6,7]'))();
  BoolColumn get withFood => boolean().withDefault(const Constant(false))();
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime().nullable()();
  TextColumn get photoPath => text().nullable()();
  BoolColumn get trackRefill =>
      boolean().withDefault(const Constant(false))();
  IntColumn get pillsRemaining => integer().nullable()();
  IntColumn get pillsPerDose => integer().withDefault(const Constant(1))();
  IntColumn get supplyTotalPills => integer().nullable()();
  TextColumn get clinicOrPharmacy => text().nullable()();
  DateTimeColumn get nextPickupDate => dateTime().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalDoseLogs extends Table {
  TextColumn get id => text()();
  TextColumn get clerkUserId => text()();
  TextColumn get medicationId => text()();
  DateTimeColumn get scheduledAt => dateTime()();
  DateTimeColumn get actedAt => dateTime()();
  TextColumn get status => text()(); // taken | snoozed | skipped | missed
  TextColumn get skipReason => text().nullable()();
  DateTimeColumn get snoozeUntil => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalBloodSugarReadings extends Table {
  TextColumn get id => text()();
  TextColumn get clerkUserId => text()();
  RealColumn get valueMmol => real()();
  TextColumn get context => text()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get recordedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalAppointments extends Table {
  TextColumn get id => text()();
  TextColumn get clerkUserId => text()();
  TextColumn get title => text()();
  TextColumn get category => text()();
  TextColumn get facilityName => text().nullable()();
  DateTimeColumn get scheduledAt => dateTime()();
  TextColumn get notes => text().nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  DateTimeColumn get completedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class LocalCaregivers extends Table {
  TextColumn get id => text()();
  TextColumn get clerkUserId => text()();
  TextColumn get name => text()();
  TextColumn get relationship => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  BoolColumn get consented => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Offline-first mutation outbox flushed to Supabase / n8n when online.
class SyncOutbox extends Table {
  TextColumn get id => text()();
  TextColumn get clerkUserId => text()();
  TextColumn get entityTable => text()();
  TextColumn get entityId => text()();
  TextColumn get operation => text()(); // upsert | delete | webhook
  TextColumn get payloadJson => text()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    LocalProfiles,
    LocalMedications,
    LocalDoseLogs,
    LocalBloodSugarReadings,
    LocalAppointments,
    LocalCaregivers,
    SyncOutbox,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'timely_meditimely_db');
  }

  /// Completely wipes all local user data on sign-out or "Delete my data".
  Future<void> wipeUserData(String userId) async {
    await transaction(() async {
      await (delete(localDoseLogs)
            ..where((t) => t.clerkUserId.equals(userId)))
          .go();
      await (delete(localMedications)
            ..where((t) => t.clerkUserId.equals(userId)))
          .go();
      await (delete(localBloodSugarReadings)
            ..where((t) => t.clerkUserId.equals(userId)))
          .go();
      await (delete(localAppointments)
            ..where((t) => t.clerkUserId.equals(userId)))
          .go();
      await (delete(localCaregivers)
            ..where((t) => t.clerkUserId.equals(userId)))
          .go();
      await (delete(syncOutbox)..where((t) => t.clerkUserId.equals(userId)))
          .go();
      await (delete(localProfiles)
            ..where((t) => t.clerkUserId.equals(userId)))
          .go();
    });
  }
}
