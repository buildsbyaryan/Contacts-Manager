import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import '../database/app_database.dart';

import '../../features/contacts/data/datasources/contact_local_data_source.dart';
import '../../features/contacts/data/datasources/contact_remote_data_source.dart';
import '../../features/contacts/data/repositories/contact_repository_impl.dart';
import '../../features/contacts/data/services/sync_service.dart';
import '../../features/contacts/domain/repositories/contact_repository.dart';

final getIt = GetIt.instance;

Future<void> setupDependencies() async {
  // 1. Database
  final database = await AppDatabase.instance.database;

  if (!getIt.isRegistered<http.Client>()) {
    getIt.registerLazySingleton<http.Client>(() => http.Client());
  }

  if (!getIt.isRegistered<ContactLocalDataSource>()) {
    getIt.registerLazySingleton<ContactLocalDataSource>(
      () => ContactLocalDataSource(database: database),
    );
  }

  if (!getIt.isRegistered<ContactRemoteDataSource>()) {
    getIt.registerLazySingleton<ContactRemoteDataSource>(
      () => ContactRemoteDataSource(client: getIt<http.Client>()),
    );
  }

  if (!getIt.isRegistered<ContactRepository>()) {
    getIt.registerLazySingleton<ContactRepository>(
      () => ContactRepositoryImpl(
        localDataSource: getIt<ContactLocalDataSource>(),
        remoteDataSource: getIt<ContactRemoteDataSource>(),
      ),
    );
  }

  if (!getIt.isRegistered<SyncService>()) {
    getIt.registerLazySingleton<SyncService>(
      () => SyncService(
        local: getIt<ContactLocalDataSource>(),
        remote: getIt<ContactRemoteDataSource>(),
      ),
    );
  }

  // 2. Start automatic synchronization
  getIt<SyncService>().startAutoSync();
}
