# Emergency Alert Troubleshooting Guide

## Issue: Emergency alerts not showing on doctor dashboard

### Root Cause
Emergency alerts ARE implemented correctly in the doctor dashboard. The issue is that **the patient must be connected to the doctor** for the alert to appear.

### How Emergency Alerts Work

1. **Patient triggers emergency** (emergency_screen.dart):
   - Creates document in `emergency_alerts` collection
   - Fields: `motherId`, `message`, `timestamp`, `resolved: false`

2. **Doctor dashboard listens** (doctor_dashboard.dart line 476):
   ```dart
   StreamBuilder<QuerySnapshot>(
     stream: FirebaseFirestore.instance
         .collection('emergency_alerts')
         .where('motherId', isEqualTo: patient.id)
         .where('resolved', isEqualTo: false)
         .snapshots(),
   ```

3. **Alert displays**:
   - Red emergency icon on avatar
   - Red "EMERGENCY" badge with resolve button
   - Only shows for patients in doctor's patient list

### Why Alert Might Not Show

**The patient must be connected to the doctor first!**

#### Check Connection:
1. Patient opens app → Settings/Profile
2. Patient enters doctor's publicId (e.g., "doc123")
3. System stores doctor's UID in patient's `connectedDoctorId` field
4. Doctor dashboard queries: `patients.where('connectedDoctorId', '==', doctorUid)`

#### Verify in Firebase Console:
1. Go to Firestore → `patients` collection
2. Find patient document
3. Check if `connectedDoctorId` field exists and matches doctor's UID
4. If missing → patient hasn't connected to doctor yet

### Testing Steps

1. **Connect patient to doctor**:
   - Login as patient
   - Go to patient dashboard
   - Enter doctor's publicId in connection field
   - Verify connection success message

2. **Trigger emergency**:
   - Go to Emergency tab
   - Press "EMERGENCY ALERT" button
   - Verify confirmation message

3. **Check doctor dashboard**:
   - Login as doctor
   - Patient should appear in "My Patients" list
   - Red emergency icon should show on patient card
   - Red "EMERGENCY" badge should appear

4. **Resolve emergency**:
   - Click checkmark icon in emergency badge
   - Alert should disappear

### Code Verification

Emergency alert code is ALREADY in doctor_dashboard.dart:
- Line 476: StreamBuilder for emergency_alerts
- Line 485: hasEmergency boolean
- Line 497: Stack with emergency icon
- Line 520: Emergency badge with resolve button

### Solution

**No code changes needed!** The system works correctly. Just ensure:
1. Patient connects to doctor using publicId
2. Patient triggers emergency
3. Doctor refreshes dashboard (or it auto-updates via StreamBuilder)
