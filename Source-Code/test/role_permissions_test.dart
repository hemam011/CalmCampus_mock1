import 'package:flutter_test/flutter_test.dart';

import 'package:calm_campus/core/role_permissions.dart';
import 'package:calm_campus/routes/app_routes.dart';

void main() {
  test('Each role has distinct permissions', () {
    expect(RolePolicy.hasPermission(AppRole.student, AppPermission.trackPersonalMood), isTrue);
    expect(RolePolicy.hasPermission(AppRole.student, AppPermission.approveCounsellors), isFalse);
    expect(RolePolicy.hasPermission(AppRole.student, AppPermission.reviewCounsellingRequests), isFalse);

    expect(RolePolicy.hasPermission(AppRole.anonymous, AppPermission.usePseudonymousIdentity), isTrue);
    expect(RolePolicy.hasPermission(AppRole.anonymous, AppPermission.submitCounsellingRequest), isTrue);
    expect(RolePolicy.hasPermission(AppRole.anonymous, AppPermission.viewAllCounsellingRequests), isFalse);

    expect(RolePolicy.hasPermission(AppRole.counsellor, AppPermission.viewAllCounsellingRequests), isTrue);
    expect(RolePolicy.hasPermission(AppRole.counsellor, AppPermission.reviewCounsellingRequests), isTrue);
    expect(RolePolicy.hasPermission(AppRole.counsellor, AppPermission.approveCounsellors), isFalse);

    expect(RolePolicy.hasPermission(AppRole.admin, AppPermission.approveCounsellors), isTrue);
    expect(RolePolicy.hasPermission(AppRole.admin, AppPermission.reviewCounsellingRequests), isTrue);
    expect(RolePolicy.hasPermission(AppRole.admin, AppPermission.trackPersonalMood), isFalse);
  });

  test('Each role has a separate dashboard and strict route access', () {
    expect(RolePolicy.dashboardRouteFor(AppRole.student), AppRoutes.studentHome);
    expect(RolePolicy.dashboardRouteFor(AppRole.anonymous), AppRoutes.anonymous);
    expect(RolePolicy.dashboardRouteFor(AppRole.counsellor), AppRoutes.counsellor);
    expect(RolePolicy.dashboardRouteFor(AppRole.admin), AppRoutes.admin);

    expect(RolePolicy.canAccessLocation(role: AppRole.student, location: AppRoutes.studentHome), isTrue);
    expect(RolePolicy.canAccessLocation(role: AppRole.student, location: AppRoutes.counsellor), isFalse);
    expect(RolePolicy.canAccessLocation(role: AppRole.student, location: AppRoutes.admin), isFalse);

    expect(RolePolicy.canAccessLocation(role: AppRole.anonymous, location: AppRoutes.anonymous), isTrue);
    expect(RolePolicy.canAccessLocation(role: AppRole.anonymous, location: AppRoutes.studentHome), isFalse);

    expect(RolePolicy.canAccessLocation(role: AppRole.counsellor, location: AppRoutes.counsellor, isActive: false), isFalse);
    expect(RolePolicy.canAccessLocation(role: AppRole.counsellor, location: AppRoutes.counsellor, isActive: true), isTrue);
    expect(RolePolicy.canAccessLocation(role: AppRole.counsellor, location: AppRoutes.admin), isFalse);

    expect(RolePolicy.canAccessLocation(role: AppRole.admin, location: AppRoutes.admin), isTrue);
    expect(RolePolicy.canAccessLocation(role: AppRole.admin, location: AppRoutes.counsellor), isFalse);
  });
}
