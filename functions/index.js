const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { logger } = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();

/** Sends only to tokens belonging to the intended signed-in account. */
async function sendAppointmentNotification({ userId, role, appointmentId, title, body }) {
  const user = await db.collection("users").doc(userId).get();
  const tokens = Array.isArray(user.get("fcmTokens"))
    ? user.get("fcmTokens").filter((token) => typeof token === "string" && token.length > 0)
    : [];

  if (tokens.length === 0) {
    logger.info("No FCM tokens registered for appointment recipient", { userId, appointmentId });
    return;
  }

  const response = await admin.messaging().sendEachForMulticast({
    tokens: tokens.slice(0, 500),
    notification: { title, body },
    data: {
      type: "appointment",
      appointmentId,
      recipientRole: role,
    },
    android: {
      priority: "high",
      notification: {
        channelId: "appointment_updates",
      },
    },
  });

  const invalidTokens = [];
  response.responses.forEach((result, index) => {
    const code = result.error && result.error.code;
    if (code === "messaging/registration-token-not-registered" ||
        code === "messaging/invalid-registration-token") {
      invalidTokens.push(tokens[index]);
    }
  });

  if (invalidTokens.length > 0) {
    await user.ref.update({
      fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
    });
  }

  logger.info("Appointment notification sent", {
    appointmentId,
    userId,
    successCount: response.successCount,
    failureCount: response.failureCount,
  });
}

exports.notifyDoctorOfNewAppointment = onDocumentCreated(
  "appointments/{appointmentId}",
  async (event) => {
    const appointment = event.data.data();
    await sendAppointmentNotification({
      userId: appointment.doctorId,
      role: "doctor",
      appointmentId: event.params.appointmentId,
      title: "New appointment request",
      body: `${appointment.patientName || "A patient"} requested an appointment.`,
    });
  },
);

exports.notifyPatientOfAppointmentDecision = onDocumentUpdated(
  "appointments/{appointmentId}",
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();
    if (before.status === after.status) return;

    if (after.status === "accepted") {
      await sendAppointmentNotification({
        userId: after.patientId,
        role: "patient",
        appointmentId: event.params.appointmentId,
        title: "Appointment accepted",
        body: `${after.doctorName || "Your doctor"} accepted your appointment.`,
      });
    } else if (after.status === "rejected") {
      await sendAppointmentNotification({
        userId: after.patientId,
        role: "patient",
        appointmentId: event.params.appointmentId,
        title: "Appointment rejected",
        body: `${after.doctorName || "Your doctor"} rejected your appointment request.`,
      });
    }
  },
);
