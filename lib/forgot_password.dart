import 'package:flutter/material.dart';
import 'services/api_service.dart';

class ForgotPassword extends StatefulWidget {
  const ForgotPassword({super.key});

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  // Step control: 0 = request, 1 = verify/reset
  int _currentStep = 0;
  bool _isLoading = false;

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  String? _devToken; // Token returned in dev mode (for testing without email)

  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Step 1: Request password reset token
  Future<void> _requestReset() async {
    final input = _usernameController.text.trim();
    if (input.isEmpty) {
      _showMessage('Please enter your username or email');
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.forgotPassword(input);

    setState(() => _isLoading = false);

    if (result['success'] == true) {
      // In dev mode, the backend returns the token directly
      if (result['token'] != null) {
        _devToken = result['token'];
        _tokenController.text = _devToken!;
      }

      setState(() => _currentStep = 1);
      _showMessage(
        result['token'] != null
            ? 'Dev mode: Token auto-filled. Enter new password below.'
            : 'Reset token sent! Check your email.',
        isError: false,
      );
    } else {
      _showMessage(result['message'] ?? 'Failed to send reset request');
    }
  }

  /// Step 2: Verify token and reset password
  Future<void> _resetPassword() async {
    final token = _tokenController.text.trim();
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (token.isEmpty) {
      _showMessage('Please enter the reset token');
      return;
    }
    if (newPassword.isEmpty || newPassword.length < 6) {
      _showMessage('Password must be at least 6 characters');
      return;
    }
    if (newPassword != confirmPassword) {
      _showMessage('Passwords do not match');
      return;
    }

    setState(() => _isLoading = true);

    final result = await ApiService.resetPassword(token, newPassword);

    setState(() => _isLoading = false);

    if (result['success'] == true) {
      _showMessage(result['message'] ?? 'Password reset successful!', isError: false);
      // Close dialog after short delay
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) Navigator.pop(context);
      });
    } else {
      _showMessage(result['message'] ?? 'Failed to reset password');
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _tokenController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5DC),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.black, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 60, color: Colors.black),
              const Text("****", style: TextStyle(letterSpacing: 4, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Text(
                _currentStep == 0 ? "Forgot your password?" : "Reset Password",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
              ),
              const SizedBox(height: 10),
              Text(
                _currentStep == 0
                    ? "Enter your username or email and we'll send you a reset token."
                    : "Enter the 6-digit token from your email and your new password.",
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Colors.black87),
              ),
              const SizedBox(height: 25),

              // Step 0: Request token
              if (_currentStep == 0) ...[
                _buildField("Username or Email", controller: _usernameController),
                const SizedBox(height: 30),
                _buildActionButton(
                  label: "SEND RESET TOKEN",
                  onPressed: _isLoading ? null : _requestReset,
                ),
              ],

              // Step 1: Verify token + reset
              if (_currentStep == 1) ...[
                _buildField("Reset Token (6 digits)", controller: _tokenController, keyboardType: TextInputType.number),
                const SizedBox(height: 15),
                _buildField("New Password", controller: _newPasswordController, isObscure: true),
                const SizedBox(height: 15),
                _buildField("Confirm Password", controller: _confirmPasswordController, isObscure: true),
                const SizedBox(height: 30),
                _buildActionButton(
                  label: "RESET PASSWORD",
                  onPressed: _isLoading ? null : _resetPassword,
                ),
                const SizedBox(height: 15),
                TextButton(
                  onPressed: _isLoading ? null : () => setState(() => _currentStep = 0),
                  child: const Text(
                    "← Back to Request",
                    style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
                  ),
                ),
              ],

              const SizedBox(height: 10),
              // Cancel button
              TextButton(
                onPressed: _isLoading ? null : () => Navigator.pop(context),
                child: const Text(
                  "CANCEL",
                  style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                ),
              ),

              // Loading indicator
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 15),
                  child: CircularProgressIndicator(color: Colors.black),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(String hint, {required TextEditingController controller, bool isObscure = false, TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      obscureText: isObscure,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.black),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.black54),
          borderRadius: BorderRadius.circular(4),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.black, width: 2),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }

  Widget _buildActionButton({required String label, required VoidCallback? onPressed}) {
    return Container(
      width: double.infinity,
      height: 45,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [Color(0xFF434343), Color(0xFF000000)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

