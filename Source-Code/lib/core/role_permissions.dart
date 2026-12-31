import '../routes/app_routes.dart';

enum AppRole {
  student('student', 'Student'),
  anonymous('anonymous', 'Anonymous'),
  counsellor('counsellor', 'Counsellor'),
  admin('admin', 'Admin');

  const AppRole(this.id, this.label);

  final String id;
  final String label;

  static AppRole? fromId(String? id) {
    for (final role in AppRole.values) {
      if (role.id == id) return role;
    }
    return null;
  }
}

enum AppPermission {
  trackPersonalMood,
  viewPersonalHistory,
  viewWellnessResources,
  usePseudonymousIdentity,
  submitCounsellingRequest,
  viewOwnCounsellingRequests,
  viewAllCounsellingRequests,
  reviewCounsellingRequests,
  approveCounsellors,
}

/// Centralizes role-based permissions and route access rules for
/// student, anonymous, counsellor, and admin workspaces.
class RolePolicy {
  const RolePolicy._();

  static const Map<AppRole, Set<AppPermission>> permissionsByRole = {
    AppRole.student: {
      AppPermission.trackPersonalMood,
      AppPermission.viewPersonalHistory,
      AppPermission.viewWellnessResources,
    },
    AppRole.anonymous: {
      AppPermission.trackPersonalMood,
      AppPermission.viewPersonalHistory,
      AppPermission.viewWellnessResources,
      AppPermission.usePseudonymousIdentity,
      AppPermission.submitCounsellingRequest,
      AppPermission.viewOwnCounsellingRequests,
    },
    AppRole.counsellor: {
      AppPermission.viewAllCounsellingRequests,
      AppPermission.reviewCounsellingRequests,
    },
    AppRole.admin: {
      AppPermission.viewAllCounsellingRequests,
      AppPermission.reviewCounsellingRequests,
      AppPermission.approveCounsellors,
    },
  };

  static Set<AppPermission> permissionsFor(AppRole role) =>
      permissionsByRole[role] ?? const {};

  static bool hasPermission(AppRole role, AppPermission permission) =>
      permissionsFor(role).contains(permission);

  static String dashboardRouteFor(AppRole role) {
    switch (role) {
      case AppRole.student:
        return AppRoutes.studentHome;
      case AppRole.anonymous:
        return AppRoutes.anonymous;
      case AppRole.counsellor:
        return AppRoutes.counsellor;
      case AppRole.admin:
        return AppRoutes.admin;
    }
  }

  static String loginRouteForLocation(String location) {
    if (location == AppRoutes.counsellor) return AppRoutes.counsellorLogin;
    if (location == AppRoutes.admin) return AppRoutes.adminLogin;
    if (location == AppRoutes.anonymous) return AppRoutes.roleSelection;
    return AppRoutes.studentLogin;
  }

  static bool canAccessLocation({
    required AppRole role,
    required String location,
    bool isActive = true,
  }) {
    if (location.startsWith(AppRoutes.student)) {
      return role == AppRole.student && isActive;
    }
    if (location == AppRoutes.anonymous) {
      return role == AppRole.anonymous;
    }
    if (location == AppRoutes.counsellor) {
      return role == AppRole.counsellor && isActive;
    }
    if (location == AppRoutes.admin) {
      return role == AppRole.admin && isActive;
    }
    return true;
  }
}
