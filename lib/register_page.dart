import 'package:flutter/material.dart';
import 'store_selection_page.dart';
import '../services/api_service.dart';
import '../models/user.dart';

class Store {
  final String name;
  final String code;
  final String location;

  Store(this.name, this.code, this.location);
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Controllers for all input fields
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _storeController = TextEditingController();
  
  bool _isLoading = false;
  bool _fingerprintRegistered = false;

  void _openStoreSelection() async {
    debugPrint("🛒 [DEBUG] Store icon clicked!");
    final Store? result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const StoreSelectionPage()),
    );

    if (result != null) {
      debugPrint("✅ [DEBUG] Store selected: ${result.name} (${result.code})");
      setState(() {
        _storeController.text = result.code;
      });
    } else {
      debugPrint("❌ [DEBUG] No store selected");
    }
  }

  void _nextPage() {
    debugPrint("📄 [DEBUG] Validating page 1 fields...");
    
    // Validate first page fields before proceeding
    if (_firstNameController.text.isEmpty) {
      debugPrint("❌ [DEBUG] First name is empty");
      _showMessage('Please enter first name');
      return;
    }
    if (_lastNameController.text.isEmpty) {
      debugPrint("❌ [DEBUG] Last name is empty");
      _showMessage('Please enter last name');
      return;
    }
    if (_usernameController.text.isEmpty) {
      debugPrint("❌ [DEBUG] Username is empty");
      _showMessage('Please enter username');
      return;
    }
    if (_passwordController.text.isEmpty) {
      debugPrint("❌ [DEBUG] Password is empty");
      _showMessage('Please enter password');
      return;
    }
    if (_confirmPasswordController.text.isEmpty) {
      debugPrint("❌ [DEBUG] Confirm password is empty");
      _showMessage('Please confirm password');
      return;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      debugPrint("❌ [DEBUG] Passwords do not match");
      _showMessage('Passwords do not match');
      return;
    }
    if (_storeController.text.isEmpty) {
      debugPrint("❌ [DEBUG] Store code is empty");
      _showMessage('Please select a store');
      return;
    }

    debugPrint("✅ [DEBUG] Page 1 validation passed!");
    debugPrint("📝 [DEBUG] First Name: ${_firstNameController.text}");
    debugPrint("📝 [DEBUG] Last Name: ${_lastNameController.text}");
    debugPrint("📝 [DEBUG] Username: ${_usernameController.text}");
    debugPrint("📝 [DEBUG] Store Code: ${_storeController.text}");

    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _prevPage() {
    if (_currentPage == 0) {
      Navigator.pop(context);
    } else {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  // Simulate fingerprint registration
  Future<void> _simulateFingerprintRegistration() async {
    debugPrint("🖐️ [DEBUG] Starting fingerprint simulation...");
    
    setState(() {
      _isLoading = true;
    });

    // Simulate fingerprint scanning delay
    await Future.delayed(const Duration(seconds: 2));

    setState(() {
      _isLoading = false;
      _fingerprintRegistered = true;
    });

    debugPrint("✅ [DEBUG] Fingerprint registered successfully!");
    
    // After fingerprint is "registered", proceed with actual registration
    _registerUser();
  }

  // Skip fingerprint and register directly
  void _skipFingerprint() {
    debugPrint("⏭️ [DEBUG] Skipping fingerprint registration");
    _registerUser();
  }

  // API Registration method
  Future<void> _registerUser() async {
    debugPrint("🚀 [DEBUG] Starting user registration...");
    
    setState(() {
      _isLoading = true;
    });

    // Create user object
    final user = User(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      storeCode: _storeController.text.trim(),
    );

    debugPrint("📤 [DEBUG] Sending registration request:");
    debugPrint("   First Name: ${user.firstName}");
    debugPrint("   Last Name: ${user.lastName}");
    debugPrint("   Username: ${user.username}");
    debugPrint("   Store Code: ${user.storeCode}");
    debugPrint("   Fingerprint Enabled: $_fingerprintRegistered");

    try {
      // Call API
      final result = await ApiService.register(user);
      
      debugPrint("📥 [DEBUG] API Response: $result");

      setState(() {
        _isLoading = false;
      });

      if (result['success']) {
        debugPrint("✅ [DEBUG] Registration successful!");
        _showMessage(result['message'] ?? 'Registration successful!', isError: false);
        
        // Navigate back to login page after successful registration
        Future.delayed(const Duration(seconds: 2), () {
          Navigator.pop(context);
        });
      } else {
        debugPrint("❌ [DEBUG] Registration failed: ${result['message']}");
        _showMessage(result['message'] ?? 'Registration failed');
      }
    } catch (e) {
      debugPrint("💥 [DEBUG] Exception during registration: $e");
      setState(() {
        _isLoading = false;
      });
      _showMessage('Error: $e');
    }
  }

  void _showMessage(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _storeController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: const AssetImage('assets/denimbg.png'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.4),
              BlendMode.darken,
            ),
          ),
        ),
        child: Center(
          child: Container(
            width: MediaQuery.of(context).size.width * 0.9,
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5DC),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.black, width: 2),
            ),
            child: Stack(
              children: [
                PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (int page) => setState(() => _currentPage = page),
                  children: [
                    _buildInfoStep(),
                    _buildFingerprintStep(),
                  ],
                ),
                // Loading overlay
                if (_isLoading)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- PAGE 1: INFO ---
  Widget _buildInfoStep() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.assignment_ind, size: 80, color: Colors.black87),
          const Text("REGISTRATION", 
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.circle, size: 10),
              const SizedBox(width: 8),
              Icon(Icons.circle_outlined, size: 10, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 20),
          _inputField("First Name", controller: _firstNameController),
          _inputField("Last Name", controller: _lastNameController),
          _inputField("Username", controller: _usernameController),
          _inputField("Password", controller: _passwordController, isObscure: true),
          _inputField("Confirm Password", controller: _confirmPasswordController, isObscure: true),
          const Divider(color: Colors.black54, thickness: 1),
          TextField(
            controller: _storeController,
            readOnly: true,
            decoration: InputDecoration(
              hintText: "Store Code",
              fillColor: Colors.white,
              filled: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              suffixIcon: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _openStoreSelection,
                child: Container(
                  width: 60,
                  decoration: const BoxDecoration(
                    border: Border(left: BorderSide(color: Colors.black)),
                  ),
                  child: const Icon(Icons.store, color: Colors.black),
                ),
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const Spacer(),
          _navButtons(onNext: _nextPage),
        ],
      ),
    );
  }

  // --- PAGE 2: FINGERPRINT ---
  Widget _buildFingerprintStep() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(Icons.assignment_ind, size: 80),
          const Text("FINGERPRINT AUTHENTICATION", 
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.circle_outlined, size: 10, color: Colors.grey),
              const SizedBox(width: 8),
              const Icon(Icons.circle, size: 10),
            ],
          ),
          const SizedBox(height: 40),
          GestureDetector(
            onTap: _simulateFingerprintRegistration,
            child: const Icon(Icons.fingerprint, size: 180, color: Colors.blueAccent),
          ),
          const SizedBox(height: 20),
          const Text(
            "Tap the fingerprint icon to register your fingerprint.",
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: _skipFingerprint,
            child: const Text(
              "Skip Fingerprint",
              style: TextStyle(color: Colors.grey, decoration: TextDecoration.underline),
            ),
          ),
          const Spacer(),
          _navButtons(onNext: _skipFingerprint, isFinal: true),
        ],
      ),
    );
  }

  Widget _inputField(String hint, {bool isObscure = false, required TextEditingController controller}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        obscureText: isObscure,
        decoration: InputDecoration(
          hintText: hint,
          fillColor: Colors.white,
          filled: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _navButtons({required VoidCallback onNext, bool isFinal = false}) {
    return Row(
      children: [
        Expanded(
          child: _button("PREV", Colors.black87, _prevPage),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: _button(isFinal ? "SIGN UP" : "NEXT", 
              isFinal ? const Color.fromARGB(255, 255, 17, 0) : Colors.black87, onNext),
        ),
      ],
    );
  }

  Widget _button(String text, Color color, VoidCallback pressed) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: pressed,
      child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    );
  }
}