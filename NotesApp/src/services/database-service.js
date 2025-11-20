import { Databases, Query } from "appwrite";
import client from "./appwrite-config";

// Fallback to env/bundler variables or defaults for web testing
const APPWRITE_DATABASE_ID =
  (typeof process !== "undefined" && process.env && process.env.APPWRITE_DATABASE_ID) ||
  "6913274f0020ee172f52";

const APPWRITE_COLLECTION_ID =
  (typeof process !== "undefined" && process.env && process.env.APPWRITE_COLLECTION_ID) ||
  "notes";

// Initialize the Databases SDK
const databases = new Databases(client);

// List all documents/notes in the collection
export const listDocuments = async (queries = []) => {
  try {
    // Fetch documents from the specified database and collection
    // 'queries' parameter allows filtering, sorting, and limiting results
    const response = await databases.listDocuments(
      APPWRITE_DATABASE_ID,
      APPWRITE_COLLECTION_ID,
      queries
    );
    // Return the documents array from the response
    return response.documents;
  } catch (error) {
    // Log and rethrow any errors that occur during the operation
    console.error("Error listing documents:", error);

    // Detect unauthorized errors and provide actionable guidance
    const message =
      (error && error.message && String(error.message)) || JSON.stringify(error) || "Unknown error";

    if (message.toLowerCase().includes("not authorized") || message.includes("401")) {
      const hint =
        "Appwrite 401 Unauthorized: ensure the collection allows public reads (set read permissions to 'any') or authenticate the client. " +
        "For quick local testing you can set an `APPWRITE_API_KEY` or `APPWRITE_JWT` in your .env (insecure for production).";
      throw new Error(`${hint} Raw: ${message}`);
    }

    throw error;
  }
};
