import React, { useState, useEffect } from 'react';
import { apiFetch } from '../api';
import {
  Shield,
  Users,
  Building2,
  Trophy,
  Calendar,
  Layers,
  Activity,
  CheckCircle,
  AlertTriangle,
  Search,
} from 'lucide-react';

export default function AdminDashboard({ user }) {
  const [stats, setStats] = useState(null);
  const [activeTab, setActiveTab] = useState('overview'); // 'overview' | 'users' | 'owners' | 'tournaments'

  // Users state
  const [usersList, setUsersList] = useState([]);
  const [userSearch, setUserSearch] = useState('');

  // Venue owners state
  const [ownersList, setOwnersList] = useState([]);

  // Tournaments state
  const [tournamentsList, setTournamentsList] = useState([]);

  const [loading, setLoading] = useState(false);

  useEffect(() => {
    fetchStats();
    fetchUsers();
    fetchOwners();
    fetchTournaments();
  }, []);

  const fetchStats = async () => {
    try {
      const data = await apiFetch('/admin/stats');
      setStats(data.stats);
    } catch (e) {
      console.error(e);
    }
  };

  const fetchUsers = async () => {
    try {
      const data = await apiFetch('/admin/users');
      setUsersList(data.users || []);
    } catch (e) {
      console.error(e);
    }
  };

  const fetchOwners = async () => {
    try {
      const data = await apiFetch('/admin/owners');
      setOwnersList(data.owners || []);
    } catch (e) {
      console.error(e);
    }
  };

  const fetchTournaments = async () => {
    try {
      const data = await apiFetch('/tournaments');
      setTournamentsList(data.tournaments || []);
    } catch (e) {
      console.error(e);
    }
  };

  const handleRoleChange = async (userId, newRole) => {
    try {
      await apiFetch(`/admin/users/${userId}/role`, {
        method: 'PUT',
        body: JSON.stringify({ role: newRole }),
      });
      fetchUsers();
      fetchStats();
    } catch (err) {
      alert(err.message);
    }
  };

  const handleOwnerStatus = async (ownerId, status) => {
    try {
      await apiFetch(`/admin/owners/${ownerId}/status`, {
        method: 'PUT',
        body: JSON.stringify({ status }),
      });
      fetchOwners();
    } catch (err) {
      alert(err.message);
    }
  };

  const filteredUsers = usersList.filter(
    (u) =>
      u.full_name?.toLowerCase().includes(userSearch.toLowerCase()) ||
      u.email?.toLowerCase().includes(userSearch.toLowerCase()) ||
      u.phone?.includes(userSearch)
  );

  return (
    <div className="dashboard-container">
      {/* Header */}
      <div
        className="welcome-banner"
        style={{
          background: 'linear-gradient(135deg, #1e293b 0%, #0f172a 100%)',
        }}
      >
        <div>
          <div style={{ display: 'inline-flex', alignItems: 'center', gap: '6px', background: 'rgba(56, 189, 248, 0.2)', padding: '4px 10px', borderRadius: '20px', fontSize: '12px', fontWeight: '700', marginBottom: '8px', color: '#38bdf8' }}>
            <Shield size={14} /> Master Administrator
          </div>
          <h2>
            PlayNepal System Administration
          </h2>
          <p style={{ margin: '4px 0 0', opacity: 0.8, fontSize: '14px' }}>
            Platform metrics, user role governance, venue oversight, and tournament administration.
          </p>
        </div>
      </div>

      {/* KPI Stats Cards */}
      <div className="kpi-grid">
        <div style={{ background: 'white', padding: '20px', borderRadius: '14px', border: '1px solid #e2e8f0', boxShadow: 'var(--shadow-sm)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px', color: '#64748b', fontSize: '13px', fontWeight: '700', marginBottom: '8px' }}>
            <Users size={16} color="#3b82f6" /> Mobile Players
          </div>
          <div style={{ fontSize: '28px', fontWeight: '800', color: '#0f172a' }}>
            {stats?.totalUsers ?? '...'}
          </div>
        </div>

        <div style={{ background: 'white', padding: '20px', borderRadius: '14px', border: '1px solid #e2e8f0', boxShadow: 'var(--shadow-sm)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px', color: '#64748b', fontSize: '13px', fontWeight: '700', marginBottom: '8px' }}>
            <Building2 size={16} color="#10b981" /> Venue Partners
          </div>
          <div style={{ fontSize: '28px', fontWeight: '800', color: '#0f172a' }}>
            {stats?.totalVenueOwners ?? '...'}
          </div>
        </div>

        <div style={{ background: 'white', padding: '20px', borderRadius: '14px', border: '1px solid #e2e8f0', boxShadow: 'var(--shadow-sm)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px', color: '#64748b', fontSize: '13px', fontWeight: '700', marginBottom: '8px' }}>
            <Layers size={16} color="#f59e0b" /> Venues / Courts
          </div>
          <div style={{ fontSize: '28px', fontWeight: '800', color: '#0f172a' }}>
            {stats?.totalVenues ?? '...'}{' '}
            <span style={{ fontSize: '15px', color: '#64748b', fontWeight: '600' }}>({stats?.totalCourts || 0} courts)</span>
          </div>
        </div>

        <div style={{ background: 'white', padding: '20px', borderRadius: '14px', border: '1px solid #e2e8f0', boxShadow: 'var(--shadow-sm)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px', color: '#64748b', fontSize: '13px', fontWeight: '700', marginBottom: '8px' }}>
            <Trophy size={16} color="#8b5cf6" /> Tournaments
          </div>
          <div style={{ fontSize: '28px', fontWeight: '800', color: '#0f172a' }}>
            {stats?.totalTournaments ?? '...'}
          </div>
        </div>

        <div style={{ background: 'white', padding: '20px', borderRadius: '14px', border: '1px solid #e2e8f0', boxShadow: 'var(--shadow-sm)' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '10px', color: '#64748b', fontSize: '13px', fontWeight: '700', marginBottom: '8px' }}>
            <Calendar size={16} color="#ec4899" /> Court Bookings
          </div>
          <div style={{ fontSize: '28px', fontWeight: '800', color: '#0f172a' }}>
            {stats?.totalBookings ?? '...'}
          </div>
        </div>
      </div>

      {/* Tabs */}
      <div className="tabs-bar">
        <button
          onClick={() => setActiveTab('overview')}
          className="tab-btn"
          style={{
            borderBottom: activeTab === 'overview' ? '3px solid #3b82f6' : '3px solid transparent',
            color: activeTab === 'overview' ? '#1d4ed8' : '#64748b',
          }}
        >
          <Activity size={18} /> User Governance ({usersList.length})
        </button>

        <button
          onClick={() => setActiveTab('owners')}
          className="tab-btn"
          style={{
            borderBottom: activeTab === 'owners' ? '3px solid #3b82f6' : '3px solid transparent',
            color: activeTab === 'owners' ? '#1d4ed8' : '#64748b',
          }}
        >
          <Building2 size={18} /> Venue Owners ({ownersList.length})
        </button>

        <button
          onClick={() => setActiveTab('tournaments')}
          className="tab-btn"
          style={{
            borderBottom: activeTab === 'tournaments' ? '3px solid #3b82f6' : '3px solid transparent',
            color: activeTab === 'tournaments' ? '#1d4ed8' : '#64748b',
          }}
        >
          <Trophy size={18} /> All Tournaments ({tournamentsList.length})
        </button>
      </div>

      {/* TAB 1: USERS GOVERNANCE */}
      {activeTab === 'overview' && (
        <div className="section-card">
          <div className="section-header">
            <h3 style={{ fontSize: '18px', fontWeight: '800', margin: 0 }}>
              Registered Mobile Players & Role Controls
            </h3>

            <div style={{ display: 'flex', alignItems: 'center', gap: '8px', flex: '1 1 240px', maxWidth: '320px' }}>
              <Search size={18} color="#94a3b8" style={{ flexShrink: 0 }} />
              <input
                type="text"
                placeholder="Search user by name, email..."
                value={userSearch}
                onChange={(e) => setUserSearch(e.target.value)}
              />
            </div>
          </div>

          <div className="table-container">
            <table>
              <thead>
                <tr>
                  <th>User ID</th>
                  <th>Full Name</th>
                  <th>Email</th>
                  <th>Phone</th>
                  <th>Joined At</th>
                  <th>Platform Role</th>
                  <th>Action</th>
                </tr>
              </thead>
              <tbody>
                {filteredUsers.map((u) => (
                  <tr key={u.user_id}>
                    <td>#{u.user_id}</td>
                    <td style={{ fontWeight: '700' }}>{u.full_name}</td>
                    <td>{u.email}</td>
                    <td>{u.phone || 'N/A'}</td>
                    <td>{new Date(u.created_at).toLocaleDateString()}</td>
                    <td>
                      <span className={`badge ${u.role === 'admin' ? 'badge-blue' : u.role === 'venue_owner' ? 'badge-green' : 'badge-amber'}`}>
                        {u.role}
                      </span>
                    </td>
                    <td>
                      <select
                        value={u.role}
                        onChange={(e) => handleRoleChange(u.user_id, e.target.value)}
                        style={{ fontSize: '12px', padding: '4px 8px', width: 'auto' }}
                      >
                        <option value="player">Player</option>
                        <option value="venue_owner">Venue Owner</option>
                        <option value="admin">Admin</option>
                      </select>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* TAB 2: VENUE OWNERS */}
      {activeTab === 'owners' && (
        <div className="section-card">
          <h3 style={{ fontSize: '18px', fontWeight: '800', marginBottom: '20px' }}>
            Venue Owner Accounts
          </h3>

          <div className="table-container">
            <table>
              <thead>
                <tr>
                  <th>Owner ID</th>
                  <th>Owner Name</th>
                  <th>Business / Arena Name</th>
                  <th>Email</th>
                  <th>Phone</th>
                  <th>Status</th>
                  <th>Action</th>
                </tr>
              </thead>
              <tbody>
                {ownersList.map((o) => (
                  <tr key={o.owner_id}>
                    <td>#{o.owner_id}</td>
                    <td style={{ fontWeight: '700' }}>{o.full_name}</td>
                    <td>{o.business_name || 'N/A'}</td>
                    <td>{o.email}</td>
                    <td>{o.phone}</td>
                    <td>
                      <span className={`badge ${o.status === 'active' ? 'badge-green' : 'badge-red'}`}>
                        {o.status}
                      </span>
                    </td>
                    <td>
                      {o.status === 'active' ? (
                        <button
                          onClick={() => handleOwnerStatus(o.owner_id, 'suspended')}
                          className="btn-danger"
                          style={{ fontSize: '11px', padding: '4px 8px' }}
                        >
                          Suspend
                        </button>
                      ) : (
                        <button
                          onClick={() => handleOwnerStatus(o.owner_id, 'active')}
                          className="btn-primary"
                          style={{ fontSize: '11px', padding: '4px 8px' }}
                        >
                          Activate
                        </button>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* TAB 3: ALL TOURNAMENTS */}
      {activeTab === 'tournaments' && (
        <div className="section-card">
          <h3 style={{ fontSize: '18px', fontWeight: '800', marginBottom: '20px' }}>
            All System Tournaments
          </h3>

          <div className="table-container">
            <table>
              <thead>
                <tr>
                  <th>ID</th>
                  <th>Tournament Name</th>
                  <th>Sport</th>
                  <th>Location</th>
                  <th>Date</th>
                  <th>Entry Fee</th>
                  <th>Creator</th>
                  <th>Teams</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                {tournamentsList.map((t) => (
                  <tr key={t.tournament_id}>
                    <td>#{t.tournament_id}</td>
                    <td style={{ fontWeight: '700' }}>{t.name}</td>
                    <td><span className="badge badge-green">{t.sport_type}</span></td>
                    <td>{t.location}</td>
                    <td>{t.tournament_date}</td>
                    <td style={{ fontWeight: '700', color: '#047857' }}>Rs. {t.entry_fee}</td>
                    <td>{t.creator_type} (#{t.creator_id})</td>
                    <td>{t.registered_teams_count || 0} / {t.max_teams}</td>
                    <td>
                      <span className={`badge ${t.status === 'upcoming' ? 'badge-blue' : 'badge-amber'}`}>
                        {t.status}
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}
