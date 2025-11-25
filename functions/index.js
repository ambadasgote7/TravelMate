const functions = require("firebase-functions");
const admin = require("firebase-admin");
const sgMail = require("@sendgrid/mail");

// Initialize Firebase Admin
admin.initializeApp();

// Set SendGrid API key from Firebase config
sgMail.setApiKey(functions.config().sendgrid.key);

exports.sendGuideEmail = functions.https.onRequest(async (req, res) => {
    const data = req.body;
    const context = {auth: req.auth}; // Mock context
  // Verify admin user
  if (!context.auth || !context.auth.token.admin) {
    throw new functions.https.HttpsError(
      "permission-denied",
      "Only admins can send guide emails"
    );
  }

  const {email, fullName, isApproved, hourlyRate, minHours} = data;

  if (!email || !fullName || typeof isApproved === "undefined") {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Missing required fields: email, fullName, or isApproved"
    );
  }

  // Email templates
  const approvalEmail = {
    subject: `🎉 Congratulations ${fullName}! Your Guide Application Was Approved`,
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <h2 style="color: #4CAF50;">Welcome Aboard, ${fullName}!</h2>
        <p>We're excited to inform you that your guide application has been approved!</p>
        
        <div style="background: #f5f5f5; padding: 15px; border-radius: 5px; margin: 20px 0;">
          <h3 style="margin-top: 0;">Your Pricing Details:</h3>
          <ul style="padding-left: 20px;">
            <li><strong>Hourly Rate:</strong> ₹${hourlyRate || "500"}</li>
            <li><strong>Minimum Hours:</strong> ${minHours || "1"}</li>
          </ul>
        </div>
        
        <p>You can now log in to your account and start accepting bookings from travelers.</p>
        <p>If you have any questions, please contact our support team.</p>
        
        <p style="margin-top: 30px;">Happy Guiding!</p>
        <p><strong>The Travel Team</strong></p>
      </div>
    `,
  };

  const rejectionEmail = {
    subject: "Your Guide Application Status",
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <h2 style="color: #333;">Dear ${fullName},</h2>
        <p>Thank you for taking the time to apply as a guide with us.</p>
        <p>After careful consideration, we regret to inform you that your application hasn't been approved at this time.</p>
        
        <div style="background: #f5f5f5; padding: 15px; border-radius: 5px; margin: 20px 0;">
          <p>This decision doesn't reflect on your abilities, but rather our current needs and capacity.</p>
          <p>We encourage you to apply again in the future as our platform grows.</p>
        </div>
        
        <p>Thank you for your understanding.</p>
        <p style="margin-top: 30px;">Best regards,</p>
        <p><strong>The Travel Team</strong></p>
      </div>
    `,
  };

  try {
    const emailTemplate = isApproved ? approvalEmail : rejectionEmail;
    const msg = {
      to: email,
      from: {
        email: "no-reply@yourdomain.com",
        name: "Travel Guide Team",
      },
      subject: emailTemplate.subject,
      html: emailTemplate.html,
      trackingSettings: {
        clickTracking: {enable: false},
        openTracking: {enable: false},
      },
    };

    await sgMail.send(msg);
    return {
      success: true,
      message: `${isApproved ? "Approval" : "Rejection"} email sent to ${email}`,
    };
  } catch (error) {
    console.error("SendGrid Error:", error);
    if (error.response) {
      console.error("Error details:", error.response.body);
    }
    throw new functions.https.HttpsError(
      "internal",
      "Failed to send email",
      {
        message: error.message,
        details: error.response?.body || null,
      }
    );
  }
});
