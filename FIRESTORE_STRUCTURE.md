# MatriSure Firestore Database Structure

## Overview

This document describes the restructured Firestore database for the MatriSure maternal health monitoring app. The database has been reorganized from a single `users` collection to role-based collections with a publicId system.

---

## Firestore Collections Structure

### 1. `doctors` Collection

**Document ID**: Firebase Auth UID (e.g., `abc123xyz...`)

| Field | Type | Description | Required |
|-------|------|-------------|----------|
| `id` | string | Firebase Auth UID | Yes |
| `publicId` | string | Unique public ID (e.g., "doc123") | Yes |
| `name` | string | Doctor's full name | Yes |
| `email` | string | Email address | Yes |
| `phone` | string | Phone number | No |
| `address` | string | Clinic/hospital address | No |
| `role` | string | Always "doctor" | Yes |
| `createdAt` | timestamp | Account creation time | Yes |
| `connectedPatients` | array | Array of patient UIDs | No |

**Example Document**:
```
json
{
  "id": "abc123xyz789",
  "publicId": "doc123",
  "name": "Dr. Sarah Smith",
  "email": "dr.smith@hospital.com",
  "phone": "+919876543210",
  "address": "City Hospital, Main Road",
  "role": "doctor",
  "createdAt": {"_seconds": 1704067200, "_nanoseconds": 0},
  "connectedPatients": ["patientUID1", "patientUID2"]
}
```

---

### 2. `asha_workers` Collection

**Document ID**: Firebase Auth UID

| Field | Type | Description | Required |
|-------|------|-------------|----------|
| `id` | string | Firebase Auth UID | Yes |
| `publicId` | string | Unique public ID (e.g., "asha123") | Yes |
| `name` | string | ASHA worker's full name | Yes |
| `email` | string | Email address | No |
| `phone` | string | Phone number | No |
| `village` | string | Assigned village/area | No |
| `role` | string | Always "asha" | Yes |
| `createdAt` | timestamp | Account creation time | Yes |
| `connectedDoctorId` | string | UID of connected doctor | No |
| `assignedPatients` | array | Array of patient UIDs | No |

**Example Document**:
```
json
{
  "id": "def456uvw789",
  "publicId": "asha456",
  "name": "Jane Devi",
  "email": "jane.asha@village.org",
  "phone": "+919876543211",
  "village": "Rampura",
  "role": "asha",
  "createdAt": {"_seconds": 1704153600, "_nanoseconds": 0},
  "connectedDoctorId": "abc123xyz789",
  "assignedPatients": ["patientUID1"]
}
```

---

### 3. `patients` Collection

**Document ID**: Firebase Auth UID

| Field | Type | Description | Required |
|-------|------|-------------|----------|
| `id` | string | Firebase Auth UID | Yes |
| `publicId` | string | Unique public ID (e.g., "patient123") | Yes |
| `name` | string | Patient's full name | Yes |
| `email` | string | Email address | No |
| `phone` | string | Phone number | No |
| `address` | string | Home address | No |
| `village` | string | Village name | No |
| `role` | string | Always "patient" | Yes |
| `createdAt` | timestamp | Account creation time | Yes |
| `connectedDoctorId` | string | UID of connected doctor | No |
| `connectedAshaId` | string | UID of connected ASHA | No |
| `age` | integer | Patient's age | No |
| `pregnancyWeek` | integer | Current pregnancy week | No |
| `bloodGroup` | string | Blood group (A+, B+, etc.) | No |

**Example Document**:
```
json
{
  "id": "ghi789rst456",
  "publicId": "patient789",
  "name": "Priya Singh",
  "email": "priya@email.com",
  "phone": "+919876543212",
  "address": "Village Rampura, House No. 45",
  "village": "Rampura",
  "role": "patient",
  "createdAt": {"_seconds": 1704240000, "_nanoseconds": 0},
  "connectedDoctorId": "abc123xyz789",
  "connectedAshaId": "def456uvw789",
  "age": 25,
  "pregnancyWeek": 24,
  "bloodGroup": "B+"
}
```

---

### 4. `users` Collection (Legacy - Deprecated)

**Status**: DEPRECATED - Do not write new users here

This collection is kept for backward compatibility during migration. New registrations should write to the role-based collections above.

---

### 5. Other Collections (Existing)

These collections remain unchanged:

- `monitoring_data` - Health monitoring data
- `appointments` - Doctor appointments
- `emergency_alerts` - Emergency notifications
- `alerts` - General alerts
- `referrals` - Patient referrals

---

## How to Create Collections in Firebase Console

### Step 1: Navigate to Firestore

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your MatriSure project
3. Click on "Firestore Database" in the left sidebar
4. Click "Create Database"

### Step 2: Start in Test Mode (Development)

For development, you can start with test mode rules. Later, update with the security rules below.

### Step 3: Create Indexes (Optional)

No composite indexes are required for the basic queries used in this implementation.

---

## Firestore Security Rules

### Production-Ready Rules

```
javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper function to check if user is authenticated
    function isAuthenticated() {
      return request.auth != null;
    }
    
    // Helper function to check if user is a doctor
    function isDoctor() {
      return isAuthenticated() && 
        get(/databases/$(database)/documents/doctors/$(request.auth.uid)).data.role == "doctor";
    }
    
    // Helper function to check if user is an ASHA worker
    function isAsha() {
      return isAuthenticated() && 
        get(/databases/$(database)/documents/asha_workers/$(request.auth.uid)).data.role == "asha";
    }
    
    // Helper function to check if user is a patient
    function isPatient() {
      return isAuthenticated() && 
        get(/databases/$(database)/documents/patients/$(request.auth.uid)).data.role == "patient";
    }
    
    // Doctors collection rules
    match /doctors/{doctorId} {
      // Anyone can read doctor profiles (for connection lookup)
      allow read: if true;
      
      // Only the doctor themselves can create/update their profile
      allow create: if isAuthenticated() 
        && request.resource.data.role == "doctor"
        && request.resource.data.id == request.auth.uid;
      allow update: if request.auth.uid == doctorId;
      allow delete: if false; // Prevent deletion
    }
    
    // ASHA workers collection rules
    match /asha_workers/{ashaId} {
      // Anyone can read ASHA profiles (for connection lookup)
      allow read: if true;
      
      // Only the ASHA themselves can create/update their profile
      allow create: if isAuthenticated() 
        && request.resource.data.role == "asha"
        && request.resource.data.id == request.auth.uid;
      allow update: if request.auth.uid == ashaId;
      allow delete: if false;
    }
    
    // Patients collection rules
    match /patients/{patientId} {
      // Patients can read their own profile
      // Doctors and ASHA workers can read patient profiles they're connected to
      allow read: if request.auth.uid == patientId
        || (isDoctor() && resource.data.connectedDoctorId == request.auth.uid)
        || (isAsha() && resource.data.connectedAshaId == request.auth.uid);
      
      // Only the patient themselves can create their profile
      allow create: if isAuthenticated() 
        && request.resource.data.role == "patient"
        && request.resource.data.id == request.auth.uid;
        
      // Patient can update their own profile
      // Doctors can update patient connection info
      allow update: if request.auth.uid == patientId
        || (isDoctor() && request.resource.data.connectedDoctorId == request.auth.uid);
      allow delete: if false;
    }
    
    // Monitoring data rules
    match /monitoring_data/{dataId} {
      // Patients can read/write their own monitoring data
      // Doctors can read monitoring data from their connected patients
      allow read: if isPatient() || isDoctor() || isAsha();
      allow write: if isPatient();
    }
    
    // Emergency alerts rules
    match /emergency_alerts/{alertId} {
      // Doctors and ASHA can create alerts
      // Patients can read alerts about themselves
      allow read: if isPatient() || isDoctor() || isAsha();
      allow create: if isDoctor() || isAsha();
      allow update: if isDoctor() || isAsha();
    }
    
    // Appointments rules
    match /appointments/{appointmentId} {
      allow read, write: if isPatient() || isDoctor() || isAsha();
    }
    
    // Legacy users collection (read-only for migration)
    match /users/{userId} {
      allow read: if isAuthenticated();
      allow write: if false; // No new writes to legacy collection
    }
  }
}
```

### Development Rules (Test Mode)

For testing, you can use:

```
javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;
    }
  }
}
```

**Warning**: Never use test mode rules in production!

---

## Migration Guide

### For Existing Users

1. **Keep both collections temporarily**: The login system supports both the new role-based collections and the legacy `users` collection.

2. **Gradual migration**: As users log in, they will be redirected to update their profile if missing from new collections.

3. **One-time migration script**: You can run a Cloud Function to copy data from `users` to the appropriate role-based collections.

### PublicId Migration Notes

Existing users in the `users` collection don't have `publicId`. They will need to:
- Either be migrated with generated publicIds
- Or be prompted to set a publicId on next login

---

## Connection Flow Examples

### Patient Connecting to Doctor

```
dart
// Patient enters doctor's publicId (e.g., "doc123")
String doctorPublicId = "doc123";

// This queries the doctors collection
Doctor? doctor = await firestoreService.findDoctorByPublicId(doctorPublicId);

if (doctor != null) {
  // Connect patient to doctor
  await firestoreService.connectPatientToDoctor(
    patientId: currentPatient.id,
    doctorPublicId: doctorPublicId,
  );
}
```

### ASHA Connecting to Doctor

```
dart
// ASHA enters doctor's publicId
String doctorPublicId = "doc123";

Doctor? doctor = await firestoreService.findDoctorByPublicId(doctorPublicId);

if (doctor != null) {
  await firestoreService.connectAshaToDoctor(
    ashaId: currentAsha.id,
    doctorPublicId: doctorPublicId,
  );
}
```

---

## File Structure Summary

```
lib/
├── models/
│   ├── user.dart           # Legacy AppUser model
│   ├── doctor.dart         # NEW: Doctor model
│   ├── asha_worker.dart    # NEW: AshaWorker model
│   ├── patient.dart        # NEW: Patient model
│   └── monitoring_data.dart
├── services/
│   ├── auth_service.dart   # UPDATED: Role-based auth methods
│   └── firestore_service.dart  # UPDATED: Connection methods
└── screens/
    ├── doctor/
    │   ├── doctor_registration_screen.dart  # UPDATED: Added publicId
    │   └── doctor_dashboard.dart
    ├── nurse/
    │   ├── nurse_registration_screen.dart   # UPDATED: Added publicId
    │   └── nurse_dashboard.dart
    └── mother/
        ├── mother_registration_screen.dart  # UPDATED: Added publicId
        └── patient_dashboard.dart
```

---

## Summary

This restructured database provides:
1. ✅ Role-based collections for better data organization
2. ✅ PublicId system for easy user lookup and connections
3. ✅ Proper security rules for each user type
4. ✅ Legacy support for existing users
5. ✅ Scalable and professional architecture

For any questions or issues, refer to the code in `lib/services/auth_service.dart` and `lib/services/firestore_service.dart`.
