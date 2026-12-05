import React, { useState } from 'react';
import { apiFetch, setStoredAuth } from '../api';
import { Shield, Building2, LogIn, UserPlus, CheckCircle, AlertCircle } from 'lucide-react';

export default function Login({ onLoginSuccess }) {
  const [activeTab, setActiveTab] = useState('owner'); // 'owner' | 'admin'
  const [isRegistering, setIsRegistering] = useState(false);
  
  // Login State
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  
  // Registration State (Venue Owner)
  const [fullName, setFullName] = useState('');
  const [businessName, setBusinessName] = useState('');
  const [phone, setPhone] = useState('');
  const [regPassword, setRegPassword] = useState('');
  const [regEmail, setRegEmail] = useState('');

  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(null);
  const [success, setSuccess] = useState(null);

  const handleLogin = async (e) => {
    e.preventDefault();
    setLoading(true);
    setError(null);

    try {
      const data = await apiFetch('/auth/web/login', {
        method: 'POST',
        body: JSON.stringify({
          email,
          password,
          role: activeTab === 'admin' ? 'admin' : 'venue_owner',
        }),
      });

      setStoredAuth(data.token, data.user);
      onLoginSuccess(data.user);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  const handleRegister = async (e) => {
    e.preventDefault();
    setLoading(true);
    setError(null);

    try {
      const data = await apiFetch('/auth/web/venue-owner/register', {
        method: 'POST',
        body: JSON.stringify({
          fullName,
          businessName,
          phone,
          email: regEmail,
          password: regPassword,
        }),
      });

      setStoredAuth(data.token, data.user);
      onLoginSuccess(data.user);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  const fillDemo = (role) => {
    if (role === 'admin') {
      setActiveTab('admin');
      setIsRegistering(false);
      setEmail('admin@playnepal.com');
      setPassword('PlayNepalAdmin1');
    } else {
      setActiveTab('owner');
      setIsRegistering(false);
      setEmail('owner@playnepal.com');
      setPassword('PlayNepalOwner1');
    }
  };

  return (
    <div className="login-shell">
      <div style={{
        background: 'white',
        borderRadius: '20px',
        maxWidth: '480px',
        width: '100%',
        boxShadow: '0 25px 50px -12px rgba(0, 0, 0, 0.25)',
        overflow: 'hidden'
      }}>
        {/* Brand Header */}
        <div style={{
          background: 'linear-gradient(135deg, #064e3b 0%, #059669 100%)',
          padding: '32px 28px',
          color: 'white',
          textAlign: 'center'
        }}>
          <div style={{
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
            background: 'rgba(255, 255, 255, 0.2)',
            borderRadius: '16px',
            padding: '12px',
            marginBottom: '12px'
          }}>
            <Building2 size={36} color="white" />
          </div>
          <h1 style={{ fontSize: '24px', fontWeight: '800', letterSpacing: '-0.02em', margin: 0 }}>
            PlayNepal Web Portal
          </h1>
          <p style={{ margin: '6px 0 0', opacity: 0.85, fontSize: '14px' }}>
            Venue Management, Tournament Hub & Administration
          </p>
        </div>

        {/* Tab Selection */}
        <div style={{
          display: 'flex',
          borderBottom: '1px solid #e2e8f0',
          background: '#f8fafc'
        }}>
          <button
            type="button"
            onClick={() => { setActiveTab('owner'); setIsRegistering(false); setError(null); }}
            style={{
              flex: 1,
              padding: '14px 8px',
              borderBottom: activeTab === 'owner' ? '3px solid #10b981' : '3px solid transparent',
              background: activeTab === 'owner' ? 'white' : 'transparent',
              color: activeTab === 'owner' ? '#065f46' : '#64748b',
              fontWeight: 700,
              fontSize: '14px'
            }}
          >
            <Building2 size={18} />
            Venue Owner
          </button>
          <button
            type="button"
            onClick={() => { setActiveTab('admin'); setIsRegistering(false); setError(null); }}
            style={{
              flex: 1,
              padding: '14px 8px',
              borderBottom: activeTab === 'admin' ? '3px solid #10b981' : '3px solid transparent',
              background: activeTab === 'admin' ? 'white' : 'transparent',
              color: activeTab === 'admin' ? '#065f46' : '#64748b',
              fontWeight: 700,
              fontSize: '14px'
            }}
          >
            <Shield size={18} />
            Admin Portal
          </button>
        </div>

        <div className="login-card-body">
          {error && (
            <div style={{
              background: '#fef2f2',
              border: '1px solid #fecaca',
              color: '#b91c1c',
              padding: '12px 16px',
              borderRadius: '8px',
              fontSize: '14px',
              marginBottom: '20px',
              display: 'flex',
              alignItems: 'center',
              gap: '8px'
            }}>
              <AlertCircle size={18} />
              {error}
            </div>
          )}

          {activeTab === 'owner' && isRegistering ? (
            /* Registration Form */
            <form onSubmit={handleRegister}>
              <h3 style={{ fontSize: '18px', fontWeight: '700', marginBottom: '16px' }}>
                Register Venue Business
              </h3>

              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Your Full Name
                </label>
                <input
                  type="text"
                  placeholder="e.g. Ramesh Sharma"
                  value={fullName}
                  onChange={(e) => setFullName(e.target.value)}
                  required
                />
              </div>

              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Business / Venue Name
                </label>
                <input
                  type="text"
                  placeholder="e.g. Kathmandu Futsal Arena"
                  value={businessName}
                  onChange={(e) => setBusinessName(e.target.value)}
                  required
                />
              </div>

              <div className="form-grid-2">
                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Phone Number
                  </label>
                  <input
                    type="tel"
                    placeholder="+9779841..."
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    required
                  />
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Email Address
                  </label>
                  <input
                    type="email"
                    placeholder="owner@domain.com"
                    value={regEmail}
                    onChange={(e) => setRegEmail(e.target.value)}
                    required
                  />
                </div>
              </div>

              <div style={{ marginBottom: '20px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Password
                </label>
                <input
                  type="password"
                  placeholder="Create secure password"
                  value={regPassword}
                  onChange={(e) => setRegPassword(e.target.value)}
                  required
                />
              </div>

              <button
                type="submit"
                disabled={loading}
                className="btn-primary"
                style={{ width: '100%', padding: '12px', fontSize: '15px' }}
              >
                <UserPlus size={18} />
                {loading ? 'Registering...' : 'Register as Venue Owner'}
              </button>

              <p style={{ textAlign: 'center', fontSize: '14px', marginTop: '16px', color: '#64748b' }}>
                Already have an account?{' '}
                <a
                  href="#login"
                  onClick={(e) => { e.preventDefault(); setIsRegistering(false); }}
                  style={{ color: '#10b981', fontWeight: '700', textDecoration: 'none' }}
                >
                  Log in
                </a>
              </p>
            </form>
          ) : (
            /* Login Form */
            <form onSubmit={handleLogin}>
              <div style={{ marginBottom: '16px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Email Address
                </label>
                <input
                  type="email"
                  placeholder={activeTab === 'admin' ? 'admin@playnepal.com' : 'owner@playnepal.com'}
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                  required
                />
              </div>

              <div style={{ marginBottom: '20px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Password
                </label>
                <input
                  type="password"
                  placeholder="Enter your password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  required
                />
              </div>

              <button
                type="submit"
                disabled={loading}
                className="btn-primary"
                style={{ width: '100%', padding: '12px', fontSize: '15px' }}
              >
                <LogIn size={18} />
                {loading ? 'Authenticating...' : `Log In as ${activeTab === 'admin' ? 'Super Admin' : 'Venue Owner'}`}
              </button>

              {activeTab === 'owner' && (
                <p style={{ textAlign: 'center', fontSize: '14px', marginTop: '16px', color: '#64748b' }}>
                  New venue owner?{' '}
                  <a
                    href="#register"
                    onClick={(e) => { e.preventDefault(); setIsRegistering(true); }}
                    style={{ color: '#10b981', fontWeight: '700', textDecoration: 'none' }}
                  >
                    Register Business
                  </a>
                </p>
              )}
            </form>
          )}

          {/* Quick Demo Login Helpers */}
          <div style={{
            marginTop: '24px',
            paddingTop: '20px',
            borderTop: '1px solid #f1f5f9'
          }}>
            
            </div>
          </div>
        </div>
      </div>
  );
}
