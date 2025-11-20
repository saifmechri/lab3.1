import { Databases, Query, ID } from "appwrite";
import { listDocuments } from "./database-service";
import client from "./appwrite-config";

// Fallback IDs for web testing (will use process.env if available)
const APPWRITE_DATABASE_ID =
  (typeof process !== "undefined" && process.env && process.env.APPWRITE_DATABASE_ID) ||
  "6913274f0020ee172f52";

const APPWRITE_COLLECTION_ID =
  (typeof process !== "undefined" && process.env && process.env.APPWRITE_COLLECTION_ID) ||
  "notes";

const databases = new Databases(client);

// Get all notes, potentially filtered by userId
export const getNotes = async (userId = null) => {
  try {
    // Create query array - initially empty
    const queries = [];

    // If userId is provided, try to filter by common field names.
    // Some collections use `userId`, others `user_id`. We'll try `userId` first.
    if (userId) {
      queries.push(Query.equal("userId", userId));
    }

    // Add sorting by createdAt in descending order (newest first)
    // Use Appwrite system attribute `$createdAt` to avoid schema attribute errors
    queries.push(Query.orderDesc("$createdAt"));

    // Use the listDocuments function from database-service
    let notes;

    try {
      notes = await listDocuments(queries);
    } catch (err) {
      // If Appwrite complains the attribute does not exist in the collection schema
      // (e.g. "Attribute not found in schema: userId"), attempt the alternate
      // attribute name. Otherwise rethrow.
      const message = (err && err.message && String(err.message)) || JSON.stringify(err) || "";

      if (userId && message.includes("Attribute not found") && message.includes("userId")) {
        // try the alternative `user_id` field name
        try {
          const altQueries = [Query.equal("user_id", userId), Query.orderDesc("$createdAt")];
          notes = await listDocuments(altQueries);
        } catch (err2) {
          const msg2 = (err2 && err2.message && String(err2.message)) || JSON.stringify(err2) || "";
          if (msg2.includes("Attribute not found") && msg2.includes("user_id")) {
            console.warn(
              "Both 'userId' and 'user_id' attributes not found in collection schema. Returning empty list.\n" +
                "Hint: add a userId attribute to your collection or update the code to match your schema. Raw errors: ",
              message,
              msg2
            );
            return [];
          }

          // rethrow if different error
          throw err2;
        }
      } else {
        // If it's not attribute-not-found, rethrow the original error
        throw err;
      }
    }

    // If we passed a userId and got no results, attempt the alternative field name `user_id`.
    if (userId && Array.isArray(notes) && notes.length === 0) {
      try {
        const altQueries = [Query.equal("user_id", userId), Query.orderDesc("$createdAt")];
        notes = await listDocuments(altQueries);
      } catch (err) {
        const msg = (err && err.message && String(err.message)) || JSON.stringify(err) || "";
        if (msg.includes("Attribute not found") && msg.includes("user_id")) {
          console.warn(
            "Attribute 'user_id' not found in collection schema. Returning empty list.\n" +
              "Hint: use 'userId' as the document attribute or update the collection schema to include 'user_id'. Raw: ",
            msg
          );
          return [];
        }

        throw err;
      }
    }

    return notes;
  } catch (error) {
    console.error("Error getting notes:", error);
    throw error;
  }
};

// Create a new note
export const createNote = async (data) => {
  try {
    // Prepare note data. Map incoming `user_id` to `userId` if needed,
    // but avoid sending both `userId` and `user_id` at the same time because
    // strict collection schemas may reject unknown attributes.
    const payload = { ...data };

    if (payload.user_id && !payload.userId) {
      payload.userId = payload.user_id;
    }
    // Remove `user_id` to prefer using `userId` in the document
    delete payload.user_id;

    // Try creating the document; if the server rejects a specific unknown
    // attribute, remove it from the payload and retry up to a few times.
    let attempts = 0;
    while (attempts < 3) {
      try {
        const response = await databases.createDocument(
          APPWRITE_DATABASE_ID,
          APPWRITE_COLLECTION_ID,
          ID.unique(), // Generate a unique ID
          payload
        );

        return response;
      } catch (err) {
        const message = (err && err.message && String(err.message)) || JSON.stringify(err) || "";

        // Detect Appwrite error like: Unknown attribute: "user_id"
        const m = message.match(/Unknown attribute: \"?([^\"\)\n]+)\"?/i);
        if (m) {
          const badAttr = m[1];
          if (badAttr in payload) {
            console.warn(`Appwrite rejected attribute '${badAttr}'. Removing it and retrying.`);
            delete payload[badAttr];
            attempts++;
            continue; // retry without the offending attribute
          }
        }

        // Detect unauthorized errors and provide guidance (same as before)
        if (message.toLowerCase().includes("not authorized") || message.includes("401")) {
          const hint =
            "Appwrite 401 Unauthorized when creating a note: ensure the collection allows public writes (set write permissions to 'any') or authenticate the client. " +
            "For quick local testing you can set an `APPWRITE_API_KEY` or `APPWRITE_JWT` in your .env (insecure for production).";
          throw new Error(`${hint} Raw: ${message}`);
        }

        // For other errors, rethrow
        throw err;
      }
    }

    throw new Error("Failed to create note after removing unknown attributes.");
  } catch (error) {
    console.error("Error creating note:", error);

    // Provide actionable guidance for unauthorized errors
    const message =
      (error && error.message && String(error.message)) || JSON.stringify(error) || "Unknown error";

    if (message.toLowerCase().includes("not authorized") || message.includes("401")) {
      const hint =
        "Appwrite 401 Unauthorized when creating a note: ensure the collection allows public writes (set write permissions to 'any') or authenticate the client. " +
        "For quick local testing you can set an `APPWRITE_API_KEY` or `APPWRITE_JWT` in your .env (insecure for production).";
      throw new Error(`${hint} Raw: ${message}`);
    }

    throw error;
  }
};

// Delete a note by ID
export const deleteNote = async (noteId) => {
  try {
    // Delete the document with the specified ID
    await databases.deleteDocument(
      APPWRITE_DATABASE_ID,
      APPWRITE_COLLECTION_ID,
      noteId
    );

    return true;
  } catch (error) {
    console.error("Error deleting note:", error);

    const message =
      (error && error.message && String(error.message)) || JSON.stringify(error) || "Unknown error";

    // Detect unauthorized / forbidden errors and provide guidance
    if (
      message.toLowerCase().includes("not authorized") ||
      message.includes("401") ||
      message.toLowerCase().includes("forbidden") ||
      message.includes("403")
    ) {
      const hint =
        "Appwrite 401/403 when deleting a note: ensure the client is authenticated and has delete permissions for this document, or use a server API key/JWT for testing. " +
        "If you want anonymous deletes for testing, set appropriate collection permissions in the Appwrite console.";
      throw new Error(`${hint} Raw: ${message}`);
    }

    throw error;
  }
};

// Update an existing note
export const updateNote = async (noteId, data) => {
  try {
    // Prepare update data (Appwrite will set $updatedAt)
    const noteData = {
      ...data,
    };

    // Update the document in the database
    const response = await databases.updateDocument(
      APPWRITE_DATABASE_ID,
      APPWRITE_COLLECTION_ID,
      noteId,
      noteData
    );

    return response;
  } catch (error) {
    console.error("Error updating note:", error);
    throw error;
  }
};
