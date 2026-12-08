/* eslint-disable react-refresh/only-export-components */
import React, { createContext, useContext, useState, useEffect, useRef } from 'react';
import {
  browserLocalPersistence,
  browserSessionPersistence,
  getIdTokenResult,
  onAuthStateChanged,
  setPersistence,
  signInWithEmailAndPassword,
  signOut,
} from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import { auth, db } from '../firebase';

const AuthContext = createContext(null);

const verifyAdmin = async (currentUser) => {
  const tokenResult = await getIdTokenResult(currentUser);
  if (tokenResult?.claims?.admin === true) {
    return true;
  }
  const userDoc = await getDoc(doc(db, 'users', currentUser.uid));
  return userDoc.exists() && userDoc.data()?.isAdmin === true;
};

export const AuthProvider = ({ children }) => {
  const [user, setUser] = useState(null);
  const [isAdmin, setIsAdmin] = useState(false);
  const [loading, setLoading] = useState(true);
  const requestIdRef = useRef(0);
  const loginInProgressRef = useRef(false);

  useEffect(() => {
    const unsubscribe = onAuthStateChanged(auth, async (currentUser) => {
      if (loginInProgressRef.current) {
        return;
      }

      const requestId = ++requestIdRef.current;

      if (currentUser) {
        try {
          const adminOk = await verifyAdmin(currentUser);
          if (requestId !== requestIdRef.current) return;

          if (adminOk) {
            setUser(currentUser);
            setIsAdmin(true);
          } else {
            await signOut(auth).catch(() => {});
            if (requestId !== requestIdRef.current) return;
            setUser(null);
            setIsAdmin(false);
          }
        } catch (err) {
          console.error('Error verifying admin status:', err);
          if (requestId !== requestIdRef.current) return;
          await signOut(auth).catch(() => {});
          if (requestId !== requestIdRef.current) return;
          setUser(null);
          setIsAdmin(false);
        }
      } else {
        setUser(null);
        setIsAdmin(false);
      }

      if (requestId === requestIdRef.current) {
        setLoading(false);
      }
    });

    return () => unsubscribe();
  }, []);

  const login = async (email, password, rememberMe = false) => {
    loginInProgressRef.current = true;
    const requestId = ++requestIdRef.current;

    try {
      await setPersistence(
        auth,
        rememberMe ? browserLocalPersistence : browserSessionPersistence,
      );
      const credential = await signInWithEmailAndPassword(auth, email.trim(), password);
      const adminOk = await verifyAdmin(credential.user);

      if (!adminOk) {
        await signOut(auth).catch(() => {});
        if (requestId === requestIdRef.current) {
          setUser(null);
          setIsAdmin(false);
          setLoading(false);
        }
        const err = new Error('Not authorized');
        err.code = 'auth/not-admin';
        throw err;
      }

      if (requestId === requestIdRef.current) {
        setUser(credential.user);
        setIsAdmin(true);
        setLoading(false);
      }
      return credential.user;
    } finally {
      loginInProgressRef.current = false;
    }
  };

  const logout = async () => {
    requestIdRef.current += 1;
    await signOut(auth);
    setUser(null);
    setIsAdmin(false);
  };

  return (
    <AuthContext.Provider value={{ user, isAdmin, loading, login, logout }}>
      {children}
    </AuthContext.Provider>
  );
};

export const useAuth = () => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
};
