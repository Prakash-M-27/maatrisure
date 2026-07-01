const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

// Endpoint to receive health measurements from Netlify website
exports.saveHealthMeasurement = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'POST, OPTIONS');
  res.set('Access-Control-Allow-Headers', 'Content-Type');

  if (req.method === 'OPTIONS') {
    res.status(204).send('');
    return;
  }

  if (req.method !== 'POST') {
    res.status(405).send('Method Not Allowed');
    return;
  }

  try {
    const {
      motherId,
      fetalHeartRate,
      fetalMovement,
      maternalPulse,
      systolicBP,
      diastolicBP,
      contractions
    } = req.body;

    if (!motherId) {
      res.status(400).send('motherId is required');
      return;
    }

    let riskScore = 0;
    if (fetalHeartRate < 110 || fetalHeartRate > 160) riskScore += 2;
    else if (fetalHeartRate < 120 || fetalHeartRate > 150) riskScore += 1;
    
    if (systolicBP > 140 || diastolicBP > 90) riskScore += 2;
    else if (systolicBP > 130 || diastolicBP > 85) riskScore += 1;
    
    if (contractions > 5) riskScore += 2;
    else if (contractions > 3) riskScore += 1;

    const riskLevel = riskScore >= 4 ? 'high' : riskScore >= 2 ? 'medium' : 'low';

    const docRef = await admin.firestore().collection('monitoring_data').add({
      id: '',
      motherId,
      fetalHeartRate: parseFloat(fetalHeartRate) || 0,
      fetalMovement: parseInt(fetalMovement) || 0,
      maternalPulse: parseFloat(maternalPulse) || 0,
      systolicBP: parseFloat(systolicBP) || 0,
      diastolicBP: parseFloat(diastolicBP) || 0,
      contractions: parseInt(contractions) || 0,
      riskLevel,
      timestamp: new Date().toISOString()
    });

    await docRef.update({ id: docRef.id });

    res.status(200).json({
      success: true,
      message: 'Health measurement saved successfully',
      riskLevel,
      documentId: docRef.id
    });
  } catch (error) {
    console.error('Error saving health measurement:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to save health measurement',
      error: error.message
    });
  }
});
