import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'config_service.dart';

class GoogleDriveAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleDriveAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.addAll(_headers);
    return _client.send(request);
  }
}

class GoogleDriveService extends ChangeNotifier {
  final ConfigService? configService;
  GoogleSignInAccount? _currentUser;
  drive.DriveApi? _driveApi;
  bool _isSigningIn = false;
  String _clientId = '';

  GoogleSignIn? _googleSignInInstance;

  GoogleDriveService({this.configService}) {
    _clientId = configService?.googleClientId ?? const String.fromEnvironment('GOOGLE_CLIENT_ID');
  }

  String get clientId => _clientId;

  void configure({required String clientId}) {
    final effectiveClientId = clientId.isNotEmpty 
        ? clientId 
        : (configService?.googleClientId ?? const String.fromEnvironment('GOOGLE_CLIENT_ID'));
    if (effectiveClientId != _clientId) {
      _clientId = effectiveClientId;
      _googleSignInInstance = null; // force recreation on next use
      notifyListeners();
    }
  }

  GoogleSignIn get _googleSignIn {
    if (_googleSignInInstance == null) {
      _googleSignInInstance = GoogleSignIn(
        clientId: _clientId.isNotEmpty 
            ? _clientId 
            : (configService?.googleClientId ?? const String.fromEnvironment('GOOGLE_CLIENT_ID')),
        scopes: [
          drive.DriveApi.driveFileScope,
          drive.DriveApi.driveMetadataScope,
          'https://www.googleapis.com/auth/spreadsheets',
        ],
      );
    }
    return _googleSignInInstance!;
  }

  GoogleSignInAccount? get currentUser => _currentUser;
  bool get isSignedIn => _currentUser != null;
  bool get isSigningIn => _isSigningIn;

  Future<bool> signIn() async {
    _isSigningIn = true;
    notifyListeners();
    try {
      _currentUser = await _googleSignIn.signIn();
      if (_currentUser != null) {
        final authHeaders = await _currentUser!.authHeaders;
        final authClient = GoogleDriveAuthClient(authHeaders);
        _driveApi = drive.DriveApi(authClient);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Google Sign-In failed error: $e');
    } finally {
      _isSigningIn = false;
      notifyListeners();
    }
    return false;
  }

  /// Attempts to sign in the user silently without showing UI, if credentials exist
  Future<bool> signInSilently() async {
    _isSigningIn = true;
    notifyListeners();
    try {
      _currentUser = await _googleSignIn.signInSilently();
      if (_currentUser != null) {
        final authHeaders = await _currentUser!.authHeaders;
        final authClient = GoogleDriveAuthClient(authHeaders);
        _driveApi = drive.DriveApi(authClient);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Google Silent Sign-In failed error: $e');
    } finally {
      _isSigningIn = false;
      notifyListeners();
    }
    return false;
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
    _driveApi = null;
    notifyListeners();
  }

  /// Programmatically creates the 'Product Manager' folder (or returns its ID if it already exists)
  Future<String?> createProductManagerFolder() async {
    return getOrCreateFolder('Product Manager');
  }

  /// Creates a directory in Google Drive or returns its ID if it already exists
  Future<String?> getOrCreateFolder(String folderName, {String? parentId}) async {
    final api = _driveApi;
    if (api == null) return null;

    try {
      // Look for the directory first
      String query = "mimeType = 'application/vnd.google-apps.folder' and name = '$folderName' and trashed = false";
      if (parentId != null) {
        query += " and '$parentId' in parents";
      }
      
      final list = await api.files.list(q: query, $fields: 'files(id, name)');
      if (list.files != null && list.files!.isNotEmpty) {
        return list.files!.first.id;
      }

      // If not found, create it
      final folder = drive.File()
        ..name = folderName
        ..mimeType = 'application/vnd.google-apps.folder';
      
      if (parentId != null) {
        folder.parents = [parentId];
      }

      final createdFolder = await api.files.create(folder);
      return createdFolder.id;
    } catch (e) {
      debugPrint('Error finding/creating folder: $e');
      return null;
    }
  }

  /// Finds an existing Google Sheet by name in a specific parent directory, or creates a new one
  Future<String?> getOrCreateSpreadsheet(String sheetName, {String? parentFolderId}) async {
    final api = _driveApi;
    if (api == null) return null;

    try {
      String query = "mimeType = 'application/vnd.google-apps.spreadsheet' and name = '$sheetName' and trashed = false";
      if (parentFolderId != null) {
        query += " and '$parentFolderId' in parents";
      }

      final list = await api.files.list(q: query, $fields: 'files(id, name)');
      if (list.files != null && list.files!.isNotEmpty) {
        return list.files!.first.id;
      }

      // If not found, create a new Google Sheet inside parent folder
      final sheetFile = drive.File()
        ..name = sheetName
        ..mimeType = 'application/vnd.google-apps.spreadsheet';

      if (parentFolderId != null) {
        sheetFile.parents = [parentFolderId];
      }

      final created = await api.files.create(sheetFile);
      return created.id;
    } catch (e) {
      debugPrint('Error finding/creating Google Spreadsheet: $e');
      return null;
    }
  }

  /// Uploads a file inside a specific parent directory
  Future<String?> uploadFile({
    required File file,
    required String fileName,
    required String parentFolderId,
    String mimeType = 'image/jpeg',
  }) async {
    final api = _driveApi;
    if (api == null) return null;

    try {
      final media = drive.Media(file.openRead(), await file.length());
      final driveFile = drive.File()
        ..name = fileName
        ..parents = [parentFolderId];

      final result = await api.files.create(
        driveFile,
        uploadMedia: media,
      );
      
      // Make the file publicly readable if we need to display it via URL, or return the webViewLink
      final updatedFile = await api.files.get(
        result.id!,
        $fields: 'webViewLink, webContentLink',
      ) as drive.File;

      return updatedFile.webViewLink;
    } catch (e) {
      debugPrint('Error uploading file to Drive: $e');
      return null;
    }
  }

  // ─── Discovery & Import Methods ────────────────────────────────────────────

  /// Finds an existing spreadsheet by name inside a parent folder.
  /// Returns the spreadsheet file ID if found, null otherwise.
  Future<String?> findExistingSpreadsheet(String sheetName, {String? parentFolderId}) async {
    final api = _driveApi;
    if (api == null) return null;

    try {
      String query = "name = '$sheetName' and trashed = false";
      // Search for both native Google Sheets and uploaded Excel files
      query += " and (mimeType = 'application/vnd.google-apps.spreadsheet' or mimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')";
      if (parentFolderId != null) {
        query += " and '$parentFolderId' in parents";
      }

      final list = await api.files.list(q: query, $fields: 'files(id, name, mimeType)');
      if (list.files != null && list.files!.isNotEmpty) {
        return list.files!.first.id;
      }
      return null;
    } catch (e) {
      debugPrint('Error finding existing spreadsheet: $e');
      return null;
    }
  }

  /// Lists all subfolders inside a given parent folder.
  /// Returns a map of {folderName: folderId} where each folder name is a product SKU.
  Future<Map<String, String>> listProductFolders(String parentFolderId) async {
    final api = _driveApi;
    if (api == null) return {};

    try {
      final query = "mimeType = 'application/vnd.google-apps.folder' and '$parentFolderId' in parents and trashed = false";
      final results = <String, String>{};
      String? pageToken;

      do {
        final list = await api.files.list(
          q: query,
          $fields: 'nextPageToken, files(id, name)',
          pageToken: pageToken,
          pageSize: 100,
        );
        if (list.files != null) {
          for (final file in list.files!) {
            if (file.id != null && file.name != null) {
              results[file.name!] = file.id!;
            }
          }
        }
        pageToken = list.nextPageToken;
      } while (pageToken != null);

      return results;
    } catch (e) {
      debugPrint('Error listing product folders: $e');
      return {};
    }
  }

  /// Lists image files inside a specific folder.
  /// Returns a list of maps with {name, webViewLink, webContentLink, id}.
  Future<List<Map<String, String>>> listFilesInFolder(String folderId) async {
    final api = _driveApi;
    if (api == null) return [];

    try {
      final query = "'$folderId' in parents and trashed = false and mimeType contains 'image/'";
      final list = await api.files.list(
        q: query,
        $fields: 'files(id, name, webViewLink, webContentLink)',
        pageSize: 50,
      );

      if (list.files == null) return [];

      return list.files!.map((f) => {
        'id': f.id ?? '',
        'name': f.name ?? '',
        'webViewLink': f.webViewLink ?? '',
        'webContentLink': f.webContentLink ?? '',
      }).toList();
    } catch (e) {
      debugPrint('Error listing files in folder: $e');
      return [];
    }
  }

  /// Gets the Drive API instance (for use by other services like ExcelService)
  drive.DriveApi? get driveApi => _driveApi;
}
