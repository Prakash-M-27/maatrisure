# Health Measurement Integration

## Setup Instructions

### 1. Deploy Firebase Cloud Function

```bash
cd firebase_functions
npm install
firebase deploy --only functions
```

After deployment, you'll get a function URL like:
`https://us-central1-YOUR-PROJECT-ID.cloudfunctions.net/saveHealthMeasurement`

### 2. Update Netlify Website

Add this JavaScript code to your Netlify website (https://maatrisure.netlify.app/):

```javascript
// Get motherId from URL parameter or localStorage
const urlParams = new URLSearchParams(window.location.search);
const motherId = urlParams.get('motherId') || localStorage.getItem('motherId');

// Save motherId for future use
if (motherId) {
  localStorage.setItem('motherId', motherId);
}

// Function to send health measurements to Firebase
async function saveHealthMeasurement(data) {
  const payload = {
    motherId: motherId,
    fetalHeartRate: data.fetalHeartRate,
    fetalMovement: data.fetalMovement,
    maternalPulse: data.maternalPulse,
    systolicBP: data.systolicBP,
    diastolicBP: data.diastolicBP,
    contractions: data.contractions
  };

  try {
    const response = await fetch('YOUR_CLOUD_FUNCTION_URL', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(payload)
    });

    const result = await response.json();
    
    if (result.success) {
      alert('Health data saved successfully! Risk Level: ' + result.riskLevel);
    } else {
      alert('Failed to save health data');
    }
  } catch (error) {
    console.error('Error:', error);
    alert('Error saving health data');
  }
}

// Call this function when user submits measurements
// Example:
// saveHealthMeasurement({
//   fetalHeartRate: 140,
//   fetalMovement: 10,
//   maternalPulse: 80,
//   systolicBP: 120,
//   diastolicBP: 80,
//   contractions: 2
// });
```

### 3. Update Flutter App WebView Screen

The webview_screen.dart will pass the motherId as URL parameter:

```dart
final Uri url = Uri.parse('https://maatrisure.netlify.app/?motherId=${user.uid}');
```

### 4. Data Flow

1. Mother opens "Start Monitoring" in Flutter app
2. WebView opens with motherId in URL
3. Netlify website captures measurements
4. Website sends data to Firebase Cloud Function
5. Cloud Function saves to Firestore
6. ASHA worker and Doctor dashboards automatically show new data (already implemented via streams)

## Testing

Test the endpoint with curl:

```bash
curl -X POST YOUR_CLOUD_FUNCTION_URL \
  -H "Content-Type: application/json" \
  -d '{
    "motherId": "test123",
    "fetalHeartRate": 140,
    "fetalMovement": 10,
    "maternalPulse": 80,
    "systolicBP": 120,
    "diastolicBP": 80,
    "contractions": 2
  }'
```
