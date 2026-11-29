import { applicationDefault, cert, getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';

export interface VerifiedToken {
  uid: string;
  email: string | undefined;
  emailVerified: boolean;
  name: string | undefined;
}

/** Abstraction over Firebase so tests can inject a fake (Dependency Inversion). */
export interface AuthProvider {
  verify(idToken: string): Promise<VerifiedToken>;
  deleteUser(uid: string): Promise<void>;
}

export class FirebaseAuthProvider implements AuthProvider {
  constructor(serviceAccountBase64: string) {
    if (getApps().length === 0) {
      const credential = serviceAccountBase64
        ? cert(JSON.parse(Buffer.from(serviceAccountBase64, 'base64').toString('utf8')))
        : applicationDefault();
      initializeApp({ credential });
    }
  }

  async verify(idToken: string): Promise<VerifiedToken> {
    const d = await getAuth().verifyIdToken(idToken);
    return { uid: d.uid, email: d.email, emailVerified: d.email_verified === true, name: d.name as string | undefined };
  }

  async deleteUser(uid: string): Promise<void> {
    try {
      await getAuth().deleteUser(uid);
    } catch (e) {
      if ((e as { code?: string }).code !== 'auth/user-not-found') throw e;
    }
  }
}
