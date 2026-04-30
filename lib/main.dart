import 'package:flutter/material.dart';
import 'register_page.dart';
import 'dashboard_page.dart';
import 'forgot_password.dart';
import '../services/auth_service.dart';

void main() {
  runApp(const DenimHubApp());
}

class DenimHubApp extends StatelessWidget {
  const DenimHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.light),
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isCheckingAutoLogin = true;
  bool _fingerprintEnabled = false;

  @override
  void initState() {
    super.initState();
    _checkAutoLogin();
    _checkFingerprintEnabled();
  }

  /// Check if user can auto-login with saved token
  Future<void> _checkAutoLogin() async {
    try {
      final canAutoLogin = await AuthService.canAutoLogin()
          .timeout(const Duration(seconds: 3), onTimeout: () => false);
      if (canAutoLogin) {
        // User has a valid token, navigate to dashboard
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const DashboardPage()),
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _isCheckingAutoLogin = false;
          });
        }
      }
    } catch (e) {
      print('Auto-login check error: $e');
      if (mounted) {
        setState(() {
          _isCheckingAutoLogin = false;
        });
      }
    }
  }

  /// Check if fingerprint login was previously enabled
  Future<void> _checkFingerprintEnabled() async {
    try {
      final enabled = await AuthService.isFingerprintEnabled()
          .timeout(const Duration(seconds: 2), onTimeout: () => false);
      if (mounted) {
        setState(() {
          _fingerprintEnabled = enabled;
        });
      }
    } catch (e) {
      print('Fingerprint check error: $e');
    }
  }

  // API Login method with token storage
  Future<void> _login({bool enableFingerprint = false}) async {
    // Validate fields
    if (_usernameController.text.isEmpty) {
      _showMessage('Please enter username');
      return;
    }
    if (_passwordController.text.isEmpty) {
      _showMessage('Please enter password');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Call AuthService login which handles API call + token storage
      final result = await AuthService.login(
        _usernameController.text,
        _passwordController.text,
        enableFingerprint: enableFingerprint,
      );

      if (result['success'] == true) {
        _showMessage(result['message'] ?? 'Login successful!', isError: false);
        // Navigate to dashboard on successful login
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const DashboardPage()),
          );
        }
      } else {
        // Show error message
        _showMessage(result['message'] ?? 'Login failed');
      }
    } catch (e) {
      print('Login exception: $e');
      _showMessage('Login error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Handle fingerprint login button tap
  Future<void> _handleFingerprintLogin() async {
    try {
      // Check if device supports biometrics
      final isSupported = await AuthService.isDeviceSupported();
      final canCheck = await AuthService.canCheckBiometrics();

      if (!isSupported || !canCheck) {
        _showMessage('Fingerprint is not available on this device. Please login with username/password.');
        return;
      }

      // Show fingerprint dialog
      if (mounted) _showFingerprintBottomSheet(context);
    } catch (e) {
      print('Fingerprint check error: $e');
      _showMessage('Fingerprint check failed: $e');
    }
  }

  /// Authenticate with fingerprint and login
  Future<void> _authenticateWithFingerprint() async {
    Navigator.pop(context); // Close bottom sheet

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await AuthService.loginWithFingerprint();

      if (result['success'] == true) {
        // Fingerprint verified - get the saved username
        final savedUsername = result['username'] as String?;
        if (savedUsername != null) {
          _usernameController.text = savedUsername;
        }

        // If passwordless login is supported (with refresh token)
        if (result['requiresPassword'] != true) {
          // Navigate directly to dashboard
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const DashboardPage()),
            );
          }
        } else {
          // Need password - inform user and let them type it
          _showMessage(result['message'] ?? 'Fingerprint verified. Please enter your password.', isError: false);
        }
      } else {
        _showMessage(result['message'] ?? 'Fingerprint authentication failed');
      }
    } catch (e) {
      print('Fingerprint login exception: $e');
      _showMessage('Fingerprint error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // This is the function for the pop-up
  void _showFingerprintBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: 250,
          width: double.infinity,
          decoration: const BoxDecoration(
            color: Color(0xFFF5F5DC), // Beige/Cream background
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Do you want to use your fingerprint?",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              const Text("Place your registered finger to your phone's sensor."),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      "USE USER/PASS INSTEAD",
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _authenticateWithFingerprint,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black87,
                    ),
                    child: const Text('AUTHENTICATE', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Show loading while checking auto-login
    if (_isCheckingAutoLogin) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: const AssetImage('assets/denimbg.png'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
             Colors.black.withOpacity(0.85), // Adjusting this changes the "darkness"
              BlendMode.dstATop, 
            ),
          ),
        ),
        child: Stack(
          children: [
            SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 45),
                  // Brand Logo Header
                  Container(
                    width: 320, // Example: Set a fixed width to control the overall rectangle size
                    height: 70, // Example: Set a fixed height to control the overall rectangle size
                    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 40), 
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black, width: 1.5), // Matches the black outline in image
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 5,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/RRJ.jpg', 
                      fit: BoxFit.fill, // Stretches the image to perfectly fill the container's bounds
                    ),
                  ),
                  const Text(
                    "DenimHub Inventory Management",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 2, offset: Offset(1, 1))]),
                  ),
                  const Text(
                    "WELCOME!",
                    style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, shadows: [Shadow(blurRadius: 2, offset: Offset(1, 1))]),
                  ),
                  const SizedBox(height: 20),
                  // Lock Icon
                  const CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    child: Icon(Icons.lock, size: 60, color: Colors.brown),
                  ),
                  const SizedBox(height: 40),
                  // Input Fields
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: CustomTextField(
                      hint: "Username",
                      controller: _usernameController,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: CustomTextField(
                      hint: "Password",
                      isObscure: true,
                      controller: _passwordController,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: GestureDetector(
                        onTap: () {
                          // This triggers the popup
                          showDialog(
                            context: context,
                            builder: (BuildContext context) {
                              return const ForgotPassword(); 
                            },
                          );
                        },
                        child: const Text(
                          "Forgot your password?",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  // Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 60),
                    child: Row(
                      children: [
                        Expanded(
                          child: ActionButton(
                            label: "LOGIN", 
                            color: Colors.black87,
                            onPressed: () => _login(enableFingerprint: false),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: ActionButton(
                            label: "REGISTER", 
                            color: Colors.black87,
                            onPressed: () {
                              // This connects to the 'RegisterPage' in your new file
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const RegisterPage()),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Enable Fingerprint Checkbox
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Checkbox(
                        value: _fingerprintEnabled,
                        onChanged: (value) {
                          setState(() {
                            _fingerprintEnabled = value ?? false;
                          });
                        },
                        fillColor: WidgetStateProperty.all(Colors.white),
                        checkColor: Colors.black,
                      ),
                      const Text(
                        'Enable Fingerprint Login',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Fingerprint Button (The Trigger)
                  if (_fingerprintEnabled)
                    GestureDetector(
                      onTap: _handleFingerprintLogin,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5DC).withOpacity(0.9),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.black, width: 2),
                        ),
                        child: Column(
                          children: const [
                            Icon(Icons.fingerprint, size: 60, color: Colors.black54),
                            Text("USE FINGERPRINT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 40), // Bottom padding for scrolling
                ],
              ),
            ),
            // Loading overlay
            if (_isLoading)
              Container(
                color: Colors.black.withOpacity(0.5),
                child: const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Reusable Text Field Widget
class CustomTextField extends StatelessWidget {
  final String hint;
  final bool isObscure;
  final TextEditingController controller;

  const CustomTextField({
    super.key, 
    required this.hint, 
    this.isObscure = false,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: isObscure,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF5F5DC).withOpacity(0.8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: const BorderSide(color: Colors.black, width: 2),
        ),
      ),
    );
  }
}

// Reusable Button Widget
class ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  const ActionButton({
    super.key,
    required this.label, 
    required this.color, 
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: onPressed,
      child: Text(label, style: const TextStyle(color: Colors.white)),
    );
  }
}
