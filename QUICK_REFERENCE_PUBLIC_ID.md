# Quick Reference: PublicID vs UID

## When to Use What

### 🎨 UI Display - Use PublicID
```dart
// ✅ CORRECT
Text('Doctor ID: ${doctor.publicId}')  // Shows: "doc123"

// ❌ WRONG
Text('Doctor ID: ${doctor.id}')  // Shows: "IR8Pwx8CD4V4utp7Uvh9aQfWZUz2"
```

### 📝 User Input - Accept PublicID
```dart
// ✅ CORRECT
TextField(
  decoration: InputDecoration(
    labelText: 'Enter Doctor ID',
    hintText: 'doc123',
  ),
)

// Then query by publicId
Doctor? doctor = await firestoreService.findDoctorByPublicId(enteredId);
```

### 💾 Internal Storage - Use UID
```dart
// ✅ CORRECT - Store UID
await firestore.collection('patients').doc(patientUid).update({
  'connectedDoctorId': doctorUid,  // Store UID
});

// ❌ WRONG - Don't store publicId in references
await firestore.collection('patients').doc(patientUid).update({
  'connectedDoctorId': 'doc123',  // Wrong!
});
```

### 🔍 Queries - Use UID for Lookups
```dart
// ✅ CORRECT - Query by UID for fast lookups
DocumentSnapshot doc = await firestore
    .collection('doctors')
    .doc(doctorUid)  // Use UID as document ID
    .get();

// ✅ CORRECT - Query by publicId for user connections
QuerySnapshot query = await firestore
    .collection('doctors')
    .where('publicId', isEqualTo: 'doc123')
    .limit(1)
    .get();
```

## Code Patterns

### Pattern 1: Display Current User's PublicID
```dart
// Get publicId for display
String? myPublicId = await publicIdService.getCurrentUserPublicId();

// Show in UI
Text('My ID: $myPublicId');  // Shows: "patient123"

// Copy to clipboard
Clipboard.setData(ClipboardData(text: myPublicId!));
```

### Pattern 2: Connect Using PublicID
```dart
// User enters publicId
String doctorPublicId = doctorIdController.text.trim();  // "doc123"

// Connect using FirestoreService (handles conversion internally)
await firestoreService.connectPatientToDoctor(
  patientId: currentUser.uid,  // UID
  doctorPublicId: doctorPublicId,  // publicId
);

// Service internally:
// 1. Finds doctor by publicId
// 2. Gets doctor's UID
// 3. Stores UID in patient's connectedDoctorId
```

### Pattern 3: Display Connected User's PublicID
```dart
// Get connected doctor's UID from patient
String? doctorUid = patient.connectedDoctorId;

// Convert UID to publicId for display
String? doctorPublicId = await publicIdService.getPublicIdByUid(doctorUid!);

// Show in UI
Text('Connected Doctor: $doctorPublicId');  // Shows: "doc123"
```

## Common Mistakes to Avoid

### ❌ Mistake 1: Showing UID in UI
```dart
// WRONG
showDialog(
  content: Text('Share this ID: ${currentUser.uid}'),
);

// CORRECT
String? publicId = await publicIdService.getCurrentUserPublicId();
showDialog(
  content: Text('Share this ID: $publicId'),
);
```

### ❌ Mistake 2: Storing PublicID in References
```dart
// WRONG
await firestore.collection('patients').doc(patientUid).update({
  'connectedDoctorId': 'doc123',  // Don't store publicId!
});

// CORRECT
Doctor? doctor = await firestoreService.findDoctorByPublicId('doc123');
await firestore.collection('patients').doc(patientUid).update({
  'connectedDoctorId': doctor.id,  // Store UID
});
```

### ❌ Mistake 3: Querying by UID When User Enters ID
```dart
// WRONG - User enters publicId, but you query by document ID
String enteredId = 'doc123';
DocumentSnapshot doc = await firestore.collection('doctors').doc(enteredId).get();
// This fails because document ID is UID, not publicId

// CORRECT - Query by publicId field
QuerySnapshot query = await firestore
    .collection('doctors')
    .where('publicId', isEqualTo: enteredId)
    .limit(1)
    .get();
```

## Service Methods Quick Reference

### PublicIdService
```dart
// Get current user's publicId
String? myId = await publicIdService.getCurrentUserPublicId();

// Convert UID → publicId
String? publicId = await publicIdService.getPublicIdByUid(uid);

// Convert publicId → UID
String? uid = await publicIdService.getUidByPublicId('doc123');
```

### FirestoreService
```dart
// Find by publicId
Doctor? doctor = await firestoreService.findDoctorByPublicId('doc123');
AshaWorker? asha = await firestoreService.findAshaByPublicId('asha123');

// Connect using publicId (stores UID internally)
await firestoreService.connectPatientToDoctor(
  patientId: patientUid,
  doctorPublicId: 'doc123',
);

await firestoreService.connectPatientToAsha(
  patientId: patientUid,
  ashaPublicId: 'asha123',
);

await firestoreService.connectAshaToDoctor(
  ashaId: ashaUid,
  doctorPublicId: 'doc123',
);
```

## Validation

### PublicID Format Rules
```dart
// Doctor: must start with "doc"
AuthService.validatePublicIdPrefix('doc123', UserRoleNew.doctor);  // ✅ Pass

// ASHA: must start with "asha"
AuthService.validatePublicIdPrefix('asha456', UserRoleNew.asha);  // ✅ Pass

// Patient: must start with "patient"
AuthService.validatePublicIdPrefix('patient789', UserRoleNew.patient);  // ✅ Pass

// Invalid
AuthService.validatePublicIdPrefix('xyz123', UserRoleNew.doctor);  // ❌ Throws PublicIdException
```

## Remember

1. **PublicID = User-Facing** (doc123, asha123, patient123)
2. **UID = Internal** (IR8Pwx8CD4V4utp7Uvh9aQfWZUz2)
3. **Display = PublicID**
4. **Storage = UID**
5. **User Input = PublicID**
6. **Queries = Both (depending on context)**
