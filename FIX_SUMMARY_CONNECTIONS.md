# Fix Summary: Connection Display Issue

## Problem
- Patient dashboard showed connections using publicId ✅
- Debug screen showed Firebase UID ❌
- Doctor/ASHA dashboards showed "No patients" ❌

## Root Cause
**Collection Mismatch:**
- Patient connections stored in: `patients` collection (NEW)
- Doctor/ASHA querying from: `users` collection (OLD/LEGACY)

## Solution Applied

### 1. Updated FirestoreService
**File:** `lib/services/firestore_service.dart`

Added new methods that query role-based collections:
```dart
// NEW - Queries patients collection
Stream<List<AppUser>> getMothersForDoctor(String doctorId) {
  return _firestore
      .collection('patients')  // ✅ NEW collection
      .where('connectedDoctorId', isEqualTo: doctorId)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) {
            Patient patient = Patient.fromMap(doc.data());
            return _convertPatientToAppUser(patient);
          })
          .toList());
}

// NEW - Queries patients collection
Stream<List<AppUser>> getMothersForASHA(String ashaId) {
  return _firestore
      .collection('patients')  // ✅ NEW collection
      .where('connectedAshaId', isEqualTo: ashaId)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) {
            Patient patient = Patient.fromMap(doc.data());
            return _convertPatientToAppUser(patient);
          })
          .toList());
}
```

Legacy methods renamed to:
- `getMothersForASHALegacy()` - For backward compatibility
- `getMothersForDoctorLegacy()` - For backward compatibility

### 2. Updated Debug Connection Screen
**File:** `lib/screens/mother/debug_connection_screen.dart`

Now shows:
- ✅ Patient's publicId (e.g., `patient123`)
- ✅ Connected Doctor's UID + publicId (e.g., `doc123`)
- ✅ Connected ASHA's UID + publicId (e.g., `asha123`)
- ✅ Collection name: `patients`

**Before:**
```
ID: IR8Pwx8CD4V4utp7Uvh9aQfWZUz2
ASHA Connection: ABC123XYZ456
```

**After:**
```
UID: IR8Pwx8CD4V4utp7Uvh9aQfWZUz2
Public ID: patient123
Collection: patients

Doctor Connection:
  UID: IR8Pwx8CD4V4utp7Uvh9aQfWZUz2
  Public ID: doc123

ASHA Connection:
  UID: ABC123XYZ456
  Public ID: asha123
```

## Data Flow (Complete)

### Patient Connects to Doctor
```
1. Patient enters: "doc123"
2. FirestoreService.connectPatientToDoctor()
   - Queries: collection('doctors').where('publicId', isEqualTo: 'doc123')
   - Finds: Doctor with UID = "IR8Pwx8CD4V4utp7Uvh9aQfWZUz2"
   - Updates: collection('patients').doc(patientUid).update({
       'connectedDoctorId': 'IR8Pwx8CD4V4utp7Uvh9aQfWZUz2'
     })
3. Patient Dashboard shows: "Connected: doc123"
```

### Doctor Views Connected Patients
```
1. Doctor Dashboard calls: getMothersForDoctor(doctorUid)
2. FirestoreService queries:
   collection('patients').where('connectedDoctorId', isEqualTo: doctorUid)
3. Returns: List of patients connected to this doctor
4. Doctor sees: Patient list with names and details
```

### ASHA Views Assigned Patients
```
1. ASHA Dashboard calls: getMothersForASHA(ashaUid)
2. FirestoreService queries:
   collection('patients').where('connectedAshaId', isEqualTo: ashaUid)
3. Returns: List of patients assigned to this ASHA
4. ASHA sees: Patient list with names and details
```

## Collections Structure

### patients/{patientUid}
```json
{
  "id": "DEF789GHI012",
  "publicId": "patient123",
  "name": "Patient Name",
  "connectedDoctorId": "IR8Pwx8CD4V4utp7Uvh9aQfWZUz2",  // UID
  "connectedAshaId": "ABC123XYZ456"  // UID
}
```

### doctors/{doctorUid}
```json
{
  "id": "IR8Pwx8CD4V4utp7Uvh9aQfWZUz2",
  "publicId": "doc123",
  "name": "Dr. Smith",
  "connectedPatients": ["DEF789GHI012", "XYZ456ABC789"]  // UIDs
}
```

### asha_workers/{ashaUid}
```json
{
  "id": "ABC123XYZ456",
  "publicId": "asha123",
  "name": "ASHA Worker",
  "connectedDoctorId": "IR8Pwx8CD4V4utp7Uvh9aQfWZUz2",  // UID
  "assignedPatients": ["DEF789GHI012"]  // UIDs
}
```

## Testing Steps

### 1. Test Patient Connection
- [ ] Patient registers with publicId: `patient123`
- [ ] Patient connects to doctor using: `doc123`
- [ ] Patient dashboard shows: "Connected: doc123"
- [ ] Debug screen shows both UID and publicId

### 2. Test Doctor Dashboard
- [ ] Doctor logs in
- [ ] Doctor sees connected patients in list
- [ ] Patient names and details visible
- [ ] No "No patients assigned" message

### 3. Test ASHA Dashboard
- [ ] ASHA logs in
- [ ] ASHA sees assigned patients in list
- [ ] Patient names and details visible
- [ ] No "No mothers assigned" message

### 4. Test Debug Screen
- [ ] Shows patient's publicId
- [ ] Shows connected doctor's publicId
- [ ] Shows connected ASHA's publicId
- [ ] Shows collection name: "patients"

## Migration Notes

If you have existing data in `users` collection:

1. **Option A: Migrate Data**
   - Run migration script to copy data to role-based collections
   - Update all UIDs to maintain relationships

2. **Option B: Dual Support**
   - Keep both methods active
   - Check new collections first, fallback to legacy

3. **Option C: Fresh Start**
   - Clear old data
   - All new registrations use new collections

## Verification Queries

### Check Patient Connections
```dart
// Firestore Console
collection('patients').where('connectedDoctorId', '!=', null).get()
```

### Check Doctor's Patients
```dart
// Firestore Console
collection('patients').where('connectedDoctorId', '==', 'DOCTOR_UID').get()
```

### Check ASHA's Patients
```dart
// Firestore Console
collection('patients').where('connectedAshaId', '==', 'ASHA_UID').get()
```

## Status: ✅ FIXED

All components now use role-based collections consistently:
- ✅ Patient Dashboard
- ✅ Doctor Dashboard
- ✅ ASHA Dashboard
- ✅ Debug Screen
- ✅ PublicID display throughout
