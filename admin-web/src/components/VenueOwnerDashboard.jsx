import React, { useState, useEffect } from 'react';
import { apiFetch } from '../api';
import {
  Building2,
  Trophy,
  Calendar,
  Clock,
  Plus,
  Users,
  Check,
  X,
  MapPin,
  Phone,
  DollarSign,
  AlertCircle,
  Eye,
  Sparkles,
} from 'lucide-react';

export default function VenueOwnerDashboard({ user }) {
  const [activeTab, setActiveTab] = useState('venues'); // 'venues' | 'slots' | 'tournaments'

  // Venues State
  const [venues, setVenues] = useState([]);
  const [selectedVenue, setSelectedVenue] = useState(null);
  const [showAddVenue, setShowAddVenue] = useState(false);
  const [showAddCourt, setShowAddCourt] = useState(false);

  // New Venue Form State
  const [venueName, setVenueName] = useState('');
  const [venueLocation, setVenueLocation] = useState('');
  const [venueContact, setVenueContact] = useState(user?.phone || '');
  const [openingTime, setOpeningTime] = useState('06:00:00');
  const [closingTime, setClosingTime] = useState('22:00:00');
  const [venueDescription, setVenueDescription] = useState('');
  const [venueImageUrl, setVenueImageUrl] = useState('');
  const [venueImageFile, setVenueImageFile] = useState(null);

  // New Court Form State
  const [courtName, setCourtName] = useState('');
  const [sportType, setSportType] = useState('Futsal');
  const [pricePerHour, setPricePerHour] = useState('1400');

  // Slots State
  const [selectedCourt, setSelectedCourt] = useState(null);
  const [slotDate, setSlotDate] = useState(new Date().toISOString().split('T')[0]);
  const [courtSlots, setCourtSlots] = useState([]);
  const [venueBookings, setVenueBookings] = useState([]);

  // Tournaments State
  const [myTournaments, setMyTournaments] = useState([]);
  const [showCreateTourn, setShowCreateTourn] = useState(false);
  const [tournName, setTournName] = useState('');
  const [tournSport, setTournSport] = useState('Futsal');
  const [tournLocation, setTournLocation] = useState('');
  const [tournDate, setTournDate] = useState('');
  const [tournDeadline, setTournDeadline] = useState('');
  const [tournFee, setTournFee] = useState('5000');
  const [tournEsewaPhone, setTournEsewaPhone] = useState(
    (user?.phone || '').replace(/^\+?977/, '') || '9765833867'
  );
  const [tournMaxTeams, setTournMaxTeams] = useState('16');
  const [tournDescription, setTournDescription] = useState('');
  const [tournBannerUrl, setTournBannerUrl] = useState('');
  const [tournBannerFile, setTournBannerFile] = useState(null);

  // Tournament Registrations Modal State
  const [inspectTourn, setInspectTourn] = useState(null);
  const [registrations, setRegistrations] = useState([]);

  const [loading, setLoading] = useState(false);
  const [message, setMessage] = useState(null);

  // Load venues and tournaments on mount
  useEffect(() => {
    fetchVenues();
    fetchTournaments();
  }, []);

  const fetchVenues = async () => {
    try {
      const data = await apiFetch('/venues/mine');
      setVenues(data.venues || []);
      if (data.venues?.length > 0 && !selectedVenue) {
        loadVenueDetails(data.venues[0].venue_id);
      }
    } catch (e) {
      console.error(e);
    }
  };

  const loadVenueDetails = async (venueId) => {
    try {
      const data = await apiFetch(`/venues/${venueId}`);
      setSelectedVenue(data.venue);
      if (data.venue.courts?.length > 0) {
        setSelectedCourt(data.venue.courts[0]);
        fetchSlots(data.venue.courts[0].court_id, slotDate);
      }
      fetchVenueBookings(venueId);
    } catch (e) {
      console.error(e);
    }
  };

  const fetchSlots = async (courtId, date) => {
    try {
      const data = await apiFetch(`/bookings/courts/${courtId}/slots?date=${date}`);
      setCourtSlots(data.slots || []);
    } catch (e) {
      console.error(e);
    }
  };

  const fetchVenueBookings = async (venueId) => {
    try {
      const data = await apiFetch(`/bookings/venues/${venueId}`);
      setVenueBookings(data.bookings || []);
    } catch (e) {
      console.error(e);
    }
  };

  const fetchTournaments = async () => {
    try {
      const data = await apiFetch('/tournaments/mine');
      setMyTournaments(data.tournaments || []);
    } catch (e) {
      console.error(e);
    }
  };

  // Create Venue
  const handleCreateVenue = async (e) => {
    e.preventDefault();
    setLoading(true);
    try {
      const formData = new FormData();
      formData.append('name', venueName);
      formData.append('location', venueLocation);
      formData.append('contact', venueContact);
      formData.append('openingTime', openingTime);
      formData.append('closingTime', closingTime);
      formData.append('description', venueDescription);
      if (venueImageFile) {
        formData.append('image', venueImageFile);
      } else if (venueImageUrl) {
        formData.append('imageUrl', venueImageUrl);
      }

      await apiFetch('/venues', {
        method: 'POST',
        body: formData,
      });

      setMessage('Venue successfully created!');
      setShowAddVenue(false);
      setVenueName('');
      setVenueLocation('');
      setVenueDescription('');
      setVenueImageUrl('');
      setVenueImageFile(null);
      await fetchVenues();
    } catch (err) {
      alert(err.message);
    } finally {
      setLoading(false);
    }
  };

  // Add Court
  const handleAddCourt = async (e) => {
    e.preventDefault();
    if (!selectedVenue) return;
    setLoading(true);
    try {
      await apiFetch(`/venues/${selectedVenue.venue_id}/courts`, {
        method: 'POST',
        body: JSON.stringify({
          name: courtName,
          sportType,
          pricePerHour: parseFloat(pricePerHour),
        }),
      });

      setShowAddCourt(false);
      setCourtName('');
      loadVenueDetails(selectedVenue.venue_id);
    } catch (err) {
      alert(err.message);
    } finally {
      setLoading(false);
    }
  };

  // Generate Slots
  const handleGenerateSlots = async () => {
    if (!selectedCourt) return;
    setLoading(true);
    try {
      const startH = parseInt(selectedVenue.opening_time?.split(':')[0] || '6');
      const endH = parseInt(selectedVenue.closing_time?.split(':')[0] || '22');

      await apiFetch(`/bookings/courts/${selectedCourt.court_id}/slots/generate`, {
        method: 'POST',
        body: JSON.stringify({
          slotDate,
          startHour: startH,
          endHour: endH,
        }),
      });

      await fetchSlots(selectedCourt.court_id, slotDate);
      alert(`Slots generated successfully for ${slotDate}!`);
    } catch (err) {
      alert(err.message);
    } finally {
      setLoading(false);
    }
  };

  // Create Tournament
  const handleCreateTournament = async (e) => {
    e.preventDefault();
    setLoading(true);
    try {
      const formData = new FormData();
      formData.append('name', tournName);
      formData.append('sportType', tournSport);
      formData.append('location', tournLocation || (selectedVenue?.location || 'Kathmandu'));
      formData.append('tournamentDate', tournDate);
      formData.append('regDeadline', tournDeadline);
      formData.append('entryFee', tournFee);
      formData.append('esewaPhone', tournEsewaPhone);
      formData.append('maxTeams', tournMaxTeams);
      formData.append('description', tournDescription);
      if (selectedVenue) {
        formData.append('venueId', selectedVenue.venue_id);
      }
      if (tournBannerFile) {
        formData.append('banner', tournBannerFile);
      } else if (tournBannerUrl) {
        formData.append('bannerUrl', tournBannerUrl);
      }

      await apiFetch('/tournaments', {
        method: 'POST',
        body: formData,
      });

      alert('Tournament created successfully! Visible immediately in the mobile app.');
      setShowCreateTourn(false);
      setTournName('');
      setTournDate('');
      setTournDeadline('');
      setTournDescription('');
      setTournBannerUrl('');
      setTournBannerFile(null);
      fetchTournaments();
    } catch (err) {
      alert(err.message);
    } finally {
      setLoading(false);
    }
  };

  // View Tournament Registrations
  const openRegistrations = async (tourn) => {
    setInspectTourn(tourn);
    try {
      const data = await apiFetch(`/tournaments/${tourn.tournament_id}/registrations`);
      setRegistrations(data.registrations || []);
    } catch (e) {
      console.error(e);
    }
  };

  const handleUpdateRegStatus = async (regId, status) => {
    try {
      await apiFetch(`/tournaments/${inspectTourn.tournament_id}/registrations/${regId}`, {
        method: 'PUT',
        body: JSON.stringify({ status }),
      });
      openRegistrations(inspectTourn);
    } catch (err) {
      alert(err.message);
    }
  };

  return (
    <div className="dashboard-container">
      {/* Welcome Banner */}
      <div
        className="welcome-banner"
        style={{
          background: 'linear-gradient(135deg, #064e3b 0%, #047857 100%)',
        }}
      >
        <div>
          <div style={{ display: 'inline-flex', alignItems: 'center', gap: '6px', background: 'rgba(255,255,255,0.15)', padding: '4px 10px', borderRadius: '20px', fontSize: '12px', fontWeight: '700', marginBottom: '8px' }}>
            <Sparkles size={14} /> PlayNepal Venue Partner
          </div>
          <h2>
            Welcome, {user?.fullName}!
          </h2>
          <p style={{ margin: '4px 0 0', opacity: 0.9, fontSize: '14px' }}>
            Manage your sports venues, court slots, player bookings, and host tournaments.
          </p>
        </div>

        <div className="welcome-actions">
          <button
            onClick={() => setShowAddVenue(true)}
            className="btn-primary"
            style={{ background: 'white', color: '#064e3b', fontWeight: '700' }}
          >
            <Plus size={16} /> Add Venue
          </button>
          <button
            onClick={() => setShowCreateTourn(true)}
            className="btn-primary"
            style={{ background: '#10b981', color: 'white', fontWeight: '700' }}
          >
            <Trophy size={16} /> Host Tournament
          </button>
        </div>
      </div>

      {/* Navigation Tabs */}
      <div className="tabs-bar">
        <button
          onClick={() => setActiveTab('venues')}
          className="tab-btn"
          style={{
            borderBottom: activeTab === 'venues' ? '3px solid #10b981' : '3px solid transparent',
            color: activeTab === 'venues' ? '#047857' : '#64748b',
          }}
        >
          <Building2 size={18} /> My Venues & Courts ({venues.length})
        </button>

        <button
          onClick={() => setActiveTab('slots')}
          className="tab-btn"
          style={{
            borderBottom: activeTab === 'slots' ? '3px solid #10b981' : '3px solid transparent',
            color: activeTab === 'slots' ? '#047857' : '#64748b',
          }}
        >
          <Calendar size={18} /> Slots & Live Bookings
        </button>

        <button
          onClick={() => setActiveTab('tournaments')}
          className="tab-btn"
          style={{
            borderBottom: activeTab === 'tournaments' ? '3px solid #10b981' : '3px solid transparent',
            color: activeTab === 'tournaments' ? '#047857' : '#64748b',
          }}
        >
          <Trophy size={18} /> My Tournaments ({myTournaments.length})
        </button>
      </div>

      {/* TAB 1: VENUES & COURTS */}
      {activeTab === 'venues' && (
        <div>
          {venues.length === 0 ? (
            <div style={{
              background: 'white',
              borderRadius: '16px',
              padding: '48px 24px',
              textAlign: 'center',
              border: '1px solid #e2e8f0'
            }}>
              <Building2 size={48} color="#94a3b8" style={{ marginBottom: '12px' }} />
              <h3 style={{ fontSize: '18px', fontWeight: '700' }}>No Venues Added Yet</h3>
              <p style={{ color: '#64748b', maxWidth: '400px', margin: '8px auto 20px' }}>
                Start by registering your sports facility. Add courts and publish your venue so players can book online.
              </p>
              <button onClick={() => setShowAddVenue(true)} className="btn-primary">
                <Plus size={16} /> Register First Venue
              </button>
            </div>
          ) : (
            <div className="split-layout">
              {/* Venue Selector Card */}
              <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
                <h3 style={{ fontSize: '16px', fontWeight: '700', color: '#334155' }}>
                  Select Venue
                </h3>
                {venues.map((v) => (
                  <div
                    key={v.venue_id}
                    onClick={() => loadVenueDetails(v.venue_id)}
                    style={{
                      background: 'white',
                      borderRadius: '12px',
                      padding: '16px',
                      border: selectedVenue?.venue_id === v.venue_id ? '2px solid #10b981' : '1px solid #e2e8f0',
                      cursor: 'pointer',
                      transition: 'all 0.2s',
                      boxShadow: selectedVenue?.venue_id === v.venue_id ? '0 4px 12px rgba(16, 185, 129, 0.15)' : 'none'
                    }}
                  >
                    <div style={{ display: 'flex', gap: '12px' }}>
                      <img
                        src={v.image_url?.startsWith('/uploads') ? v.image_url : (v.image_url || 'https://images.unsplash.com/photo-1574629810360-7efbbe195018?auto=format&fit=crop&w=400&q=80')}
                        alt={v.name}
                        style={{ width: '64px', height: '64px', borderRadius: '8px', objectFit: 'cover' }}
                      />
                      <div style={{ flex: 1 }}>
                        <h4 style={{ fontSize: '15px', fontWeight: '700', margin: '0 0 4px' }}>
                          {v.name}
                        </h4>
                        <p style={{ fontSize: '12px', color: '#64748b', margin: '0 0 4px', display: 'flex', alignItems: 'center', gap: '4px' }}>
                          <MapPin size={13} /> {v.location}
                        </p>
                        <span className="badge badge-green" style={{ fontSize: '11px' }}>
                          {v.total_courts || 0} Courts
                        </span>
                      </div>
                    </div>
                  </div>
                ))}
              </div>

              {/* Selected Venue Details & Courts */}
              {selectedVenue && (
                <div className="section-card">
                  <div className="section-header">
                    <div style={{ flex: 1, minWidth: '200px' }}>
                      <h3 style={{ fontSize: '20px', fontWeight: '800', margin: '0 0 6px' }}>
                        {selectedVenue.name}
                      </h3>
                      <p className="venue-meta-row">
                        <span><MapPin size={14} style={{ verticalAlign: 'middle' }} /> {selectedVenue.location}</span>
                        <span><Phone size={14} style={{ verticalAlign: 'middle' }} /> {selectedVenue.contact}</span>
                        <span><Clock size={14} style={{ verticalAlign: 'middle' }} /> {selectedVenue.opening_time} - {selectedVenue.closing_time}</span>
                      </p>
                    </div>

                    <button onClick={() => setShowAddCourt(true)} className="btn-primary" style={{ fontSize: '13px' }}>
                      <Plus size={16} /> Add Court
                    </button>
                  </div>

                  {selectedVenue.image_url && (
                    <img
                      src={selectedVenue.image_url.startsWith('/uploads') ? selectedVenue.image_url : selectedVenue.image_url}
                      alt={selectedVenue.name}
                      style={{ width: '100%', height: '220px', borderRadius: '12px', objectFit: 'cover', marginBottom: '20px' }}
                    />
                  )}

                  <p style={{ color: '#475569', fontSize: '14px', lineHeight: 1.6, marginBottom: '24px' }}>
                    {selectedVenue.description}
                  </p>

                  {/* Courts List */}
                  <h4 style={{ fontSize: '16px', fontWeight: '700', marginBottom: '14px' }}>
                    Courts & Hourly Rates
                  </h4>

                  {selectedVenue.courts?.length === 0 ? (
                    <div style={{ background: '#f8fafc', padding: '24px', borderRadius: '12px', textAlign: 'center', color: '#64748b' }}>
                      No courts added to this venue yet. Click "Add Court" above.
                    </div>
                  ) : (
                    <div className="courts-grid">
                      {selectedVenue.courts?.map((c) => (
                        <div
                          key={c.court_id}
                          style={{
                            border: '1px solid #e2e8f0',
                            borderRadius: '12px',
                            padding: '16px',
                            background: '#fbfcfe'
                          }}
                        >
                          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '8px' }}>
                            <span className="badge badge-blue">{c.sport_type}</span>
                            <span style={{ fontSize: '16px', fontWeight: '800', color: '#047857' }}>
                              Rs. {c.price_per_hour}/hr
                            </span>
                          </div>
                          <h5 style={{ fontSize: '15px', fontWeight: '700', margin: '0 0 10px' }}>
                            {c.name}
                          </h5>
                          <button
                            onClick={() => {
                              setSelectedCourt(c);
                              setActiveTab('slots');
                              fetchSlots(c.court_id, slotDate);
                            }}
                            className="btn-outline"
                            style={{ width: '100%', fontSize: '12px' }}
                          >
                            <Calendar size={14} /> Manage Slots
                          </button>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              )}
            </div>
          )}
        </div>
      )}

      {/* TAB 2: SLOTS & BOOKINGS */}
      {activeTab === 'slots' && (
        <div>
          {/* Controls Bar */}
          <div className="controls-bar">
            <div className="controls-fields">
              <div style={{ minWidth: '180px', flex: '1 1 200px' }}>
                <label style={{ display: 'block', fontSize: '12px', fontWeight: '700', color: '#64748b', marginBottom: '4px' }}>
                  Court
                </label>
                <select
                  value={selectedCourt?.court_id || ''}
                  onChange={(e) => {
                    const c = selectedVenue?.courts?.find(item => item.court_id === parseInt(e.target.value));
                    setSelectedCourt(c);
                    if (c) fetchSlots(c.court_id, slotDate);
                  }}
                >
                  {selectedVenue?.courts?.map((c) => (
                    <option key={c.court_id} value={c.court_id}>
                      {c.name} ({c.sport_type})
                    </option>
                  ))}
                </select>
              </div>

              <div style={{ minWidth: '160px', flex: '1 1 160px' }}>
                <label style={{ display: 'block', fontSize: '12px', fontWeight: '700', color: '#64748b', marginBottom: '4px' }}>
                  Schedule Date
                </label>
                <input
                  type="date"
                  value={slotDate}
                  onChange={(e) => {
                    setSlotDate(e.target.value);
                    if (selectedCourt) fetchSlots(selectedCourt.court_id, e.target.value);
                  }}
                />
              </div>
            </div>

            <button
              onClick={handleGenerateSlots}
              disabled={loading || !selectedCourt}
              className="btn-primary"
            >
              <Clock size={16} /> ⚡ Generate Daily Slots
            </button>
          </div>

          {/* Visual Time Slot Grid */}
          <div className="section-card" style={{ marginBottom: '24px' }}>
            <div className="section-header" style={{ marginBottom: '16px' }}>
              <h3 style={{ fontSize: '18px', fontWeight: '700', margin: 0 }}>
                Time Slots for {slotDate}
              </h3>
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: '12px', fontSize: '12px' }}>
                <span style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                  <span style={{ width: '12px', height: '12px', background: '#10b981', borderRadius: '3px' }} />
                  Available (Green)
                </span>
                <span style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                  <span style={{ width: '12px', height: '12px', background: '#ef4444', borderRadius: '3px' }} />
                  Booked by Player (Red)
                </span>
              </div>
            </div>

            {courtSlots.length === 0 ? (
              <div style={{ textAlign: 'center', padding: '36px', color: '#64748b' }}>
                No slots generated for this date yet. Click "Generate Daily Slots" above.
              </div>
            ) : (
              <div className="slots-grid">
                {courtSlots.map((s) => {
                  const isAvailable = s.is_available === 1;
                  return (
                    <div
                      key={s.slot_id}
                      style={{
                        padding: '14px',
                        borderRadius: '10px',
                        background: isAvailable ? '#ecfdf5' : '#fef2f2',
                        border: isAvailable ? '1px solid #a7f3d0' : '1px solid #fecaca',
                        textAlign: 'center'
                      }}
                    >
                      <div style={{ fontSize: '14px', fontWeight: '800', color: isAvailable ? '#065f46' : '#991b1b' }}>
                        {s.start_time.slice(0, 5)} - {s.end_time.slice(0, 5)}
                      </div>
                      <div style={{ fontSize: '12px', marginTop: '4px', fontWeight: '600', color: isAvailable ? '#059669' : '#dc2626' }}>
                        {isAvailable ? 'AVAILABLE' : `BOOKED (${s.booked_by_name || 'Player'})`}
                      </div>
                    </div>
                  );
                })}
              </div>
            )}
          </div>

          {/* Bookings Table */}
          <div className="section-card">
            <h3 style={{ fontSize: '18px', fontWeight: '700', marginBottom: '16px' }}>
              Recent Venue Bookings
            </h3>
            {venueBookings.length === 0 ? (
              <p style={{ color: '#64748b', margin: 0 }}>No bookings recorded yet for this venue.</p>
            ) : (
              <div className="table-container">
                <table>
                  <thead>
                    <tr>
                      <th>Booking ID</th>
                      <th>Customer Name</th>
                      <th>Phone</th>
                      <th>Court</th>
                      <th>Date & Time</th>
                      <th>Amount</th>
                      <th>Payment / eSewa</th>
                      <th>Status</th>
                    </tr>
                  </thead>
                  <tbody>
                    {venueBookings.map((b) => (
                      <tr key={b.booking_id}>
                        <td>#{b.booking_id}</td>
                        <td style={{ fontWeight: '700' }}>{b.customer_name}</td>
                        <td>{b.customer_phone || 'N/A'}</td>
                        <td>{b.court_name} ({b.sport_type})</td>
                        <td>{b.slot_date} ({b.start_time.slice(0, 5)} - {b.end_time.slice(0, 5)})</td>
                        <td style={{ fontWeight: '700', color: '#047857' }}>Rs. {b.total_amount}</td>
                        <td>
                          {b.payment_method === 'esewa' || b.transaction_id ? (
                            <div>
                              <span className="badge badge-green" style={{ fontSize: '11px', display: 'inline-flex', alignItems: 'center', gap: '4px' }}>
                                ✓ eSewa Paid
                              </span>
                              {b.transaction_id && (
                                <div style={{ fontSize: '10px', color: '#64748b', fontFamily: 'monospace', marginTop: '2px' }}>
                                  {b.transaction_id}
                                </div>
                              )}
                            </div>
                          ) : (
                            <span className="badge badge-amber" style={{ fontSize: '11px' }}>
                              {b.payment_status || 'On-Premises'}
                            </span>
                          )}
                        </td>
                        <td>
                          <span className={`badge ${b.status === 'confirmed' ? 'badge-green' : 'badge-red'}`}>
                            {b.status}
                          </span>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        </div>
      )}

      {/* TAB 3: TOURNAMENTS */}
      {activeTab === 'tournaments' && (
        <div>
          <div className="section-header">
            <div>
              <h3 style={{ fontSize: '20px', fontWeight: '800', margin: 0 }}>
                Tournaments Hosted by You
              </h3>
              <p style={{ color: '#64748b', fontSize: '14px', margin: '4px 0 0' }}>
                Published tournaments appear instantly in the mobile application for players to register.
              </p>
            </div>
            <button onClick={() => setShowCreateTourn(true)} className="btn-primary">
              <Plus size={16} /> Create Tournament
            </button>
          </div>

          {myTournaments.length === 0 ? (
            <div className="section-card" style={{ padding: '48px 24px', textAlign: 'center' }}>
              <Trophy size={48} color="#94a3b8" style={{ marginBottom: '12px' }} />
              <h3 style={{ fontSize: '18px', fontWeight: '700' }}>No Tournaments Hosted Yet</h3>
              <p style={{ color: '#64748b', maxWidth: '400px', margin: '8px auto 20px' }}>
                Host your first championship or tournament to attract sports lovers across Kathmandu.
              </p>
              <button onClick={() => setShowCreateTourn(true)} className="btn-primary">
                <Plus size={16} /> Create Tournament
              </button>
            </div>
          ) : (
            <div className="cards-grid">
              {myTournaments.map((t) => (
                <div
                  key={t.tournament_id}
                  style={{
                    background: 'white',
                    borderRadius: '16px',
                    border: '1px solid #e2e8f0',
                    overflow: 'hidden',
                    boxShadow: 'var(--shadow-sm)'
                  }}
                >
                  <img
                    src={t.banner_url?.startsWith('/uploads') ? t.banner_url : (t.banner_url || 'https://images.unsplash.com/photo-1518091043644-c1d4457512c6?auto=format&fit=crop&w=800&q=80')}
                    alt={t.name}
                    style={{ width: '100%', height: '160px', objectFit: 'cover' }}
                  />

                  <div style={{ padding: '20px' }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '8px' }}>
                      <span className="badge badge-green">{t.sport_type}</span>
                      <span style={{ fontSize: '15px', fontWeight: '800', color: '#047857' }}>
                        Fee: Rs. {t.entry_fee}
                      </span>
                    </div>

                    <h4 style={{ fontSize: '17px', fontWeight: '800', margin: '0 0 8px' }}>
                      {t.name}
                    </h4>

                    <p style={{ fontSize: '13px', color: '#64748b', margin: '0 0 6px', display: 'flex', alignItems: 'center', gap: '6px' }}>
                      <Calendar size={14} /> Match Date: {t.tournament_date}
                    </p>
                    <p style={{ fontSize: '13px', color: '#64748b', margin: '0 0 6px', display: 'flex', alignItems: 'center', gap: '6px' }}>
                      <Clock size={14} /> Reg Deadline: {t.reg_deadline}
                    </p>
                    {parseFloat(t.entry_fee) > 0 && (
                      <p style={{ fontSize: '13px', color: '#047857', fontWeight: '600', margin: '0 0 16px', display: 'flex', alignItems: 'center', gap: '6px' }}>
                        <Phone size={14} /> eSewa ID: {t.esewa_phone || '9765833867'}
                      </p>
                    )}

                    <div style={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      paddingTop: '14px',
                      borderTop: '1px solid #f1f5f9'
                    }}>
                      <div style={{ fontSize: '13px', fontWeight: '700', color: '#334155' }}>
                        Teams: {t.registered_teams_count || 0} / {t.max_teams}
                      </div>

                      <button
                        onClick={() => openRegistrations(t)}
                        className="btn-outline"
                        style={{ fontSize: '12px', padding: '6px 12px' }}
                      >
                        <Eye size={14} /> View Teams ({t.registered_teams_count || 0})
                      </button>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* MODAL: ADD VENUE */}
      {showAddVenue && (
        <div className="modal-overlay">
          <div className="modal-content">
            <div className="modal-header">
              <h3 style={{ fontSize: '18px', fontWeight: '800', margin: 0 }}>Register New Sports Venue</h3>
              <button onClick={() => setShowAddVenue(false)} className="btn-outline" style={{ padding: '4px' }}>
                <X size={18} />
              </button>
            </div>

            <form onSubmit={handleCreateVenue}>
              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Venue Name *
                </label>
                <input
                  type="text"
                  placeholder="e.g. Lalitpur Sports Ground & Futsal"
                  value={venueName}
                  onChange={(e) => setVenueName(e.target.value)}
                  required
                />
              </div>

              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Location Address *
                </label>
                <input
                  type="text"
                  placeholder="e.g. Kumaripati, Lalitpur"
                  value={venueLocation}
                  onChange={(e) => setVenueLocation(e.target.value)}
                  required
                />
              </div>

              <div className="form-grid-2">
                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Contact Phone *
                  </label>
                  <input
                    type="tel"
                    placeholder="+977..."
                    value={venueContact}
                    onChange={(e) => setVenueContact(e.target.value)}
                    required
                  />
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Operating Hours
                  </label>
                  <div style={{ display: 'flex', gap: '4px' }}>
                    <input
                      type="time"
                      value={openingTime}
                      onChange={(e) => setOpeningTime(e.target.value)}
                    />
                    <input
                      type="time"
                      value={closingTime}
                      onChange={(e) => setClosingTime(e.target.value)}
                    />
                  </div>
                </div>
              </div>

              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Venue Photo (Upload file or enter URL)
                </label>
                <input
                  type="file"
                  accept="image/*"
                  onChange={(e) => setVenueImageFile(e.target.files[0])}
                  style={{ marginBottom: '6px' }}
                />
                <input
                  type="url"
                  placeholder="Or enter image URL (https://...)"
                  value={venueImageUrl}
                  onChange={(e) => setVenueImageUrl(e.target.value)}
                />
              </div>

              <div style={{ marginBottom: '20px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Description & Facilities
                </label>
                <textarea
                  rows="3"
                  placeholder="Describe turf quality, parking, showers, changing rooms..."
                  value={venueDescription}
                  onChange={(e) => setVenueDescription(e.target.value)}
                />
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '10px' }}>
                <button type="button" onClick={() => setShowAddVenue(false)} className="btn-secondary">
                  Cancel
                </button>
                <button type="submit" disabled={loading} className="btn-primary">
                  {loading ? 'Saving...' : 'Register Venue'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* MODAL: ADD COURT */}
      {showAddCourt && (
        <div className="modal-overlay">
          <div className="modal-content" style={{ maxWidth: '440px' }}>
            <div className="modal-header">
              <h3 style={{ fontSize: '18px', fontWeight: '800', margin: 0 }}>Add Court to {selectedVenue?.name}</h3>
              <button onClick={() => setShowAddCourt(false)} className="btn-outline" style={{ padding: '4px' }}>
                <X size={18} />
              </button>
            </div>

            <form onSubmit={handleAddCourt}>
              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Court Name *
                </label>
                <input
                  type="text"
                  placeholder="e.g. Main Turf (Court 1)"
                  value={courtName}
                  onChange={(e) => setCourtName(e.target.value)}
                  required
                />
              </div>

              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Sport Type *
                </label>
                <select value={sportType} onChange={(e) => setSportType(e.target.value)}>
                  <option value="Futsal">Futsal</option>
                  <option value="Badminton">Badminton</option>
                  <option value="Basketball">Basketball</option>
                  <option value="Cricket">Cricket (Nets)</option>
                  <option value="Football">Football</option>
                  <option value="Volleyball">Volleyball</option>
                </select>
              </div>

              <div style={{ marginBottom: '20px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Price Per Hour (NPR) *
                </label>
                <input
                  type="number"
                  placeholder="1400"
                  value={pricePerHour}
                  onChange={(e) => setPricePerHour(e.target.value)}
                  required
                />
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '10px' }}>
                <button type="button" onClick={() => setShowAddCourt(false)} className="btn-secondary">
                  Cancel
                </button>
                <button type="submit" disabled={loading} className="btn-primary">
                  {loading ? 'Adding...' : 'Add Court'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* MODAL: CREATE TOURNAMENT */}
      {showCreateTourn && (
        <div className="modal-overlay">
          <div className="modal-content">
            <div className="modal-header">
              <h3 style={{ fontSize: '18px', fontWeight: '800', margin: 0 }}>Create Tournament</h3>
              <button onClick={() => setShowCreateTourn(false)} className="btn-outline" style={{ padding: '4px' }}>
                <X size={18} />
              </button>
            </div>

            <form onSubmit={handleCreateTournament}>
              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Tournament Title *
                </label>
                <input
                  type="text"
                  placeholder="e.g. Kathmandu Valley Cup 2026"
                  value={tournName}
                  onChange={(e) => setTournName(e.target.value)}
                  required
                />
              </div>

              <div className="form-grid-2">
                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Sport Type *
                  </label>
                  <select value={tournSport} onChange={(e) => setTournSport(e.target.value)}>
                    <option value="Futsal">Futsal</option>
                    <option value="Football">Football</option>
                    <option value="Cricket">Cricket</option>
                    <option value="Basketball">Basketball</option>
                    <option value="Volleyball">Volleyball</option>
                    <option value="Badminton">Badminton</option>
                  </select>
                </div>

                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Max Teams
                  </label>
                  <input
                    type="number"
                    value={tournMaxTeams}
                    onChange={(e) => setTournMaxTeams(e.target.value)}
                  />
                </div>
              </div>

              <div className="form-grid-2">
                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Tournament Date *
                  </label>
                  <input
                    type="date"
                    value={tournDate}
                    onChange={(e) => setTournDate(e.target.value)}
                    required
                  />
                </div>

                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Registration Deadline *
                  </label>
                  <input
                    type="date"
                    value={tournDeadline}
                    onChange={(e) => setTournDeadline(e.target.value)}
                    required
                  />
                </div>
              </div>

              <div className="form-grid-2">
                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    Entry Fee (NPR)
                  </label>
                  <input
                    type="number"
                    value={tournFee}
                    onChange={(e) => setTournFee(e.target.value)}
                  />
                </div>

                <div>
                  <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                    eSewa Recipient Phone *
                  </label>
                  <input
                    type="tel"
                    placeholder="e.g. 98XXXXXXXX"
                    value={tournEsewaPhone}
                    onChange={(e) => setTournEsewaPhone(e.target.value)}
                    required={parseFloat(tournFee) > 0}
                  />
                </div>
              </div>

              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Location *
                </label>
                <input
                  type="text"
                  placeholder="e.g. Chabahil, Kathmandu"
                  value={tournLocation}
                  onChange={(e) => setTournLocation(e.target.value)}
                  required
                />
              </div>

              <div style={{ marginBottom: '14px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Tournament Poster / Banner (Upload file or enter URL)
                </label>
                <input
                  type="file"
                  accept="image/*"
                  onChange={(e) => setTournBannerFile(e.target.files[0])}
                  style={{ marginBottom: '6px' }}
                />
                <input
                  type="url"
                  placeholder="Or enter image URL (https://...)"
                  value={tournBannerUrl}
                  onChange={(e) => setTournBannerUrl(e.target.value)}
                />
              </div>

              <div style={{ marginBottom: '20px' }}>
                <label style={{ display: 'block', fontSize: '13px', fontWeight: '600', marginBottom: '6px' }}>
                  Rules, Prize Pool & Description
                </label>
                <textarea
                  rows="3"
                  placeholder="e.g. Cash Prize: 1st Rs. 50,000, 2nd Rs. 25,000. Knockout tournament..."
                  value={tournDescription}
                  onChange={(e) => setTournDescription(e.target.value)}
                />
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '10px' }}>
                <button type="button" onClick={() => setShowCreateTourn(false)} className="btn-secondary">
                  Cancel
                </button>
                <button type="submit" disabled={loading} className="btn-primary">
                  {loading ? 'Publishing...' : 'Publish Tournament'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* MODAL: VIEW REGISTRATIONS */}
      {inspectTourn && (
        <div className="modal-overlay">
          <div className="modal-content" style={{ maxWidth: '640px' }}>
            <div className="modal-header">
              <div>
                <h3 style={{ fontSize: '18px', fontWeight: '800', margin: 0 }}>
                  Team Registrations ({registrations.length})
                </h3>
                <p style={{ margin: '2px 0 0', fontSize: '13px', color: '#64748b' }}>
                  {inspectTourn.name}
                </p>
              </div>
              <button onClick={() => setInspectTourn(null)} className="btn-outline" style={{ padding: '4px' }}>
                <X size={18} />
              </button>
            </div>

            {registrations.length === 0 ? (
              <div style={{ textAlign: 'center', padding: '36px', color: '#64748b' }}>
                No teams have registered for this tournament yet.
              </div>
            ) : (
              <div className="table-container">
                <table>
                  <thead>
                    <tr>
                      <th>Team Name</th>
                      <th>Registered By</th>
                      <th>Phone</th>
                      <th>Entry Fee / eSewa</th>
                      <th>Status</th>
                      <th>Action</th>
                    </tr>
                  </thead>
                  <tbody>
                    {registrations.map((r) => (
                      <tr key={r.registration_id}>
                        <td style={{ fontWeight: '700' }}>{r.team_name}</td>
                        <td>{r.registered_by_name}</td>
                        <td>{r.contact_phone}</td>
                        <td>
                          {r.payment_method === 'esewa' || r.transaction_id ? (
                            <div>
                              <span className="badge badge-green" style={{ fontSize: '11px', display: 'inline-flex', alignItems: 'center', gap: '4px' }}>
                                ✓ eSewa Paid (Rs. {r.amount_paid || inspectTourn?.entry_fee || '0'})
                              </span>
                              {r.transaction_id && (
                                <div style={{ fontSize: '10px', color: '#64748b', fontFamily: 'monospace', marginTop: '2px' }}>
                                  {r.transaction_id}
                                </div>
                              )}
                            </div>
                          ) : (
                            <span style={{ fontSize: '12px', color: '#64748b' }}>
                              {parseFloat(r.amount_paid) > 0 ? `Rs. ${r.amount_paid}` : 'Free / Pending'}
                            </span>
                          )}
                        </td>
                        <td>
                          <span className={`badge ${r.status === 'confirmed' ? 'badge-green' : r.status === 'cancelled' ? 'badge-red' : 'badge-amber'}`}>
                            {r.status}
                          </span>
                        </td>
                        <td>
                          {r.status === 'registered' && (
                            <div style={{ display: 'flex', gap: '6px' }}>
                              <button
                                onClick={() => handleUpdateRegStatus(r.registration_id, 'confirmed')}
                                className="btn-primary"
                                style={{ padding: '4px 8px', fontSize: '11px' }}
                              >
                                Confirm
                              </button>
                              <button
                                onClick={() => handleUpdateRegStatus(r.registration_id, 'cancelled')}
                                className="btn-danger"
                                style={{ padding: '4px 8px', fontSize: '11px' }}
                              >
                                Decline
                              </button>
                            </div>
                          )}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
