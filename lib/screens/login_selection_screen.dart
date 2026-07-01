import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'doctor/doctor_login_screen.dart';
import 'nurse/nurse_login_screen.dart';
import 'mother/patient_login_screen.dart';

class LoginSelectionScreen extends StatelessWidget {
  const LoginSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Choose Login Type', style: TextStyle(fontWeight: FontWeight.w600, letterSpacing: -0.3)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: AppColors.border, height: 1),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                const Text(
                  'Select your role to login',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                _buildRoleCard(
                  context,
                  'Pregnant Mother',
                  'Login to access monitoring services and health tracking',
                  Icons.pregnant_woman_rounded,
                  AppColors.primary,
                  () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const PatientLoginScreen()),
                  ),
                ),
                const SizedBox(height: 16),
                _buildRoleCard(
                  context,
                  'ASHA Worker',
                  'Login to monitor mothers and provide healthcare services',
                  Icons.health_and_safety_rounded,
                  AppColors.secondary,
                  () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const NurseLoginScreen()),
                  ),
                ),
                const SizedBox(height: 16),
                _buildRoleCard(
                  context,
                  'Doctor',
                  'Login to review patient data and provide medical guidance',
                  Icons.medical_services_rounded,
                  AppColors.accent,
                  () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (context) => const DoctorLoginScreen()),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(BuildContext context, String title, String description, IconData icon, Color color, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 28, color: color),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_ios_rounded, color: AppColors.textTertiary, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
