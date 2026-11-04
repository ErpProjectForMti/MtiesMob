import 'package:flutter/material.dart';
import '../../../profile/data/profile_models.dart';
import '../../../profile/presentation/employee_profile_screen.dart';

class ChatProfileNavigation {
  ChatProfileNavigation._();

  static void openProfile(
    BuildContext context, {
    required String userId,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? role,
    String? profilePictureUrl,
  }) {
    if (userId.trim().isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EmployeeProfileScreen(
          employee: EmployeeSummaryModel(
            id: userId,
            fullName: fullName ?? 'مهندس MTI',
            email: email,
            phoneNumber: phoneNumber,
            jobTitle: role ?? 'مهندس نظم ومشروعات',
            departmentName: 'المكتب الفني والتيار الخفيف',
            companyName: 'MTI Engineering Solutions',
            employeeCode:
                'MTI-${userId.length >= 6 ? userId.substring(0, 6).toUpperCase() : "EMP"}',
            profilePictureUrl: profilePictureUrl,
            employmentStartDate: DateTime(2022, 1, 1),
          ),
        ),
      ),
    );
  }
}
