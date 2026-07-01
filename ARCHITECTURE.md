# MaatriSure - Smart Maternal Monitoring App

## 🏗️ App Architecture

### Screen Hierarchy
```
MaatriSure App
├── Splash Screen
├── Authentication Flow
│   ├── Login Screen (Phone + OTP)
│   └── Registration Screen (Role-based)
├── Mother Flow
│   ├── Mother Dashboard
│   ├── Monitoring Screen
│   └── Emergency Screen
├── Nurse/ASHA Flow
│   ├── Nurse Dashboard
│   └── Mother Detail Screen
└── Doctor Flow
    ├── Doctor Dashboard
    └── Patient Detail Screen
```

### 📱 Screen Details

#### 1. Splash Screen
- **Purpose**: App initialization and auto-login check
- **Features**: 
  - MaatriSure logo with tagline
  - Auto-redirect based on authentication status
  - Role-based navigation

#### 2. Login Screen
- **Purpose**: Firebase phone authentication
- **Features**:
  - Phone number input (+91 prefix)
  - OTP verification
  - Auto-redirect to registration for new users
  - Role-based dashboard redirect for existing users

#### 3. Registration Screen
- **Purpose**: New user onboarding
- **Features**:
  - Name input
  - Role selection (Mother/Nurse/Doctor)
  - Mother-specific fields: age, pregnancy week, village, ASHA ID
  - Firebase user creation

#### 4. Mother Dashboard
- **Purpose**: Health monitoring overview for pregnant mothers
- **Features**:
  - Profile display with pregnancy info
  - Current health status indicator
  - Real-time health metrics grid
  - Start monitoring button
  - Emergency alert button

#### 5. Monitoring Screen
- **Purpose**: Real-time health data collection
- **Features**:
  - Simulated sensor data (for demo)
  - Live metrics display
  - Risk level calculation
  - Auto-save to Firebase every 5 seconds
  - Color-coded risk indicators

#### 6. Emergency Screen
- **Purpose**: Emergency alert system
- **Features**:
  - One-tap emergency alert
  - Quick contact cards (ASHA, Ambulance, Doctor)
  - Call and SMS functionality
  - Emergency instructions
  - Firebase alert creation

#### 7. Nurse Dashboard
- **Purpose**: Monitor assigned mothers
- **Features**:
  - Summary statistics
  - Assigned mothers list
  - Risk status indicators
  - Real-time data updates
  - Navigation to mother details

#### 8. Mother Detail Screen (Nurse View)
- **Purpose**: Detailed patient monitoring for nurses
- **Features**:
  - Patient profile information
  - Latest health readings
  - Trend charts (Fetal Heart Rate)
  - Historical data
  - Escalate to doctor functionality

#### 9. Doctor Dashboard
- **Purpose**: High-risk patient management
- **Features**:
  - Summary statistics
  - High-risk patients list
  - AI-generated risk assessments
  - Patient detail navigation
  - Referral system

#### 10. Patient Detail Screen (Doctor View)
- **Purpose**: Comprehensive medical assessment
- **Features**:
  - Complete patient profile
  - AI clinical assessment
  - Current vitals with normal ranges
  - Multi-parameter trend charts
  - Medical advice provision

## 🔥 Firebase Backend Structure

### Firestore Collections

#### 1. `users` Collection
```json
{
  "id": "user_uid",
  "name": "Patient Name",
  "phone": "+919876543210",
  "role": "mother|nurse|doctor",
  "village": "Village Name",
  "ashaId": "asha_worker_id",
  "pregnancyWeek": 32,
  "age": 25,
  "createdAt": "2024-01-15T10:30:00Z"
}
```

#### 2. `monitoring_data` Collection
```json
{
  "id": "monitoring_id",
  "motherId": "mother_user_id",
  "fetalHeartRate": 145.5,
  "fetalMovement": 8,
  "maternalPulse": 78.0,
  "systolicBP": 125.0,
  "diastolicBP": 82.0,
  "contractions": 2,
  "riskLevel": "low|medium|high",
  "timestamp": "2024-01-15T14:25:00Z"
}
```

#### 3. `emergency_alerts` Collection
```json
{
  "motherId": "mother_user_id",
  "message": "Emergency alert description",
  "timestamp": "server_timestamp",
  "resolved": false
}
```

### Firebase Security Rules
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Monitoring data - mothers can write, nurses/doctors can read
    match /monitoring_data/{docId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
        resource.data.motherId == request.auth.uid;
    }
    
    // Emergency alerts - authenticated users can create
    match /emergency_alerts/{docId} {
      allow read, create: if request.auth != null;
    }
  }
}
```

## 🚀 Navigation Logic

### Role-Based Routing
```dart
void navigateBasedOnRole(UserRole role) {
  switch (role) {
    case UserRole.mother:
      Navigator.pushReplacement(context, 
        MaterialPageRoute(builder: (_) => MotherDashboard()));
      break;
    case UserRole.nurse:
      Navigator.pushReplacement(context, 
        MaterialPageRoute(builder: (_) => NurseDashboard()));
      break;
    case UserRole.doctor:
      Navigator.pushReplacement(context, 
        MaterialPageRoute(builder: (_) => DoctorDashboard()));
      break;
  }
}
```

### Authentication Flow
1. **Splash Screen** → Check auth status
2. **Authenticated** → Load user data → Role-based redirect
3. **Not Authenticated** → Login Screen
4. **New User** → Registration Screen → Role-based redirect

## 🎯 Key Features for Hackathon Demo

### 1. Real-time Monitoring
- Simulated sensor data with realistic variations
- Color-coded risk indicators
- Automatic data saving every 5 seconds

### 2. Risk Assessment Algorithm
```dart
RiskLevel calculateRisk() {
  if (fetalHeartRate < 110 || fetalHeartRate > 160 ||
      systolicBP > 140 || diastolicBP > 90 ||
      contractions > 5) {
    return RiskLevel.high;
  } else if (fetalHeartRate < 120 || fetalHeartRate > 150 ||
             systolicBP > 130 || diastolicBP > 85) {
    return RiskLevel.medium;
  }
  return RiskLevel.low;
}
```

### 3. Emergency System
- One-tap emergency alerts
- Automatic SMS/Call integration
- Real-time notifications to healthcare providers

### 4. AI-Powered Insights
- Automated risk assessments
- Clinical recommendations
- Trend analysis

### 5. Offline-First Design
- Local data caching
- Sync when connectivity restored
- Works in low-resource settings

## 📊 Demo Data Flow

### Mother Journey
1. **Registration** → Profile setup with pregnancy details
2. **Dashboard** → View current health status
3. **Monitoring** → Start real-time data collection
4. **Emergency** → Trigger alerts if needed

### Nurse Journey
1. **Dashboard** → View assigned mothers
2. **Patient Details** → Monitor individual cases
3. **Escalation** → Refer high-risk cases to doctors

### Doctor Journey
1. **Dashboard** → Review high-risk patients
2. **Assessment** → AI-powered clinical insights
3. **Advice** → Provide medical recommendations
4. **Referral** → Hospital admission if needed

## 🛠️ Technical Implementation

### Dependencies
```yaml
dependencies:
  firebase_core: ^2.30.0
  firebase_auth: ^4.17.0
  cloud_firestore: ^4.15.0
  firebase_messaging: ^14.7.0
  provider: ^6.1.2
  google_fonts: ^6.1.0
  url_launcher: ^6.2.5
  fl_chart: ^0.66.2
  shared_preferences: ^2.2.2
```

### State Management
- Provider pattern for user authentication
- StreamBuilder for real-time data updates
- Local state management for UI interactions

### Data Persistence
- Firebase Firestore for cloud storage
- SharedPreferences for local settings
- Offline caching with Firestore

## 🎨 UI/UX Design Principles

### Color Scheme
- **Primary**: Teal (#00695C) - Trust and healthcare
- **Secondary**: Light Teal (#4DB6AC) - Calming
- **Accent**: Orange (#FF7043) - Attention/alerts
- **Risk Colors**: Green/Yellow/Red for status indicators

### Typography
- Roboto font family
- Clear hierarchy with appropriate font sizes
- High contrast for accessibility

### Layout
- Card-based design for information grouping
- Grid layouts for metrics display
- Consistent spacing and padding
- Mobile-first responsive design

## 🚨 System Constraints & Solutions

### Low-Resource Settings
- **Challenge**: Poor internet connectivity
- **Solution**: Offline-first architecture with sync

### Rural Healthcare Access
- **Challenge**: Limited healthcare workers
- **Solution**: Remote monitoring and telemedicine

### Technology Literacy
- **Challenge**: Low smartphone usage
- **Solution**: Simple, intuitive UI with minimal steps

### Emergency Response
- **Challenge**: Delayed emergency care
- **Solution**: Automated alerts and direct communication

## 📈 Scalability Considerations

### Database Optimization
- Indexed queries for performance
- Data pagination for large datasets
- Efficient real-time listeners

### User Management
- Role-based access control
- Scalable authentication system
- Multi-tenant architecture support

### Monitoring Infrastructure
- Cloud Functions for automated processing
- Push notifications for alerts
- Analytics for usage tracking

## 🎯 Hackathon Presentation Flow

1. **Problem Statement** (2 min)
   - Maternal mortality statistics
   - Rural healthcare challenges

2. **Solution Overview** (3 min)
   - Smart monitoring belt integration
   - Role-based mobile app
   - Real-time health tracking

3. **Live Demo** (8 min)
   - Mother registration and monitoring
   - Nurse dashboard and escalation
   - Doctor assessment and advice
   - Emergency alert system

4. **Technical Architecture** (2 min)
   - Firebase backend
   - Real-time data flow
   - Offline capabilities

5. **Impact & Scalability** (2 min)
   - Rural deployment potential
   - Cost-effectiveness
   - Integration with existing systems

6. **Q&A** (3 min)
   - Technical questions
   - Implementation challenges
   - Future roadmap

## 🔧 Setup Instructions

1. **Firebase Setup**
   ```bash
   # Install Firebase CLI
   npm install -g firebase-tools
   
   # Login and initialize
   firebase login
   firebase init firestore
   ```

2. **Flutter Dependencies**
   ```bash
   flutter pub get
   ```

3. **Run Application**
   ```bash
   flutter run
   ```

4. **Demo Data**
   - Create test users for each role
   - Generate sample monitoring data
   - Set up emergency contacts

This comprehensive architecture ensures a robust, scalable, and user-friendly maternal monitoring system suitable for rural healthcare settings while providing powerful tools for healthcare providers to deliver better care.