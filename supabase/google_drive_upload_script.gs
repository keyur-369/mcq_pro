/**
 * Google Apps Script: Central Google Drive Uploader for Study Materials
 *
 * SETUP INSTRUCTIONS:
 * 1. Go to https://script.google.com/ and click "New project".
 * 2. Delete any existing code and paste this entire script.
 * 3. (Optional) To upload into a specific Google Drive folder, open that folder
 *    in Google Drive, copy the ID from the URL (after /folders/), and paste it
 *    into TARGET_FOLDER_ID below. Leave empty ('') to auto-create/use a
 *    "MCQ Pro Study Materials" folder in your Drive root.
 * 4. Click "Deploy" -> "New deployment".
 * 5. Select type: "Web app".
 * 6. Set "Execute as": "Me".
 * 7. Set "Who has access": "Anyone". 
 * 8. Click "Deploy", authorize permissions when prompted, and copy the Web App URL.
 * 9. Paste that Web App URL into `lib/core/services/google_drive_upload_service.dart`
 *    as `scriptWebAppUrl`.
 */

const TARGET_FOLDER_ID = '';
const DEFAULT_FOLDER_NAME = 'MCQ Pro Study Materials';

function doGet(e) {
  return ContentService.createTextOutput(
    JSON.stringify({
      status: 'ok',
      message: 'MCQ Pro Google Drive Uploader is active.',
    })
  ).setMimeType(ContentService.MimeType.JSON);
}

function doPost(e) {
  try {
    if (!e || !e.postData || !e.postData.contents) {
      return jsonResponse({ success: false, error: 'Empty request body' });
    }

    const payload = JSON.parse(e.postData.contents);
    const fileName = payload.fileName;
    const mimeType = payload.mimeType || 'application/octet-stream';
    const base64Data = payload.base64Data;
    const subFolderName = payload.folderName || '';

    if (!fileName || !base64Data) {
      return jsonResponse({
        success: false,
        error: 'Missing required fields: fileName or base64Data',
      });
    }

    const bytes = Utilities.base64Decode(base64Data);
    const blob = Utilities.newBlob(bytes, mimeType, fileName);

    let rootFolder;
    if (TARGET_FOLDER_ID && TARGET_FOLDER_ID.trim() !== '') {
      rootFolder = DriveApp.getFolderById(TARGET_FOLDER_ID.trim());
    } else {
      rootFolder = getOrCreateSubfolder(DriveApp.getRootFolder(), DEFAULT_FOLDER_NAME);
    }

    let destinationFolder = rootFolder;
    if (subFolderName && subFolderName.trim() !== '') {
      destinationFolder = getOrCreateSubfolder(rootFolder, subFolderName.trim());
    }

    const file = destinationFolder.createFile(blob);

    // Make the file viewable by anyone with the link so students can open it
    file.setSharing(DriveApp.Access.ANYONE_WITH_LINK, DriveApp.Permission.VIEW);

    const fileId = file.getId();
    const webViewLink = 'https://drive.google.com/file/d/' + fileId + '/view';

    return jsonResponse({
      success: true,
      fileId: fileId,
      fileName: file.getName(),
      mimeType: file.getMimeType(),
      url: file.getUrl(),
      webViewLink: webViewLink,
    });
  } catch (err) {
    return jsonResponse({
      success: false,
      error: err && err.message ? err.message : String(err),
    });
  }
}

function getOrCreateSubfolder(parentFolder, folderName) {
  const existing = parentFolder.getFoldersByName(folderName);
  if (existing.hasNext()) {
    return existing.next();
  }
  return parentFolder.createFolder(folderName);
}

function jsonResponse(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(
    ContentService.MimeType.JSON
  );
}
