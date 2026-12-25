"""Generate CareAlert_Assignment3.pdf from the built project, tests, and screenshots."""

from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY, TA_LEFT
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import cm, mm
from reportlab.platypus import (
    Image,
    PageBreak,
    Paragraph,
    Preformatted,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)
from PIL import Image as PILImage
from reportlab.pdfgen import canvas as pdfcanvas

ROOT = Path(__file__).resolve().parents[1]
SHOTS = ROOT / "screenshots"
OUT = ROOT / "CareAlert_Assignment3.pdf"

PAGE_W, PAGE_H = A4
LEFT = 1.8 * cm
RIGHT = 1.8 * cm
TOP = 1.8 * cm
BOTTOM = 1.8 * cm
CONTENT_W = PAGE_W - LEFT - RIGHT


def header_footer(canvas: pdfcanvas.Canvas, doc) -> None:
    canvas.saveState()
    if doc.page > 1:
        canvas.setFont("Times-Bold", 9)
        canvas.setFillColor(colors.HexColor("#1F4E79"))
        canvas.drawString(LEFT, PAGE_H - 1.15 * cm, "Mobile Computing  |  Assignment 3  |  CLO-3")
        canvas.setStrokeColor(colors.HexColor("#1F4E79"))
        canvas.line(LEFT, PAGE_H - 1.3 * cm, PAGE_W - RIGHT, PAGE_H - 1.3 * cm)
        canvas.setFont("Times-Roman", 9)
        canvas.setFillColor(colors.black)
        canvas.drawString(LEFT, 1.0 * cm, "M. Sarmad Qureshi  |  241092")
        canvas.drawRightString(PAGE_W - RIGHT, 1.0 * cm, f"Page {doc.page}")
    canvas.restoreState()


def styles():
    base = getSampleStyleSheet()
    return {
        "h1": ParagraphStyle(
            "h1",
            parent=base["Heading1"],
            fontName="Times-Bold",
            fontSize=14,
            textColor=colors.HexColor("#1F4E79"),
            spaceBefore=10,
            spaceAfter=8,
        ),
        "h2": ParagraphStyle(
            "h2",
            parent=base["Heading2"],
            fontName="Times-Bold",
            fontSize=12,
            textColor=colors.HexColor("#1F4E79"),
            spaceBefore=8,
            spaceAfter=6,
        ),
        "body": ParagraphStyle(
            "body",
            parent=base["Normal"],
            fontName="Times-Roman",
            fontSize=11,
            leading=15,
            alignment=TA_JUSTIFY,
            spaceAfter=8,
        ),
        "caption": ParagraphStyle(
            "caption",
            parent=base["Normal"],
            fontName="Times-Italic",
            fontSize=9,
            leading=12,
            alignment=TA_CENTER,
            spaceBefore=3,
            spaceAfter=10,
        ),
        "code": ParagraphStyle(
            "code",
            fontName="Courier",
            fontSize=8,
            leading=10,
            backColor=colors.HexColor("#F4F4F4"),
            leftIndent=4,
            rightIndent=4,
            spaceAfter=8,
        ),
        "center": ParagraphStyle(
            "center",
            parent=base["Normal"],
            fontName="Times-Roman",
            fontSize=12,
            alignment=TA_CENTER,
            leading=16,
        ),
        "cover_title": ParagraphStyle(
            "cover_title",
            fontName="Times-Bold",
            fontSize=22,
            alignment=TA_CENTER,
            textColor=colors.HexColor("#1F4E79"),
            spaceAfter=8,
        ),
    }


def code_block(text: str, sty) -> Preformatted:
    return Preformatted(text.strip("\n"), sty["code"])


def shot(name: str, caption: str, sty, width=7.2 * cm):
    path = SHOTS / name
    if not path.exists():
        return [Paragraph(f"Screenshot missing: {name}", sty["body"])]
    with PILImage.open(path) as im:
        ratio = im.height / im.width
    draw_width = width if ratio > 1.2 else CONTENT_W
    img = Image(str(path), width=draw_width, height=draw_width * ratio)
    img.hAlign = "CENTER"
    return [img, Paragraph(caption, sty["caption"])]


def er_table(sty):
    data = [
        [Paragraph("<b>Table</b>", sty["body"]), Paragraph("<b>Primary key</b>", sty["body"]),
         Paragraph("<b>Foreign keys / notes</b>", sty["body"])],
        ["staff", "id (UUID text)", "Stores username, salted password hash, role, FCM token, updated_at, version, is_deleted."],
        ["animals", "id (UUID text)", "Clinic animals. Soft-deleted with is_deleted. Has updated_at and version."],
        ["care_logs", "id (UUID text)", "animal_id -> animals.id, staff_id -> staff.id. Types: medication, vaccination, temperature, recovery."],
        ["incidents", "id (UUID text)", "animal_id -> animals.id. Kept as history after an animal is deleted. event_key is unique."],
        ["animal_assignments", "id (UUID text)", "animal_id -> animals.id, staff_id -> staff.id. Links a vet to an animal."],
        ["sync_queue", "id (UUID text)", "Offline changes waiting to be sent. request id is reused on retry."],
        ["conflicts", "id (UUID text)", "Local and server copies shown to the user when versions do not match."],
    ]
    table = Table(data, colWidths=[3.4 * cm, 3.3 * cm, 10.5 * cm])
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#1F4E79")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Times-Bold"),
        ("FONTNAME", (0, 1), (-1, -1), "Times-Roman"),
        ("FONTSIZE", (0, 0), (-1, -1), 8.5),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.grey),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 4),
        ("RIGHTPADDING", (0, 0), (-1, -1), 4),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
        ("BACKGROUND", (0, 1), (-1, 1), colors.HexColor("#F3F7FB")),
        ("BACKGROUND", (0, 3), (-1, 3), colors.HexColor("#F3F7FB")),
        ("BACKGROUND", (0, 5), (-1, 5), colors.HexColor("#F3F7FB")),
        ("BACKGROUND", (0, 7), (-1, 7), colors.HexColor("#F3F7FB")),
    ]))
    return table


def comparison_table():
    header = ["Point", "Foreground", "Background", "Terminated"]
    rows = [
        header,
        ["App state", "CareAlert is open on screen", "CareAlert is open but not visible", "CareAlert is fully closed"],
        ["How the alert arrives", "onMessage fires in the app", "The system tray shows the FCM notification", "The system tray shows the FCM notification"],
        ["What the app does", "Shows a local notification because FCM does not show a tray alert in the foreground", "Waits for the user to tap", "Starts from a tap"],
        ["Tap handling", "Local notification payload opens emergency details", "onMessageOpenedApp opens emergency details", "getInitialMessage opens emergency details after startup"],
        ["If the user is logged out", "The incident id is kept and the page opens after login", "Same: login first, then emergency details", "Same: login first, then emergency details"],
    ]
    table = Table(rows, colWidths=[3.2 * cm, 4.6 * cm, 4.6 * cm, 4.6 * cm])
    table.setStyle(TableStyle([
        ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#1F4E79")),
        ("TEXTCOLOR", (0, 0), (-1, 0), colors.white),
        ("FONTNAME", (0, 0), (-1, 0), "Times-Bold"),
        ("FONTNAME", (0, 1), (-1, -1), "Times-Roman"),
        ("FONTSIZE", (0, 0), (-1, -1), 8),
        ("GRID", (0, 0), (-1, -1), 0.4, colors.grey),
        ("VALIGN", (0, 0), (-1, -1), "TOP"),
        ("LEFTPADDING", (0, 0), (-1, -1), 4),
        ("RIGHTPADDING", (0, 0), (-1, -1), 4),
        ("TOPPADDING", (0, 0), (-1, -1), 4),
        ("BOTTOMPADDING", (0, 0), (-1, -1), 4),
        ("BACKGROUND", (0, 1), (-1, 1), colors.HexColor("#F3F7FB")),
        ("BACKGROUND", (0, 3), (-1, 3), colors.HexColor("#F3F7FB")),
        ("BACKGROUND", (0, 5), (-1, 5), colors.HexColor("#F3F7FB")),
    ]))
    return table


def build():
    sty = styles()
    story = []

    # Cover
    story.append(Spacer(1, 3.2 * cm))
    story.append(Paragraph("Mobile Computing", sty["cover_title"]))
    story.append(Paragraph("Assignment 3", sty["cover_title"]))
    story.append(Spacer(1, 0.4 * cm))
    story.append(Paragraph("CLO-3", sty["center"]))
    story.append(Spacer(1, 1.2 * cm))
    story.append(Paragraph("CareAlert", sty["cover_title"]))
    story.append(Paragraph("A veterinary clinic app for local records, offline work, sync, and emergency alerts", sty["center"]))
    story.append(Spacer(1, 2.0 * cm))
    story.append(Paragraph("Student: M. Sarmad Qureshi", sty["center"]))
    story.append(Paragraph("Registration No: 241092", sty["center"]))
    story.append(Paragraph("Semester: 5th", sty["center"]))
    story.append(PageBreak())

    story.append(Paragraph("Introduction", sty["h1"]))
    story.append(Paragraph(
        "CareAlert is a Flutter Android app for a veterinary clinic. Staff can register and log in on the phone, "
        "keep animal records and care logs in SQLite, and continue working when the internet is down. A small "
        "Node.js backend stores synced records and can send Firebase Cloud Messaging alerts to assigned vets. "
        "This report answers parts a to g using only what was built and tested.",
        sty["body"],
    ))

    # a
    story.append(Paragraph("a) SQLite tables, keys, and relationships", sty["h1"]))
    story.append(Paragraph(
        "The local database uses UUID text primary keys so a record can be created offline without waiting for "
        "the server. Foreign keys are turned on with PRAGMA foreign_keys = ON. Every main table also stores "
        "updated_at, version, and is_deleted so later sync can detect changes and conflicts.",
        sty["body"],
    ))
    story.append(er_table(sty))
    story.append(Spacer(1, 0.3 * cm))
    story.append(Paragraph("Figure 1. CareAlert tables and keys.", sty["caption"]))
    story.append(Paragraph(
        "Relationships: one staff member can write many care logs. One animal can have many care logs and many "
        "incidents. animal_assignments is a many-to-many link between vets and animals. Deleting an animal does "
        "not remove incident rows, because the clinic still needs that history.",
        sty["body"],
    ))
    story.append(Paragraph("ER view of the main links:", sty["body"]))
    story.append(code_block(
        """
staff 1 ----- * care_logs * ----- 1 animals
staff 1 ----- * animal_assignments * ----- 1 animals
animals 1 ----- * incidents
sync_queue stores pending inserts, updates, and deletes
        """,
        sty,
    ))
    story.append(code_block(
        """
await db.execute('PRAGMA foreign_keys = ON');

CREATE TABLE care_logs (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL,
  staff_id TEXT NOT NULL,
  log_type TEXT NOT NULL,
  details TEXT NOT NULL,
  temperature_c REAL,
  recorded_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  version INTEGER NOT NULL DEFAULT 1,
  is_deleted INTEGER NOT NULL DEFAULT 0,
  FOREIGN KEY (animal_id) REFERENCES animals (id),
  FOREIGN KEY (staff_id) REFERENCES staff (id)
);
        """,
        sty,
    ))
    story.append(Paragraph(
        "Database version 2 adds acknowledged and acknowledged_at to incidents. Existing rows stay valid and "
        "start unacknowledged. The Acknowledge button on the emergency page sets those fields, raises the "
        "version, and queues the change for sync.",
        sty["body"],
    ))

    # b
    story.append(Paragraph("b) How Flutter and SQLite work together", sty["h1"]))
    story.append(Paragraph(
        "Flutter draws the screens. SQLite, through the sqflite package, stores the data on the phone. "
        "DatabaseHelper opens carealert.db, creates the tables, and runs queries. Screens do not talk to SQLite "
        "directly. They call helper methods such as insertAnimal, getAnimals, and insertCareLog. Because the "
        "database is local, register, login, and CRUD still work with no internet.",
        sty["body"],
    ))
    story.append(Paragraph(
        "When a record changes, the same helper also writes a row in sync_queue. Later, if the phone reconnects, "
        "those queued rows can be sent to the backend. The widget tests and unit tests open the same schema with "
        "sqflite_common_ffi on the development computer.",
        sty["body"],
    ))
    story.append(code_block(
        """
Future<Database> _open() async {
  final path = dbPath ?? join(await factory.getDatabasesPath(), dbName);
  return factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    ),
  );
}
        """,
        sty,
    ))

    # c
    story.append(Paragraph("c) Local registration, login, and password storage", sty["h1"]))
    story.append(Paragraph(
        "Registration and login are local. The app never saves a plain password. On register, PasswordHasher "
        "creates a random salt and a PBKDF2-HMAC-SHA256 hash with 100000 iterations. Only the salt and hash are "
        "stored in the staff table. On login, the typed password is hashed with the stored salt and compared "
        "with the stored hash. If they match, the staff id is saved in flutter_secure_storage. Logout deletes "
        "that session value and also tries to remove the FCM token.",
        sty["body"],
    ))
    story.append(code_block(
        """
final hashed = await PasswordHasher.hashPassword(password);
final staff = Staff(
  id: _uuid.v4(),
  username: cleanUser,
  passwordHash: hashed.hash,
  salt: hashed.salt,
  fullName: fullName.trim(),
  role: role,
  updatedAt: db.nowIso(),
);
await db.insertStaff(staff);
await session.saveSession(staffId: staff.id, username: staff.username);
        """,
        sty,
    ))
    story.append(Paragraph(
        "The unit tests check that the hash does not contain the plain password, that two hashes of the same "
        "password are different because the salts differ, and that a wrong password is rejected.",
        sty["body"],
    ))

    # d
    story.append(Paragraph("d) Adding, viewing, updating, and deleting records", sty["h1"]))
    story.append(Paragraph(
        "After login, the app opens a Dashboard with real counts from SQLite, then Animals, Alerts, and Profile "
        "in the bottom bar. The Animals screen lists animals that are not deleted, with search and Stable, "
        "Recovering, and Critical filters. The + button opens the add form. Tapping an animal opens its profile, "
        "where staff can edit the animal, add care logs, or delete it. Care logs can be medication, vaccination, "
        "temperature, or recovery. Forms check required fields. A temperature value must be a number between 30 "
        "and 45 C. Delete always asks for confirmation first.",
        sty["body"],
    ))
    story.append(Paragraph(
        "Deleting an animal is a soft delete. In one SQLite transaction the animal and its care logs are marked "
        "is_deleted = 1. Incident rows stay in the table. The unit test for this cascade passed: after delete, "
        "the animal list and care log list were empty, and the incident was still present.",
        sty["body"],
    ))
    story.append(code_block(
        """
Future<void> softDeleteAnimal(String animalId) async {
  final db = await database;
  await db.transaction((txn) async {
    // mark the animal deleted
    // mark its care logs deleted
    // keep incidents as history
  });
}
        """,
        sty,
    ))
    story.append(Paragraph(
        "A temperature reminder timer starts on the home screen and is cancelled in dispose() so it does not "
        "keep running after the widget is removed. The widget test checks that the timer is inactive after dispose.",
        sty["body"],
    ))

    # e
    story.append(Paragraph("e) Sync after reconnection, conflicts, and duplicates", sty["h1"]))
    story.append(Paragraph(
        "Every local insert, update, or delete is also written to sync_queue with its own UUID. connectivity_plus "
        "watches the network. When the phone is online, SyncService posts each pending item to /api/sync. The "
        "same queue id is sent as Idempotency-Key. If the request is retried, the backend sees the same id and "
        "returns the already saved record instead of creating a second copy. Animal and care log UUIDs also stop "
        "duplicate inserts.",
        sty["body"],
    ))
    story.append(Paragraph(
        "Each record has a version number. An update sends the version the phone last knew. If the server copy "
        "already has a different version, the backend returns HTTP 409 with the server record. The app stores "
        "both copies in the conflicts table and shows them on the Sync conflicts screen. The user can keep the "
        "phone copy or keep the server copy. The app does not silently overwrite a newer server record.",
        sty["body"],
    ))
    story.append(code_block(
        """
if (Number(current.version) !== Number(baseVersion)) {
  return res.status(409).json({
    error: 'conflict',
    server_record: current,
  });
}
        """,
        sty,
    ))
    story.append(Paragraph(
        "Backend tests confirmed three cases: a repeated sync request is treated as a duplicate, a stale version "
        "returns a conflict, and a repeated alert event is ignored.",
        sty["body"],
    ))

    # f
    story.append(Paragraph("f) Backend, FCM, tokens, and notification handling", sty["h1"]))
    story.append(Paragraph(
        "A monitoring device posts animal_id, enclosure, and detected_at to POST /api/alerts. The backend builds "
        "an event key, ignores the event if that key was already processed, finds assigned vets, reads their FCM "
        "tokens, and sends the alert with firebase-admin. If FCM reports an invalid token, that token is removed. "
        "The phone registers its token after login, refreshes it when FCM issues a new one, and deletes it on logout.",
        sty["body"],
    ))
    story.append(Paragraph(
        "Where to put the Firebase files. Do not commit the service account key.",
        sty["body"],
    ))
    story.append(code_block(
        """
Android app file:
  carealert/android/app/google-services.json

Backend service account key:
  backend/serviceAccountKey.json
        """,
        sty,
    ))
    story.append(Paragraph(
        "Both files were added for the Firebase project ass-3-be105. The Android package name in "
        "google-services.json is com.carealert.carealert, which matches the app applicationId. The backend "
        "started Firebase Admin with the service account key. The key is kept private and is not included in "
        "the submitted zip.",
        sty["body"],
    ))
    story.append(Paragraph("Foreground, background, and terminated handling", sty["h2"]))
    story.append(comparison_table())
    story.append(Paragraph("Table 1. Notification handling in the three app states.", sty["caption"]))
    story.append(Paragraph(
        "If notification permission is denied, the Dashboard shows a clear banner: notification permission was "
        "denied and emergency alerts cannot be shown until notifications are enabled in system settings. This was "
        "captured on the emulator after tapping Don't allow. If there is no internet, local records still work, "
        "but the Dashboard says remote emergency alerts need a connection. Token upload is retried later.",
        sty["body"],
    ))
    story.append(Paragraph(
        "A real FCM alert was sent from the backend to the emulator in all three app states. In the foreground, "
        "the app showed a local CareAlert emergency notification. In the background and after the process was "
        "killed, Android showed the FCM tray notification. Tapping each notification opened the emergency details "
        "page for Milo, including animal ID, enclosure A1, detection time, and the alert description. The phone "
        "was already logged in, so the details page opened directly after the tap.",
        sty["body"],
    ))
    story.append(code_block(
        """
POST /api/alerts foreground: send_results sent=true
POST /api/alerts background: send_results sent=true
POST /api/alerts terminated: send_results sent=true
Each tap opened Emergency details for animal Milo in enclosure A1.
        """,
        sty,
    ))

    # g
    story.append(Paragraph("g) Tests for authentication, SQLite, navigation, and the timer", sty["h1"]))
    story.append(Paragraph(
        "Unit tests cover password hashing, offline register/login, SQLite CRUD, foreign keys, and the animal "
        "soft-delete cascade. Widget tests cover login validation, animal form validation, and timer cleanup. "
        "The integration test registers a user, adds an animal, then opens emergency details through the same "
        "tap handler used after a notification. After the clinical redesign, the same tests were run again. "
        "The saved output is in test_output/.",
        sty["body"],
    ))
    story.append(code_block(
        """
flutter test
  10 tests passed: schema, cascade, foreign key, PBKDF2, register/login,
  CRUD, login validation, animal form validation, timer dispose, login screen.

backend npm test
  3 tests passed: idempotent sync, version conflict, duplicate alert.

integration_test/notification_nav_test.dart
  notification tap opens emergency details after login: passed.
        """,
        sty,
    ))

    story.append(Paragraph("Screenshots from the Android emulator", sty["h1"]))
    story.append(Paragraph(
        "These PNG files were captured with integration_test takeScreenshot, flutter drive, and adb screencap "
        "on an Android emulator after the clinical redesign. They are real app screens, not mockups. The UI uses "
        "Material 3, a deep teal primary colour, an off-white background, coral only for emergencies, and amber "
        "for due items. Counts, badges, and alert status come from the local database.",
        sty["body"],
    ))

    shots = [
        ("01_register.png", "Figure 2. Staff registration screen."),
        ("02_login.png", "Figure 3. Offline login screen."),
        ("17_dashboard.png", "Figure 4. Dashboard with real clinic counts after login."),
        ("03_animal_list.png", "Figure 5. Animals list after adding Milo."),
        ("04_add_animal.png", "Figure 6. Add animal form."),
        ("19_animal_profile.png", "Figure 7. Animal profile with Overview, Medication, Vaccines, and Temperature."),
        ("05_edit_animal.png", "Figure 8. Edit animal form filled with Milo's record."),
        ("06_delete_dialog.png", "Figure 9. Delete confirmation dialog."),
        ("07_care_logs.png", "Figure 10. Care timeline for Milo after a medication log."),
        ("08_emergency_details.png", "Figure 11. Emergency details page with Acknowledge."),
        ("18_alerts.png", "Figure 12. Alerts list, newest first, after acknowledging the incident."),
        ("20_profile.png", "Figure 13. Profile screen with sync status and logout."),
        ("09_denied_permission.png", "Figure 14. Message shown after notification permission was denied."),
        ("10_test_results.png", "Figure 15. Real saved test output opened from test_output/all_test_results.txt."),
        ("11_fcm_foreground_heads_up.png", "Figure 16. Real FCM alert received while CareAlert was in the foreground."),
        ("11_fcm_foreground.png", "Figure 17. Foreground CareAlert emergency notification in the system shade."),
        ("12_fcm_foreground_tap.png", "Figure 18. Emergency details opened by tapping the foreground alert."),
        ("13_fcm_background.png", "Figure 19. Real FCM tray alert received while CareAlert was in the background."),
        ("13_fcm_background_shade.png", "Figure 20. Background CareAlert emergency notifications in the system shade."),
        ("14_fcm_background_tap.png", "Figure 21. Emergency details opened by tapping the background alert."),
        ("15_fcm_terminated.png", "Figure 22. Real FCM tray alert received after the CareAlert process was killed."),
        ("15_fcm_terminated_shade.png", "Figure 23. Terminated-state CareAlert emergency notifications in the system shade."),
        ("16_fcm_terminated_tap.png", "Figure 24. Emergency details opened by tapping the terminated-state alert."),
    ]
    for name, caption in shots:
        story.extend(shot(name, caption, sty))

    story.append(Paragraph("Limitations", sty["h1"]))
    story.append(Paragraph(
        "Real FCM alerts were sent and received on the emulator after google-services.json and "
        "serviceAccountKey.json were added. The emergency details screenshot in Figure 11 was opened "
        "from a local sample incident during the screenshot drive. Figures 16 to 24 show the later real push tests.",
        sty["body"],
    ))
    story.append(Paragraph(
        "The backend stores synced data in a JSON file. That is enough for this assignment, but it is simpler "
        "than a server database. Sync conflict buttons were built, but a two-phone conflict was not produced "
        "during the emulator screenshot run.",
        sty["body"],
    ))

    doc = SimpleDocTemplate(
        str(OUT),
        pagesize=A4,
        leftMargin=LEFT,
        rightMargin=RIGHT,
        topMargin=TOP,
        bottomMargin=BOTTOM,
        title="CareAlert Assignment 3",
        author="M. Sarmad Qureshi",
    )
    doc.build(story, onFirstPage=header_footer, onLaterPages=header_footer)
    print(f"Wrote {OUT}")


if __name__ == "__main__":
    build()
