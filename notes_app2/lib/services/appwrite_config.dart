import 'package:appwrite/appwrite.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Initialize Appwrite client
Client getClient() {
  Client client = Client();
  return client
      .setEndpoint(dotenv.get('APPWRITE_ENDPOINT', fallback: ''))
      .setProject(dotenv.get('APPWRITE_PROJECT_ID', fallback: ''));
}
