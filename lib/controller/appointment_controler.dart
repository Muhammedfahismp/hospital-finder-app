// ignore_for_file: depend_on_referenced_packages

import 'dart:async';

import 'package:hospital_finding/models/hospital_repositary.dart';
import 'package:hospital_finding/models/simplevalue_object.dart';
import 'package:riverpod/riverpod.dart';
import 'package:cloud_functions/cloud_functions.dart';

class AppointmentController extends StateNotifier<AsyncValue<void>> {
  final HospitalRepository repo;
  final Ref ref;
  AppointmentController(this.repo, this.ref) : super(const AsyncData(null));

  String _mapBookingError(Object e) {
    if (e is String) return e;
    if (e is FirebaseFunctionsException) {
      switch (e.code) {
        case 'already-exists':
          return 'This time slot is already booked';
        case 'permission-denied':
          return 'You don\'t have permission to book this appointment';
        case 'unavailable':
          return 'Booking service is temporarily unavailable. Please try again later.';
        case 'deadline-exceeded':
          return 'Booking took too long. Please try again.';
        default:
          return e.message ?? 'Booking failed. Please try again.';
      }
    }
    final msg = e.toString();
    if (msg.contains('Doctor not available')) {
      return 'Doctor is not available for the selected time';
    }
    if (msg.contains('Not authenticated')) {
      return 'Please sign in to book an appointment';
    }
    return 'Booking failed. Please try again.';
  }

  Future<void> book({
    required String hospitalId,
    required String doctorId,
    required DateTime slot,
  }) async {
    final userId = ref.read(authUserIdProvider);
    if (userId == null) {
      state = AsyncError('Not authenticated', StackTrace.current);
      return;
    }
    state = const AsyncLoading();
    try {
      await repo.bookAppointment(
        userId: userId,
        hospitalId: hospitalId,
        doctorId: doctorId,
        slot: slot,
      );
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError(_mapBookingError(e), st);
    }
  }
}

final appointmentControllerProvider =
    StateNotifierProvider<AppointmentController, AsyncValue<void>>((ref) {
      return AppointmentController(ref.read(repoProvider), ref);
    });
