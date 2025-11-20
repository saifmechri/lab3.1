import { Client } from "appwrite";

// Prefer environment variables (bundler) but fallback to hardcoded values for web testing
const APPWRITE_ENDPOINT =
	(typeof process !== "undefined" && process.env && process.env.APPWRITE_ENDPOINT) ||
	"https://fra.cloud.appwrite.io/v1";

const APPWRITE_PROJECT_ID =
	(typeof process !== "undefined" && process.env && process.env.APPWRITE_PROJECT_ID) ||
	"691326f9001eb150fea3";

// Initialize the Appwrite client
const client = new Client();
client.setEndpoint(APPWRITE_ENDPOINT).setProject(APPWRITE_PROJECT_ID);

// Optional: support API key or JWT from env for local/dev testing.
// WARNING: setting an API key in frontend code is insecure for production.
const APPWRITE_API_KEY =
	(typeof process !== "undefined" && process.env && process.env.APPWRITE_API_KEY) || null;

const APPWRITE_JWT =
	(typeof process !== "undefined" && process.env && process.env.APPWRITE_JWT) || null;

if (APPWRITE_API_KEY) {
	// setKey exists on Appwrite Client for server keys; using it in browser is insecure
	try {
		// eslint-disable-next-line no-console
		console.warn(
			"APPWRITE_API_KEY is set — using it in the client is insecure. Use only for local testing."
		);
		client.setKey(APPWRITE_API_KEY);
	} catch (e) {
		// ignore if SDK doesn't expose setKey in this runtime
	}
} else if (APPWRITE_JWT) {
	try {
		client.setJWT(APPWRITE_JWT);
	} catch (e) {
		// ignore if SDK variant doesn't support setJWT here
	}
}

export default client;
