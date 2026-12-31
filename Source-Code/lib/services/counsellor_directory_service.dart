import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/counsellor_profile.dart';
import 'firebase_bootstrap.dart';

/// Loads approved counsellor profiles, qualifications, expertise,
/// availability slots, and supported booking modes.
class CounsellorDirectoryService {
  CounsellorDirectoryService({FirebaseFirestore? firestore}) {
    _firestore = firestore;
  }

  FirebaseFirestore? _firestore;

  FirebaseFirestore? get _db {
    if (!FirebaseBootstrap.initialized) return null;
    return _firestore ??= FirebaseFirestore.instance;
  }

  static const List<CounsellorProfile> defaultCounsellors = [
    CounsellorProfile(
      uid: 'counsellor-maya',
      name: 'Dr. Maya Nair',
      qualifications: 'Ph.D. Counselling Psychology · Licensed Psychologist',
      expertise: ['Academic stress', 'Anxiety', 'Perfectionism'],
      availability: ['10:00 AM', '2:30 PM', '4:00 PM'],
      bookingModes: ['Online', 'Offline'],
      bio: 'Supports students navigating exam pressure, transitions, and worry.',
    ),
    CounsellorProfile(
      uid: 'counsellor-liam',
      name: 'Liam Carter, LMFT',
      qualifications: 'M.S. Marriage & Family Therapy · Campus Wellness Specialist',
      expertise: ['Relationships', 'Communication', 'Self-care'],
      availability: ['11:00 AM', '1:00 PM', '3:30 PM'],
      bookingModes: ['Online', 'Offline'],
      bio: 'Focuses on roommate boundaries, friendships, and healthy campus routines.',
    ),
    CounsellorProfile(
      uid: 'counsellor-priya',
      name: 'Priya Deshmukh, LCSW',
      qualifications: 'MSW · Certified Mindfulness & Sleep Coach',
      expertise: ['Sleep & routine', 'Stress', 'Burnout recovery'],
      availability: ['9:30 AM', '2:00 PM'],
      bookingModes: ['Online'],
      bio: 'Helps students rebuild sustainable sleep and study rhythms.',
    ),
  ];

  Future<List<CounsellorProfile>> loadApprovedCounsellors() async {
    final db = _db;
    if (db != null) {
      final snapshot = await db
          .collection('users')
          .where('role', isEqualTo: 'counsellor')
          .where('status', isEqualTo: 'active')
          .get();
      return snapshot.docs
          .map((d) => CounsellorProfile.fromJson({...d.data(), 'uid': d.id}))
          .where((c) => c.isApproved)
          .toList();
    }
    return defaultCounsellors.where((c) => c.isApproved).toList();
  }

  Stream<List<CounsellorProfile>> watchApprovedCounsellors() {
    final db = _db;
    if (db == null) return const Stream<List<CounsellorProfile>>.empty();
    return db
        .collection('users')
        .where('role', isEqualTo: 'counsellor')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((d) => CounsellorProfile.fromJson({...d.data(), 'uid': d.id}))
              .where((c) => c.isApproved)
              .toList(),
        );
  }
}
