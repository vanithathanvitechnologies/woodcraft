import { useEffect, useState } from 'react';
import { apiRequest } from '../api';

const EMPTY_FORM = { name: '', mobile: '', delivery_address: '' };

export default function CustomersPage() {
  const [customers, setCustomers] = useState([]);
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [modalError, setModalError] = useState('');
  const [successMsg, setSuccessMsg] = useState('');
  const [showModal, setShowModal] = useState(false);
  const [editingCustomer, setEditingCustomer] = useState(null);
  const [form, setForm] = useState(EMPTY_FORM);
  const [saving, setSaving] = useState(false);

  async function loadCustomers() {
    setLoading(true);
    setError('');
    try {
      const qs = search.trim() ? `?search=${encodeURIComponent(search.trim())}` : '';
      const data = await apiRequest(`/customers${qs}`);
      setCustomers(data.customers || []);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadCustomers();
  }, []);

  function openCreate() {
    setEditingCustomer(null);
    setForm(EMPTY_FORM);
    setModalError('');
    setError('');
    setShowModal(true);
  }

  function openEdit(c) {
    setEditingCustomer(c);
    setForm({
      name: c.name || '',
      mobile: c.mobile || '',
      delivery_address: c.delivery_address || '',
    });
    setModalError('');
    setError('');
    setShowModal(true);
  }

  async function updateCustomerApi(id, payload) {
    try {
      return await apiRequest(`/customers/${id}`, {
        method: 'POST',
        body: JSON.stringify(payload),
      });
    } catch (err) {
      const msg = String(err?.message || '').toLowerCase();
      if (msg.includes('endpoint not found') || msg.includes('405')) {
        return await apiRequest(`/customers/${id}`, {
          method: 'PUT',
          body: JSON.stringify(payload),
        });
      }
      throw err;
    }
  }

  async function deleteCustomerApi(id) {
    try {
      return await apiRequest(`/customers/${id}/delete`, {
        method: 'POST',
        body: '{}',
      });
    } catch (err) {
      const msg = String(err?.message || '').toLowerCase();
      if (msg.includes('endpoint not found') || msg.includes('404') || msg.includes('405')) {
        return await apiRequest(`/customers/${id}`, { method: 'DELETE' });
      }
      throw err;
    }
  }

  async function handleSaveCustomer(e) {
    e.preventDefault();
    const payload = {
      name: form.name.trim(),
      mobile: form.mobile.trim(),
      delivery_address: form.delivery_address.trim(),
    };
    if (!payload.name || payload.mobile.replace(/\D/g, '').length < 10) {
      setModalError('Customer name and a valid 10-digit mobile number are required.');
      return;
    }
    setSaving(true);
    setModalError('');
    setError('');
    setSuccessMsg('');
    try {
      if (editingCustomer) {
        await updateCustomerApi(editingCustomer.id, payload);
        setSuccessMsg(`Updated customer "${payload.name}".`);
      } else {
        await apiRequest('/customers', {
          method: 'POST',
          body: JSON.stringify(payload),
        });
        setSuccessMsg(`Added customer "${payload.name}".`);
      }
      setShowModal(false);
      setEditingCustomer(null);
      setForm(EMPTY_FORM);
      await loadCustomers();
    } catch (err) {
      setModalError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function handleDeleteCustomer(c) {
    if (!window.confirm(`Delete customer "${c.name}" (${c.mobile})?`)) return;
    setError('');
    setSuccessMsg('');
    try {
      await deleteCustomerApi(c.id);
      setSuccessMsg(`Deleted customer "${c.name}".`);
      await loadCustomers();
    } catch (err) {
      setError(err.message);
    }
  }

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>Customers Directory</h2>
          <p>Customers registered by Sales Team — mobile numbers automatically enable Customer App OTP login</p>
        </div>
        <button className="btn btn-primary" onClick={openCreate}>+ Add Customer</button>
      </div>

      {error && <div className="alert-error">{error}</div>}
      {successMsg && <div className="alert-success">{successMsg}</div>}

      <div className="card">
        <div className="toolbar">
          <input
            className="input"
            style={{ minWidth: 260 }}
            placeholder="Search customer name, mobile, address..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && loadCustomers()}
          />
          <button className="btn btn-outline" onClick={loadCustomers}>Search</button>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Customer Name</th>
                <th>Mobile (OTP Login)</th>
                <th>Delivery Address</th>
                <th>Orders</th>
                <th>Registered</th>
                <th style={{ width: 160 }}>Actions</th>
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr><td colSpan={6}>Loading customers...</td></tr>
              ) : customers.length === 0 ? (
                <tr><td colSpan={6}>No customers found.</td></tr>
              ) : (
                customers.map((c) => {
                  const hasOrders = Number(c.order_count || 0) > 0;
                  return (
                    <tr key={c.id}>
                      <td style={{ fontWeight: 600 }}>{c.name}</td>
                      <td><span className="badge badge-sales">{c.mobile}</span></td>
                      <td style={{ maxWidth: 260 }}>{c.delivery_address || '—'}</td>
                      <td style={{ fontWeight: 700 }}>{c.order_count || 0}</td>
                      <td>{String(c.created_at || '').slice(0, 10)}</td>
                      <td>
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          <button type="button" className="btn btn-outline btn-sm" onClick={() => openEdit(c)}>
                            Edit
                          </button>
                          <button
                            type="button"
                            className="btn btn-danger btn-sm"
                            disabled={hasOrders}
                            title={hasOrders ? 'Cannot delete customer with existing orders' : 'Delete customer'}
                            style={hasOrders ? { opacity: 0.5, cursor: 'not-allowed' } : undefined}
                            onClick={() => handleDeleteCustomer(c)}
                          >
                            Delete
                          </button>
                        </div>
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
              <h3>{editingCustomer ? 'Edit Customer' : 'Add Customer'}</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setShowModal(false)}>Close</button>
            </div>
            {modalError && <div className="alert-error">{modalError}</div>}
            <form onSubmit={handleSaveCustomer} className="form-grid">
              <div className="form-field">
                <label>Customer Name *</label>
                <input
                  className="input"
                  required
                  value={form.name}
                  onChange={(e) => setForm((prev) => ({ ...prev, name: e.target.value }))}
                  placeholder="e.g. Rajesh Kumar"
                />
              </div>
              <div className="form-field">
                <label>Mobile Number (10 digits) *</label>
                <input
                  className="input"
                  required
                  value={form.mobile}
                  onChange={(e) => setForm((prev) => ({ ...prev, mobile: e.target.value }))}
                  placeholder="76039 70435"
                />
              </div>
              <div className="form-field full">
                <label>Delivery Address</label>
                <textarea
                  className="textarea"
                  rows={3}
                  value={form.delivery_address}
                  onChange={(e) => setForm((prev) => ({ ...prev, delivery_address: e.target.value }))}
                  placeholder="Delivery street / city / site address..."
                />
              </div>
              <div className="form-field full" style={{ flexDirection: 'row', justifyContent: 'flex-end', gap: 10 }}>
                <button type="button" className="btn btn-outline" onClick={() => setShowModal(false)}>Cancel</button>
                <button type="submit" className="btn btn-primary" disabled={saving}>
                  {saving ? 'Saving...' : editingCustomer ? 'Update Customer' : 'Save Customer'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
