import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Import this for TextInputFormatter
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';

void main() {
  runApp(const MaterialApp(
    home: AadharVerificationScreen(),
    debugShowCheckedModeBanner: false,
  ));
}

class AadharVerificationScreen extends StatefulWidget {
  const AadharVerificationScreen({Key? key}) : super(key: key);

  @override
  State<AadharVerificationScreen> createState() =>
      _AadharVerificationScreenState();
}

class _AadharVerificationScreenState extends State<AadharVerificationScreen> {
  final TextEditingController aadharController = TextEditingController();
  final TextEditingController otpController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();

  bool isOtpScreen = false;
  String? imageUrl;
  Uint8List? imageBytes;

  /// API 1: Submit Aadhaar
  Future<void> _submitAadhar() async {
    final url =
    Uri.parse("https://uat.mysmartcaredoc.net/ABHA_Api/abha_account_creation1");

    // Remove any spaces before sending the Aadhaar number to the API
    final String cleanAadharNumber = aadharController.text.trim().replaceAll(' ', '');

    final body = {
      "AadhaarNumber": cleanAadharNumber,
    };

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      print("API 1 Response Code: ${response.statusCode}");
      print("API 1 Raw Response: ${response.body}");

      if (response.statusCode == 200) {
        setState(() {
          isOtpScreen = true;
        });
      }
    } catch (e) {
      print("API 1 Error: $e");
    }
  }

  /// API 2: Verify OTP
  Future<void> _verifyOtp() async {
    final url = Uri.parse(
        "https://uat.mysmartcaredoc.net/ABHA_Api/abha_account_creation_otp_verify1");

    final body = {
      "otpValue": otpController.text.trim(),
      "mobile": mobileController.text.trim(),
    };

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      print("API 2 Response Code: ${response.statusCode}");
      print("API 2 Raw Response: ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == "success") {
          print("Status: ${data['status']}");
          print("Image URL: ${data['file_url']}");

          imageUrl = data['file_url'];
          await _loadImageFromUrl(imageUrl!);
        }
      }
    } catch (e) {
      print("API 2 Error: $e");
    }
  }

  /// Load Image from URL and check validity
  Future<void> _loadImageFromUrl(String url) async {
    try {
      final imgResponse = await http.get(Uri.parse(url));
      print("Image Test Response Code: ${imgResponse.statusCode}");
      print("Image Content-Type: ${imgResponse.headers['content-type']}");
      print("Image Response Bytes Length: ${imgResponse.bodyBytes.length}");

      if (imgResponse.statusCode == 200 &&
          imgResponse.headers['content-type'] != null &&
          imgResponse.headers['content-type']!.startsWith("image")) {
        setState(() {
          imageBytes = imgResponse.bodyBytes;
        });
        print("Image loaded successfully.");
      } else {
        print("Invalid image data from server.");
        setState(() {
          imageBytes = null;
        });
      }
    } catch (e) {
      print("Error loading image: $e");
      setState(() {
        imageBytes = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.lightBlue.shade50,
      appBar: AppBar(
        title: Text(
          "Aadhar Verification",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.lightBlue,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: isOtpScreen ? _buildOtpScreen() : _buildAadharScreen(),
      ),
    );
  }

  /// Screen 1: Aadhaar Input
  Widget _buildAadharScreen() {
    return Center(
      child: Card(
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Enter Aadhaar Number",
                  style: GoogleFonts.poppins(
                      fontSize: 18, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              TextField(
                controller: aadharController,
                decoration: InputDecoration(
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  hintText: "Aadhaar Number",
                  hintStyle: GoogleFonts.poppins(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: TextInputType.number,
                // Add input formatters here
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly, // Allow only digits
                  LengthLimitingTextInputFormatter(12), // Limit to 12 digits
                  _AadharInputFormatter(), // Custom formatter for spacing
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submitAadhar,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.lightBlue,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 20)),
                child: Text("Submit",
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Screen 2: OTP + Mobile Input
  Widget _buildOtpScreen() {
    return SingleChildScrollView(
      child: Center(
        child: Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Enter OTP and Mobile Number",
                    style: GoogleFonts.poppins(
                        fontSize: 18, fontWeight: FontWeight.w500)),
                const SizedBox(height: 10),
                TextField(
                  controller: otpController,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    hintText: "OTP",
                    hintStyle: GoogleFonts.poppins(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly, // Allow only digits
                    LengthLimitingTextInputFormatter(6), // Typical OTP length
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: mobileController,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    hintText: "Mobile Number",
                    hintStyle: GoogleFonts.poppins(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly, // Allow only digits
                    LengthLimitingTextInputFormatter(10), // Indian mobile number length
                  ],
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _verifyOtp,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightBlue,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 20)),
                  child: Text("Verify",
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 20),
                if (imageBytes != null) ...[
                  Text("ABHA Card Image:",
                      style: GoogleFonts.poppins(fontSize: 16)),
                  const SizedBox(height: 10),
                  Image.memory(
                    imageBytes!,
                    height: 200,
                    width: 300,
                    fit: BoxFit.contain,
                  ),
                ] else if (imageUrl != null) ...[
                  Text("Image URL (but image invalid):",
                      style: GoogleFonts.poppins(fontSize: 16)),
                  Text(imageUrl!,
                      style: GoogleFonts.poppins(color: Colors.red)),
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Custom TextInputFormatter for Aadhaar number spacing
class _AadharInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final String digitsOnly = newValue.text.replaceAll(' ', '');
    final StringBuffer newText = StringBuffer();

    for (int i = 0; i < digitsOnly.length; i++) {
      newText.write(digitsOnly[i]);
      if ((i + 1) % 4 == 0 && (i + 1) != digitsOnly.length) {
        newText.write(' ');
      }
    }

    return TextEditingValue(
      text: newText.toString(),
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}