import React, { useState, useEffect } from 'react';
import { getStoredAuth, setStoredAuth } from './api';
import Login from './components/Login';
import Navbar from './components/Navbar';
import VenueOwnerDashboard from './components/VenueOwnerDashboard';
import AdminDashboard from './components/AdminDashboard';

export default function App() {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const { token, user: storedUser } = getStoredAuth();
    if (token && storedUser) {
      setUser(storedUser);
    }
    setLoading(false);
  }, []);

  const handleLogout = () => {
    setStoredAuth(null, null);
    setUser(null);
  };

  if (loading) {
    return (
      <div style={{
        height: '100vh',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: '#f8fafc',
        fontFamily: 'sans-serif'
      }}>
        Loading PlayNepal Web Portal...
      </div>
    );
  }

  if (!user) {
    return <Login onLoginSuccess={setUser} />;
  }

  const isOwner = user.role === 'venue_owner';
  const isAdmin = user.role === 'admin' || user.role === 'super_admin';

  return (
    <div style={{ minHeight: '100vh', background: '#f8fafc' }}>
      <Navbar user={user} onLogout={handleLogout} />
      <main>
        {isOwner && <VenueOwnerDashboard user={user} />}
        {isAdmin && <AdminDashboard user={user} />}
      </main>
    </div>
  );
}
