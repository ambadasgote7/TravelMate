const functions = require('firebase-functions');
const sgMail = require('@sendgrid/mail');

// Initialize SendGrid with your API key
sgMail.setApiKey(functions.config().sendgrid.key);

exports.sendGuideEmail = functions.https.onCall(async (data, context) => {
  // Verify admin user
  if (!context.auth || !context.auth.token.admin) {
    throw new functions.https.HttpsError(
      'permission-denied',
      'Only admins can send guide emails'
    );
  }

  const { email, type, fullName, hourlyRate, minHours } = data;

  if (!email || !type || !fullName) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Missing required fields'
    );
  }

  try {
    let subject, html;
    
    if (type === 'approval') {
      subject = `Your Guide Application Has Been Approved`;
      html = `
        <h2>Congratulations, ${fullName}!</h2>
        <p>Your guide application has been approved.</p>
        <p>Your pricing details:</p>
        <ul>
          <li>Hourly Rate: ₹${hourlyRate || 500}</li>
          <li>Minimum Hours: ${minHours || 1}</li>
        </ul>
        <p>You can now log in to your account and start accepting bookings.</p>
        <p>Best regards,<br>The Travel Team</p>
      `;
    } else {
      subject = `Your Guide Application Status`;
      html = `
        <h2>Dear ${fullName},</h2>
        <p>We regret to inform you that your guide application has not been approved at this time.</p>
        <p>Thank you for your interest in our platform.</p>
        <p>Best regards,<br>The Travel Team</p>
      `;
    }

    const msg = {
      to: email,
      from: 'no-reply@yourdomain.com', // Use a verified SendGrid sender
      subject: subject,
      html: html,
    };

    await sgMail.send(msg);
    
    return { 
      success: true,
      message: 'Email sent successfully'
    };
  } catch (error) {
    console.error('SendGrid error:', error);
    if (error.response) {
      console.error(error.response.body);
    }
    throw new functions.https.HttpsError(
      'internal',
      'Failed to send email',
      error.message
    );
  }
});