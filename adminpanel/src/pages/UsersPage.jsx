import { useEffect, useState } from 'react';
import { apiRequest } from '../api';

const EMPTY_FORM = {
  name: '',
  email: '',
  phone: '',
  password: '',
  role: 'sales',
};

export default function UsersPage() {
  const [users, setUsers] = useState([]);
  const [roleFilter, setRoleFilter] = useState('all');
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [modalError, setModalError] = useState('');
  const [successMsg, setSuccessMsg] = useState('');
  const [showModal, setShowModal] = useState(false);
  const [editingUser, setEditingUser] = useState(null);
  const [form, setForm] = useState(EMPTY_FORM);
  const [saving, setSaving] = useState(false);

  async function loadUsers() {
    setLoading(true);
    setError('');
    try {
      const qs = new URLSearchParams();
      if (roleFilter !== 'all') qs.set('role', roleFilter);
      if (search.trim()) qs.set('search', search.trim());
      const data = await apiRequest(`/users?${qs.toString()}`);
      setUsers(data.users || []);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadUsers();
  }, [roleFilter]);

  function openCreate() {
    setEditingUser(null);
    setForm(EMPTY_FORM);
    setModalError('');
    setError('');
    setShowModal(true);
  }

  function openEdit(u) {
    setEditingUser(u);
    setForm({
      name: u.name || '',
      email: u.email || '',
      phone: u.phone || '',
      password: '',
      role: u.role || 'sales',
    });
    setModalError('');
    setError('');
    setShowModal(true);
  }

  async function updateUserApi(id, payload) {
    try {
      return await apiRequest(`/users/${id}`, {
        method: 'POST',
        body: JSON.stringify(payload),
      });
    } catch (err) {
      const msg = String(err?.message || '').toLowerCase();
      if (msg.includes('endpoint not found') || msg.includes('405')) {
        return await apiRequest(`/users/${id}`, {
          method: 'PUT',
          body: JSON.stringify(payload),
        });
      }
      throw err;
    }
  }

  async function deleteUserApi(id) {
    try {
      return await apiRequest(`/users/${id}/delete`, {
        method: 'POST',
        body: '{}',
      });
    } catch (err) {
      const msg = String(err?.message || '').toLowerCase();
      if (msg.includes('endpoint not found') || msg.includes('404') || msg.includes('405')) {
        return await apiRequest(`/users/${id}`, { method: 'DELETE' });
      }
      throw err;
    }
  }

  async function handleSave(e) {
    e.preventDefault();
    if (!form.name.trim()) {
      setModalError('Full name is required.');
      return;
    }
    if (!editingUser && form.password.trim().length < 4) {
      setModalError('Password must be at least 4 characters.');
      return;
    }
    if (editingUser && form.password.trim() && form.password.trim().length < 4) {
      setModalError('New password must be at least 4 characters.');
      return;
    }
    setSaving(true);
    setModalError('');
    setError('');
    setSuccessMsg('');
    try {
      if (editingUser) {
        const payload = {
          name: form.name.trim(),
          email: form.email.trim(),
          phone: form.phone.trim(),
          role: form.role,
        };
        if (form.password.trim()) payload.password = form.password.trim();
        await updateUserApi(editingUser.id, payload);
        setSuccessMsg(`Updated staff account "${payload.name}".`);
      } else {
        await apiRequest('/users', {
          method: 'POST',
          body: JSON.stringify({
            name: form.name.trim(),
            email: form.email.trim(),
            phone: form.phone.trim(),
            password: form.password.trim(),
            role: form.role,
          }),
        });
        setSuccessMsg(`Created staff account "${form.name.trim()}".`);
      }
      setShowModal(false);
      await loadUsers();
    } catch (err) {
      setModalError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function toggleActive(u) {
    setError('');
    setSuccessMsg('');
    try {
      const nextActive = !Boolean(Number(u.is_active));
      await updateUserApi(u.id, { is_active: nextActive });
      setSuccessMsg(`Account "${u.name}" is now ${nextActive ? 'Active' : 'Disabled'}.`);
      await loadUsers();
    } catch (err) {
      setError(err.message);
    }
  }

  async function deleteUser(u) {
    if (!window.confirm(`Delete login access for ${u.name}?`)) return;
    setError('');
    setSuccessMsg('');
    try {
      await deleteUserApi(u.id);
      setSuccessMsg(`Deleted staff account "${u.name}".`);
      await loadUsers();
    } catch (err) {
      setError(err.message);
    }
  }

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>Staff &amp; Role Access Management</h2>
          <p>Create and manage login credentials for Admin, Owner, Sales Team, and Production Team</p>
        </div>
        <button className="btn btn-primary" onClick={openCreate}>+ Create Staff Access</button>
      </div>

      {error && <div className="alert-error">{error}</div>}
      {successMsg && <div className="alert-success">{successMsg}</div>}

      <div className="card">
        <div className="toolbar">
          <input
            className="input"
            style={{ minWidth: 240 }}
            placeholder="Search name, email, phone..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && loadUsers()}
          />
          <select className="select" value={roleFilter} onChange={(e) => setRoleFilter(e.target.value)}>
            <option value="all">All Roles</option>
            <option value="admin">Admin</option>
            <option value="owner">Owner</option>
            <option value="sales">Sales Team</option>
            <option value="production">Production Team</option>
          </select>
          <button className="btn btn-outline" onClick={loadUsers}>Search</button>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Name</th>
                <th>Email (Login ID)</th>
                <th>Phone</th>
                <th>Role</th>
                <th>Status</th>
                <th>Created</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr><td colSpan={7}>Loading staff accounts...</td></tr>
              ) : users.length === 0 ? (
                <tr><td colSpan={7}>No staff accounts found.</td></tr>
              ) : (
                users.map((u) => {
                  const isActive = Boolean(Number(u.is_active));
                  return (
                    <tr key={u.id}>
                      <td style={{ fontWeight: 600 }}>{u.name}</td>
                      <td>{u.email}</td>
                      <td>{u.phone || '—'}</td>
                      <td><span className={`badge badge-${u.role}`}>{u.role}</span></td>
                      <td>
                        <span className={`badge ${isActive ? 'badge-active' : 'badge-inactive'}`}>
                          {isActive ? 'Active' : 'Disabled'}
                        </span>
                      </td>
                      <td>{String(u.created_at || '').slice(0, 10)}</td>
                      <td style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                        <button type="button" className="btn btn-outline btn-sm" onClick={() => openEdit(u)}>Edit</button>
                        <button type="button" className="btn btn-outline btn-sm" onClick={() => toggleActive(u)}>
                          {isActive ? 'Disable' : 'Enable'}
                        </button>
                        <button type="button" className="btn btn-danger btn-sm" onClick={() => deleteUser(u)}>Delete</button>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {showModal && (
        <div className="modal-backdrop" onClick={() => setShowModal(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>{editingUser ? 'Edit Staff Access' : 'Create Staff Login Access'}</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setShowModal(false)}>Close</button>
            </div>
            {modalError && <div className="alert-error">{modalError}</div>}
            <form onSubmit={handleSave} className="form-grid">
              <div className="form-field">
                <label>Full Name *</label>
                <input
                  className="input"
                  required
                  value={form.name}
                  onChange={(e) => setForm((prev) => ({ ...prev, name: e.target.value }))}
                  placeholder="e.g. Suresh Sales"
                />
              </div>
              <div className="form-field">
                <label>Role *</label>
                <select
                  className="select"
                  value={form.role}
                  onChange={(e) => setForm((prev) => ({ ...prev, role: e.target.value }))}
                >
                  <option value="admin">Admin (Admin Panel)</option>
                  <option value="owner">Owner (Staff App + Admin)</option>
                  <option value="sales">Sales Person (Staff App)</option>
                  <option value="production">Production Team (Workshop Only)</option>
                </select>
              </div>
              <div className="form-field">
                <label>Email (Login ID) *</label>
                <input
                  className="input"
                  type="email"
                  required
                  value={form.email}
                  onChange={(e) => setForm((prev) => ({ ...prev, email: e.target.value }))}
                  placeholder="Enter staff email"
                />
              </div>
              <div className="form-field">
                <label>Phone Number</label>
                <input
                  className="input"
                  value={form.phone}
                  onChange={(e) => setForm((prev) => ({ ...prev, phone: e.target.value }))}
                  placeholder="76039 70435"
                />
              </div>
              <div className="form-field full">
                <label>{editingUser ? 'New Password (leave blank to keep current)' : 'Password *'}</label>
                <input
                  className="input"
                  type="password"
                  required={!editingUser}
                  minLength={4}
                  value={form.password}
                  onChange={(e) => setForm((prev) => ({ ...prev, password: e.target.value }))}
                  placeholder="Minimum 4 characters"
                />
              </div>
              <div className="form-field full" style={{ flexDirection: 'row', justifyContent: 'flex-end', gap: 10, marginTop: 8 }}>
                <button type="button" className="btn btn-outline" onClick={() => setShowModal(false)}>Cancel</button>
                <button type="submit" className="btn btn-primary" disabled={saving}>
                  {saving ? 'Saving...' : editingUser ? 'Update Account' : 'Create Account'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
