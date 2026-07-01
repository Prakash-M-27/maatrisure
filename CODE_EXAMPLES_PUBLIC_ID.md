# Complete Code Examples: PublicID Implementation

## Example 1: Patient Dashboard - Display Own PublicID

```dart
class _PatientDashboardState extends State<PatientDashboard> {
  final PublicIdService _publicIdService = PublicIdService();
  String? _myPublicId;
  
  @override
  void initState() {
    super.initState();
    _loadPublicId();
  }
  
  Future<void> _loadPublicId() async {
    String? publicId = await _publicIdService.getCurrentUserPublicId();
    setState(() => _myPublicId = publicId);
  }
  
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          Text('My Patient ID'),
          Text(
            _myPublicId ?? 'Loading...',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          IconButton(
            icon: Icon(Icons.copy),
            onPressed: () async {
              if (_myPublicId != null) {
                await Clipboard.setData(ClipboardData(text: _myPublicId!));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('ID copied: $_myPublicId')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
```

**Output:** Patient sees `patient123` (not `IR8Pwx8CD4V4utp7Uvh9aQfWZUz2`)

---

## Example 2: Patient Connects to Doctor Using PublicID

```dart
void _showDoctorConnectDialog() {
  final TextEditingController doctorIdController = TextEditingController();

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Connect with Doctor'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Enter the Doctor ID (e.g., doc123):'),
          SizedBox(height: 16),
          TextField(
            controller: doctorIdController,
            decoration: InputDecoration(
              labelText: 'Doctor ID',
              hintText: 'doc123',
              prefixIcon: Icon(Icons.medical_services),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            await _connectToDoctor(doctorIdController.text.trim());
            Navigator.pop(context);
          },
          child: Text('Connect'),
        ),
      ],
    ),
  );
}

Future<void> _connectToDoctor(String doctorPublicId) async {
  if (doctorPublicId.isEmpty) return;
  
  try {
    // Use FirestoreService - it handles publicId → UID conversion
    await _firestoreService.connectPatientToDoctor(
      patientId: _currentUser!.id,  // Patient's UID
      doctorPublicId: doctorPublicId,  // Doctor's publicId (e.g., "doc123")
    );
    
    // Reload to show updated connection
    await _loadUserData();
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Connected to doctor: $doctorPublicId')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Failed: $e'),
        backgroundColor: Colors.red,
      ),
    );
  }
}
```

**Flow:**
1. Patient enters: `doc123`
2. System queries: `collection('doctors').where('publicId', isEqualTo: 'doc123')`
3. Finds doctor with UID: `IR8Pwx8CD4V4utp7Uvh9aQfWZUz2`
4. Updates patient: `connectedDoctorId = 'IR8Pwx8CD4V4utp7Uvh9aQfWZUz2'`
5. Shows success: "Connected to doctor: doc123"

---

## Example 3: Display Connected Doctor's PublicID

```dart
class _PatientDashboardState extends State<PatientDashboard> {
  Patient? _currentPatient;
  String? _connectedDoctorPublicId;
  
  Future<void> _loadConnectedDoctor() async {
    if (_currentPatient?.connectedDoctorId != null) {
      // Convert doctor's UID to publicId for display
      String? doctorPublicId = await _publicIdService.getPublicIdByUid(
        _currentPatient!.connectedDoctorId!
      );
      setState(() => _connectedDoctorPublicId = doctorPublicId);
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: _showDoctorConnectDialog,
      child: Text(
        _connectedDoctorPublicId != null
            ? 'Connected: $_connectedDoctorPublicId'  // Shows: "Connected: doc123"
            : 'Connect with Doctor'
      ),
    );
  }
}
```

**Output:** Button shows `Connected: doc123` (not `Connected: IR8Pwx8CD4V4utp7Uvh9aQfWZUz2`)

---

## Example 4: Doctor Shares PublicID

```dart
class _DoctorDashboardState extends State<DoctorDashboard> {
  String? _myPublicId;
  
  void _showDoctorId() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Doctor ID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Share this ID with patients:'),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _myPublicId ?? 'Loading...',  // Shows: "doc123"
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  SizedBox(width: 8),
                  IconButton(
                    icon: Icon(Icons.copy),
                    onPressed: () async {
                      if (_myPublicId != null) {
                        await Clipboard.setData(ClipboardData(text: _myPublicId!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('ID copied: $_myPublicId')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }
}
```

**Output:** Dialog shows `doc123` with copy button

---

## Example 5: FirestoreService - Connection Logic

```dart
// lib/services/firestore_service.dart

/// Connect patient to doctor using doctor's publicId
Future<bool> connectPatientToDoctor({
  required String patientId,  // Patient's UID
  required String doctorPublicId,  // Doctor's publicId (e.g., "doc123")
}) async {
  // Step 1: Find doctor by publicId
  Doctor? doctor = await findDoctorByPublicId(doctorPublicId);
  
  if (doctor == null) {
    throw Exception('Doctor with ID "$doctorPublicId" not found');
  }

  // Step 2: Update patient document with doctor's UID
  await _firestore
      .collection('patients')
      .doc(patientId)
      .update({
        'connectedDoctorId': doctor.id,  // Store UID, not publicId
      });

  // Step 3: Add patient to doctor's connectedPatients array
  await _firestore
      .collection('doctors')
      .doc(doctor.id)
      .update({
        'connectedPatients': FieldValue.arrayUnion([patientId]),
      });

  return true;
}

/// Find doctor by publicId
Future<Doctor?> findDoctorByPublicId(String publicId) async {
  QuerySnapshot query = await _firestore
      .collection('doctors')
      .where('publicId', isEqualTo: publicId.toLowerCase())
      .limit(1)
      .get();

  if (query.docs.isNotEmpty) {
    return Doctor.fromMap(query.docs.first.data() as Map<String, dynamic>);
  }
  return null;
}
```

**Internal Flow:**
1. Input: `doctorPublicId = "doc123"`
2. Query: Find doctor where `publicId == "doc123"`
3. Result: Doctor with `id = "IR8Pwx8CD4V4utp7Uvh9aQfWZUz2"`
4. Update: `patient.connectedDoctorId = "IR8Pwx8CD4V4utp7Uvh9aQfWZUz2"`

---

## Example 6: PublicIdService Implementation

```dart
// lib/services/public_id_service.dart

class PublicIdService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get publicId for current logged-in user
  Future<String?> getCurrentUserPublicId() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return await getPublicIdByUid(uid);
  }

  /// Convert UID → publicId
  Future<String?> getPublicIdByUid(String uid) async {
    // Check doctors collection
    final doctorDoc = await _firestore.collection('doctors').doc(uid).get();
    if (doctorDoc.exists) {
      return doctorDoc.data()?['publicId'];
    }

    // Check asha_workers collection
    final ashaDoc = await _firestore.collection('asha_workers').doc(uid).get();
    if (ashaDoc.exists) {
      return ashaDoc.data()?['publicId'];
    }

    // Check patients collection
    final patientDoc = await _firestore.collection('patients').doc(uid).get();
    if (patientDoc.exists) {
      return patientDoc.data()?['publicId'];
    }

    return null;
  }

  /// Convert publicId → UID
  Future<String?> getUidByPublicId(String publicId) async {
    final normalizedId = publicId.toLowerCase();

    // Check doctors
    final doctorQuery = await _firestore
        .collection('doctors')
        .where('publicId', isEqualTo: normalizedId)
        .limit(1)
        .get();
    if (doctorQuery.docs.isNotEmpty) {
      return doctorQuery.docs.first.id;
    }

    // Check asha_workers
    final ashaQuery = await _firestore
        .collection('asha_workers')
        .where('publicId', isEqualTo: normalizedId)
        .limit(1)
        .get();
    if (ashaQuery.docs.isNotEmpty) {
      return ashaQuery.docs.first.id;
    }

    // Check patients
    final patientQuery = await _firestore
        .collection('patients')
        .where('publicId', isEqualTo: normalizedId)
        .limit(1)
        .get();
    if (patientQuery.docs.isNotEmpty) {
      return patientQuery.docs.first.id;
    }

    return null;
  }
}
```

---

## Example 7: Error Handling

```dart
Future<void> _connectToDoctor(String doctorPublicId) async {
  try {
    // Validate input
    if (doctorPublicId.isEmpty) {
      throw Exception('Please enter a Doctor ID');
    }
    
    // Validate prefix (optional)
    if (!doctorPublicId.toLowerCase().startsWith('doc')) {
      throw Exception('Doctor ID must start with "doc"');
    }
    
    // Attempt connection
    await _firestoreService.connectPatientToDoctor(
      patientId: _currentUser!.id,
      doctorPublicId: doctorPublicId,
    );
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('✅ Connected to doctor: $doctorPublicId'),
        backgroundColor: Colors.green,
      ),
    );
    
  } catch (e) {
    String errorMessage = e.toString();
    
    // User-friendly error messages
    if (errorMessage.contains('not found')) {
      errorMessage = 'Doctor with ID "$doctorPublicId" not found. Please check the ID.';
    }
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ $errorMessage'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 4),
      ),
    );
  }
}
```

---

## Example 8: Complete Patient Dashboard Widget

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/public_id_service.dart';
import '../../services/firestore_service.dart';

class PatientDashboard extends StatefulWidget {
  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  final PublicIdService _publicIdService = PublicIdService();
  final FirestoreService _firestoreService = FirestoreService();
  
  String? _myPublicId;
  String? _connectedDoctorPublicId;
  String? _connectedAshaPublicId;
  
  @override
  void initState() {
    super.initState();
    _loadData();
  }
  
  Future<void> _loadData() async {
    // Load my publicId
    String? myId = await _publicIdService.getCurrentUserPublicId();
    
    // Load connected doctor's publicId
    String? doctorId = _currentPatient?.connectedDoctorId;
    String? doctorPublicId;
    if (doctorId != null) {
      doctorPublicId = await _publicIdService.getPublicIdByUid(doctorId);
    }
    
    // Load connected ASHA's publicId
    String? ashaId = _currentPatient?.connectedAshaId;
    String? ashaPublicId;
    if (ashaId != null) {
      ashaPublicId = await _publicIdService.getPublicIdByUid(ashaId);
    }
    
    setState(() {
      _myPublicId = myId;
      _connectedDoctorPublicId = doctorPublicId;
      _connectedAshaPublicId = ashaPublicId;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // My ID Card
          _buildMyIdCard(),
          
          // Connect Buttons
          _buildConnectButton(
            label: _connectedDoctorPublicId != null
                ? 'Connected: $_connectedDoctorPublicId'
                : 'Connect with Doctor',
            onPressed: _showDoctorConnectDialog,
          ),
          
          _buildConnectButton(
            label: _connectedAshaPublicId != null
                ? 'Connected: $_connectedAshaPublicId'
                : 'Connect with ASHA Worker',
            onPressed: _showAshaConnectDialog,
          ),
        ],
      ),
    );
  }
  
  Widget _buildMyIdCard() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text('My Patient ID', style: TextStyle(fontSize: 16)),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _myPublicId ?? 'Loading...',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: Icon(Icons.copy),
                  onPressed: () async {
                    if (_myPublicId != null) {
                      await Clipboard.setData(ClipboardData(text: _myPublicId!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('ID copied: $_myPublicId')),
                      );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildConnectButton({required String label, required VoidCallback onPressed}) {
    return ElevatedButton(
      onPressed: onPressed,
      child: Text(label),
    );
  }
  
  void _showDoctorConnectDialog() {
    // Implementation from Example 2
  }
  
  void _showAshaConnectDialog() {
    // Similar to doctor dialog
  }
}
```

---

## Summary

**Key Takeaways:**
1. ✅ Always display publicId in UI
2. ✅ Always accept publicId from user input
3. ✅ Always store UID internally
4. ✅ Use PublicIdService for conversions
5. ✅ Use FirestoreService for connections
6. ✅ Handle errors gracefully
7. ✅ Provide copy functionality
8. ✅ Show connection status with publicId
