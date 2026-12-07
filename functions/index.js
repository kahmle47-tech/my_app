const { initializeApp } = require("firebase-admin/app");
const { getMessaging } = require("firebase-admin/messaging");
const {
  onDocumentCreated,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");

initializeApp();

const adminEmail = "kahmle47@gmail.com";

exports.broadcastStoreNotification = onDocumentCreated(
  "notifications/{notificationId}",
  async (event) => {
    const notification = event.data?.data();
    if (!notification || notification.senderEmail !== adminEmail) {
      return;
    }

    const title = String(notification.title ?? "").trim();
    const body = String(notification.body ?? "").trim();
    if (!title || !body) {
      throw new Error("Store notifications require a title and body.");
    }

    try {
      await getMessaging().send({
        topic: "customers",
        notification: { title, body },
        data: { notificationId: event.params.notificationId },
      });
      await event.data.ref.update({
        deliveryStatus: "sent",
        sentAt: new Date(),
      });
    } catch (error) {
      await event.data.ref.update({ deliveryStatus: "failed" });
      throw error;
    }
  },
);

exports.broadcastAppUpdate = onDocumentWritten(
  "app_config/release",
  async (event) => {
    const previousRelease = event.data?.before.data();
    const release = event.data?.after.data();
    if (!release || release.updatedBy !== adminEmail) {
      return;
    }

    const versionChanged =
      previousRelease?.latestVersion !== release.latestVersion ||
      previousRelease?.minimumVersion !== release.minimumVersion;
    if (!versionChanged) {
      return;
    }

    await getMessaging().send({
      topic: "customers",
      notification: {
        title: "تحديث جديد متوفر",
        body: `حدّث تطبيق حسين رعد براند إلى الإصدار ${release.latestVersion}.`,
      },
      data: {
        type: "app_update",
        latestVersion: String(release.latestVersion),
        minimumVersion: String(release.minimumVersion),
        downloadUrl: String(release.downloadUrl),
        releaseNotes: String(release.releaseNotes ?? ""),
      },
    });
  },
);
