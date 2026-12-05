import React, { useState, useEffect } from 'react';
import { Trophy, Building2, Shield, LogOut, User, Bell, Check, Calendar, Activity } from 'lucide-react';
import { apiFetch } from '../api';

export default function Navbar({ user, onLogout }) {
  const isOwner = user?.role === 'venue_owner';
  const isAdmin = user?.role === 'admin' || user?.role === 'super_admin';

  const [notifications, setNotifications] = useState([]);
  const [unreadCount, setUnreadCount] = useState(0);
  const [showDropdown, setShowDropdown] = useState(false);

  const fetchNotifications = async () => {
    try {
      const endpoint = isOwner ? '/notifications/owner' : '/notifications';
      const data = await apiFetch(endpoint);
      const list = data.notifications || [];
      setNotifications(list);
      setUnreadCount(list.filter((n) => !n.is_read).length);
    } catch (e) {
      // ignore in offline/initial mode
    }
  };

  useEffect(() => {
    if (user) {
      fetchNotifications();
      const interval = setInterval(fetchNotifications, 15000);
      return () => clearInterval(interval);
    }
  }, [user]);

  const markAsRead = async (id) => {
    try {
      await apiFetch(`/notifications/${id}/read`, { method: 'PUT' });
      setNotifications((prev) =>
        prev.map((n) => (n.notification_id === id ? { ...n, is_read: 1 } : n))
      );
      setUnreadCount((prev) => Math.max(0, prev - 1));
    } catch (e) {
      console.error(e);
    }
  };

  return (
    <header style={{
      background: '#0f172a',
      color: 'white',
      borderBottom: '1px solid #1e293b',
      position: 'sticky',
      top: 0,
      zIndex: 100,
    }}>
      <div className="navbar-inner">
        {/* Brand */}
        <div style={{ display: 'flex', alignItems: 'center', gap: '10px', minWidth: 0 }}>
          <div style={{
            background: 'linear-gradient(135deg, #10b981 0%, #059669 100%)',
            padding: '8px',
            borderRadius: '10px',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}>
            <Trophy size={22} color="white" />
          </div>
          <div>
            <div style={{ fontSize: '18px', fontWeight: '800', letterSpacing: '-0.02em', lineHeight: 1.2 }}>
              PlayNepal
            </div>
            <div style={{ fontSize: '11px', color: '#94a3b8', fontWeight: '600', textTransform: 'uppercase', letterSpacing: '0.05em' }}>
              {isOwner ? 'Venue Owner Hub' : 'Admin Control Panel'}
            </div>
          </div>
        </div>

        {/* User Info & Actions */}
        <div style={{ display: 'flex', alignItems: 'center', gap: '10px', flexShrink: 0 }}>
          {/* Notification Bell */}
          <div style={{ position: 'relative' }}>
            <button
              onClick={() => {
                setShowDropdown(!showDropdown);
                if (!showDropdown) fetchNotifications();
              }}
              style={{
                position: 'relative',
                background: '#1e293b',
                border: '1px solid #334155',
                color: '#cbd5e1',
                borderRadius: '50%',
                width: '38px',
                height: '38px',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                cursor: 'pointer',
              }}
              title="Notifications & Alerts"
            >
              <Bell size={18} />
              {unreadCount > 0 && (
                <span style={{
                  position: 'absolute',
                  top: '-4px',
                  right: '-4px',
                  background: '#ef4444',
                  color: 'white',
                  borderRadius: '10px',
                  padding: '2px 6px',
                  fontSize: '10px',
                  fontWeight: '800',
                  boxShadow: '0 2px 4px rgba(0,0,0,0.3)',
                }}>
                  {unreadCount}
                </span>
              )}
            </button>

            {/* Dropdown Menu */}
            {showDropdown && (
              <div className="notif-dropdown">
                <div style={{
                  padding: '12px 16px',
                  borderBottom: '1px solid #334155',
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                }}>
                  <div style={{ fontSize: '13px', fontWeight: '800', color: '#f8fafc' }}>
                    Notifications & Alerts
                  </div>
                  <span style={{ fontSize: '11px', color: '#94a3b8' }}>
                    {unreadCount} unread
                  </span>
                </div>

                <div style={{ maxHeight: '320px', overflowY: 'auto' }}>
                  {notifications.length === 0 ? (
                    <div style={{ padding: '24px', textAlign: 'center', color: '#94a3b8', fontSize: '13px' }}>
                      No notifications yet
                    </div>
                  ) : (
                    notifications.map((n) => (
                      <div
                        key={n.notification_id}
                        onClick={() => markAsRead(n.notification_id)}
                        style={{
                          padding: '12px 16px',
                          borderBottom: '1px solid #334155',
                          background: n.is_read ? 'transparent' : 'rgba(16, 185, 129, 0.08)',
                          cursor: 'pointer',
                          transition: 'background 0.2s',
                        }}
                      >
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '4px' }}>
                          <span style={{ fontSize: '13px', fontWeight: '700', color: n.is_read ? '#cbd5e1' : '#34d399' }}>
                            {n.title}
                          </span>
                          {!n.is_read && (
                            <span style={{ width: '8px', height: '8px', borderRadius: '50%', background: '#10b981' }} />
                          )}
                        </div>
                        <p style={{ margin: 0, fontSize: '12px', color: '#94a3b8', lineHeight: 1.4 }}>
                          {n.message}
                        </p>
                        <div style={{ fontSize: '10px', color: '#64748b', marginTop: '6px' }}>
                          {new Date(n.created_at).toLocaleDateString()} {new Date(n.created_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                        </div>
                      </div>
                    ))
                  )}
                </div>
              </div>
            )}
          </div>

          <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
            <div style={{
              width: '36px',
              height: '36px',
              borderRadius: '50%',
              background: '#334155',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              fontWeight: '700',
              fontSize: '14px',
              color: '#38bdf8'
            }}>
              {user?.fullName?.charAt(0) || <User size={18} />}
            </div>
            <div className="navbar-user-text">
              <div style={{ fontSize: '14px', fontWeight: '700' }}>
                {user?.fullName}
              </div>
              <span className={`badge ${isOwner ? 'badge-green' : 'badge-blue'}`} style={{ fontSize: '10px', padding: '2px 8px' }}>
                {isOwner ? 'Venue Owner' : 'Super Admin'}
              </span>
            </div>
          </div>

          <button
            onClick={onLogout}
            className="btn-outline"
            style={{
              borderColor: '#334155',
              color: '#cbd5e1',
              padding: '6px 12px',
              fontSize: '13px'
            }}
            title="Sign Out"
          >
            <LogOut size={15} />
            <span className="signout-label">Sign Out</span>
          </button>
        </div>
      </div>
    </header>
  );
}
