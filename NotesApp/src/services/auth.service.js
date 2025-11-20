import { Account, ID } from "appwrite";
import client from "./appwrite-config";

class AuthService {
  account;

  constructor() {
    this.account = new Account(client);
  }

  // Register a new user and return session
  async createAccount(email, password, name) {
    try {
      // Appwrite accepts a special 'unique()' string to auto-generate an id.
      // Some SDK versions expose an `ID.unique()` helper; using the string keeps
      // this code resilient across SDK versions in the client environment.
      const userAccount = await this.account.create("unique()", email, password, name);

      if (userAccount) {
        // Automatically create a session after successful signup
        return await this.login(email, password);
      }

      return userAccount;
    } catch (error) {
      console.error("Error creating account:", error);
      throw error;
    }
  }

  // Log in an existing user (email/password)
  async login(email, password) {
    try {
      // The Appwrite JS SDK uses `createEmailPasswordSession` for email/password logins
      // in the current SDK; call that explicitly.
      return await this.account.createEmailPasswordSession(email, password);
    } catch (error) {
      console.error("Error logging in:", error);
      throw error;
    }
  }

  // Get current user/account — returns null if no session
  async getCurrentUser() {
    try {
      return await this.account.get();
    } catch (error) {
      // No logged user or session expired
      return null;
    }
  }

  // Log out current user (delete current session)
  async logout() {
    try {
      return await this.account.deleteSession("current");
    } catch (error) {
      console.error("Error logging out:", error);
      throw error;
    }
  }
}

const authService = new AuthService();
export default authService;
