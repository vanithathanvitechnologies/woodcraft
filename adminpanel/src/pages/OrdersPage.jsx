import { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { apiRequest, mediaUrl } from '../api';

const STAGES = [
  'Pending / New Job',
  'Timber Cutting',
  'Frame Fabrication',
  'Carving / CNC Work',
  'Door Assembly',
  'Sanding & Polishing',
  'Quality Check',
  'Completed / Ready for Delivery',
];

export default function OrdersPage() {
  const [searchParams] = useSearchParams();
  const [orders, setOrders] = useState([]);
  const [prodTeam, setProdTeam] = useState([]);
  const [search, setSearch] = useState(() => searchParams.get('search') || '');
  const [stage, setStage] = useState('all');
  const [statusView, setStatusView] = useState('all'); // all | pending | due_reached
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [selectedOrder, setSelectedOrder] = useState(null);
  const [detailLoading, setDetailLoading] = useState(false);
  const [assignUserId, setAssignUserId] = useState('');
  const [assignPlace, setAssignPlace] = useState('');
  const [assignSaving, setAssignSaving] = useState(false);
  const [assignMsg, setAssignMsg] = useState('');
  const [busyStepSno, setBusyStepSno] = useState(null);
  const [lightboxImage, setLightboxImage] = useState(null);

  async function loadProductionTeam() {
    try {
      const data = await apiRequest('/production/team');
      setProdTeam(data.members || []);
    } catch {
      // Ignore if unavailable
    }
  }

  async function loadOrders() {
    setLoading(true);
    setError('');
    try {
      const qs = new URLSearchParams();
      if (search.trim()) qs.set('search', search.trim());
      if (stage !== 'all') qs.set('stage', stage);
      if (statusView === 'pending') qs.set('pending_only', 'true');
      if (statusView === 'due_reached') qs.set('due_reached_only', 'true');
      const data = await apiRequest(`/orders?${qs.toString()}`);
      setOrders(data.orders || []);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadProductionTeam();
  }, []);

  useEffect(() => {
    loadOrders();
  }, [stage, statusView]);

  async function openOrderDetail(id) {
    setDetailLoading(true);
    setAssignMsg('');
    try {
      const data = await apiRequest(`/orders/${id}`);
      const ord = data.order;
      setSelectedOrder(ord);
      setAssignUserId(ord?.assigned_production_user_id ? String(ord.assigned_production_user_id) : '');
      setAssignPlace(ord?.production_place || '');
    } catch (err) {
      setError(err.message);
    } finally {
      setDetailLoading(false);
    }
  }

  async function saveProductionAssignment(e) {
    e.preventDefault();
    if (!selectedOrder) return;
    setAssignSaving(true);
    setAssignMsg('');
    try {
      await apiRequest(`/production/jobs/${selectedOrder.id}/assign`, {
        method: 'PATCH',
        body: JSON.stringify({
          assigned_production_user_id: assignUserId ? Number(assignUserId) : null,
          production_place: assignPlace.trim(),
        }),
      });
      setAssignMsg('Production team assignment & place saved.');
      await openOrderDetail(selectedOrder.id);
      await loadOrders();
    } catch (err) {
      setError(err.message);
    } finally {
      setAssignSaving(false);
    }
  }

  async function updateProcessStep(sNo, patch) {
    if (!selectedOrder) return;
    setBusyStepSno(sNo);
    setError('');
    try {
      await apiRequest(`/production/jobs/${selectedOrder.id}/process`, {
        method: 'POST',
        body: JSON.stringify({ s_no: sNo, ...patch }),
      });
      await openOrderDetail(selectedOrder.id);
      await loadOrders();
    } catch (err) {
      setError(err.message);
    } finally {
      setBusyStepSno(null);
    }
  }

  function todayShort() {
    const d = new Date();
    const dd = String(d.getDate()).padStart(2, '0');
    const mm = String(d.getMonth() + 1).padStart(2, '0');
    const yy = String(d.getFullYear()).slice(-2);
    return `${dd}.${mm}.${yy}`;
  }

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>Orders & Live Production List</h2>
          <p>All custom door & woodwork orders with workshop assignment, pending & delivery tracking</p>
        </div>
        <button className="btn btn-outline" onClick={loadOrders}>Refresh Orders</button>
      </div>

      {error && <div className="alert-error">{error}</div>}

      <div className="card">
        <div className="toolbar">
          <input
            className="input"
            style={{ minWidth: 240 }}
            placeholder="Search Job ID, customer, place, member..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && loadOrders()}
          />
          <select className="select" value={statusView} onChange={(e) => setStatusView(e.target.value)}>
            <option value="all">All Orders</option>
            <option value="pending">Pending Orders (Incomplete)</option>
            <option value="due_reached">Delivery Date Reached (Incomplete)</option>
          </select>
          <select className="select" value={stage} onChange={(e) => setStage(e.target.value)}>
            <option value="all">All Production Stages</option>
            {STAGES.map((s, idx) => (
              <option key={s} value={idx + 1}>{idx + 1}. {s}</option>
            ))}
          </select>
          <button className="btn btn-outline" onClick={loadOrders}>Filter</button>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Design</th>
                <th>Job ID</th>
                <th>Customer</th>
                <th>Woodwork Specs</th>
                <th>Production / Place</th>
                <th>Order / Delivery Date</th>
                <th>Live Stage</th>
                <th>Action</th>
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr><td colSpan={8}>Loading orders...</td></tr>
              ) : orders.length === 0 ? (
                <tr><td colSpan={8}>No orders found.</td></tr>
              ) : (
                orders.map((o) => {
                  const isReached = Boolean(o.is_delivery_reached || o.is_delayed);
                  return (
                    <tr key={o.id}>
                      <td>
                        {o.ai_output_image_url ? (
                          <img
                            className="thumb"
                            src={mediaUrl(o.ai_output_image_url)}
                            alt={o.job_id}
                            style={{ cursor: 'zoom-in' }}
                            title="Click to view full size"
                            onClick={() =>
                              setLightboxImage({
                                url: mediaUrl(o.ai_output_image_url),
                                title: `${o.job_id} • ${o.woodwork_category}`,
                              })
                            }
                          />
                        ) : (
                          <div className="thumb" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 10 }}>N/A</div>
                        )}
                      </td>
                      <td>
                        <div style={{ fontWeight: 700, color: '#3b210e' }}>{o.job_id}</div>
                        <div style={{ fontSize: 11, color: '#6f6256' }}>{o.priority} Priority</div>
                      </td>
                      <td>
                        <div style={{ fontWeight: 600 }}>{o.customer_name}</div>
                        <div style={{ fontSize: 12, color: '#6f6256' }}>{o.customer_mobile}</div>
                        <div style={{ fontSize: 11.5, color: '#6f6256' }}>
                          Address: {o.customer_address || '—'}
                        </div>
                      </td>
                      <td>
                        <div style={{ fontWeight: 600 }}>{o.woodwork_category}</div>
                        <div style={{ fontSize: 12, color: '#6f6256' }}>
                          {o.wood_species} • {o.width_inches}&quot;×{o.height_inches}&quot; • {o.leaf_type}
                        </div>
                      </td>
                      <td>
                        <div style={{ fontWeight: 600 }}>{o.assigned_production_user_name || 'Unassigned'}</div>
                        <div style={{ fontSize: 12, color: '#6f6256' }}>
                          {o.production_place ? `Place: ${o.production_place}` : '—'}
                        </div>
                      </td>
                      <td>
                        <div style={{ fontSize: 11.5, color: '#6f6256' }}>
                          Order: {o.created_at ? String(o.created_at).slice(0, 10) : '—'}
                        </div>
                        <div style={{ fontWeight: 600 }}>Delivery: {o.expected_delivery_date}</div>
                        {o.last_progress_at && (
                          <div style={{ fontSize: 11.5, color: '#6f6256' }}>
                            Progress: {String(o.last_progress_at).slice(0, 16)}
                          </div>
                        )}
                        {isReached && <span className="badge badge-danger">Delivery Reached</span>}
                        {!isReached && o.is_due_soon && <span className="badge badge-warning">Due Soon</span>}
                        {Boolean(o.has_blocker) && <span className="badge badge-warning" style={{ marginLeft: 4 }}>Blocker</span>}
                      </td>
                      <td>
                        <span className="badge badge-stage">
                          {o.current_stage}/8 {o.current_stage_name}
                        </span>
                      </td>
                      <td>
                        <button className="btn btn-outline btn-sm" onClick={() => openOrderDetail(o.id)}>
                          Inspect
                        </button>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {(selectedOrder || detailLoading) && (
        <div className="modal-backdrop" onClick={() => setSelectedOrder(null)}>
          <div className="modal modal-lg" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>{selectedOrder ? `Order ${selectedOrder.job_id}` : 'Loading order...'}</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setSelectedOrder(null)}>Close</button>
            </div>
            {selectedOrder && (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
                <div style={{ display: 'flex', gap: 20, flexWrap: 'wrap' }}>
                  {selectedOrder.ai_output_image_url && (
                    <img
                      src={mediaUrl(selectedOrder.ai_output_image_url)}
                      alt={selectedOrder.job_id}
                      title="Click to view full size"
                      onClick={() =>
                        setLightboxImage({
                          url: mediaUrl(selectedOrder.ai_output_image_url),
                          title: `${selectedOrder.job_id} • ${selectedOrder.woodwork_category}`,
                        })
                      }
                      style={{
                        width: 190,
                        height: 260,
                        objectFit: 'contain',
                        background: '#ffffff',
                        padding: 6,
                        borderRadius: 10,
                        border: '1px solid #e6dfd5',
                        cursor: 'zoom-in',
                      }}
                    />
                  )}
                  <div style={{ flex: 1, minWidth: 260, display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10, fontSize: 13.5 }}>
                    <div><strong>Customer:</strong> {selectedOrder.customer_name}</div>
                    <div><strong>Mobile:</strong> {selectedOrder.customer_mobile}</div>
                    <div style={{ gridColumn: '1 / -1' }}><strong>Address:</strong> {selectedOrder.customer_address || '—'}</div>
                    <div><strong>Category:</strong> {selectedOrder.woodwork_category}</div>
                    <div><strong>Wood:</strong> {selectedOrder.wood_species}</div>
                    <div><strong>Size:</strong> {selectedOrder.width_inches}&quot; × {selectedOrder.height_inches}&quot;</div>
                    <div><strong>Frame / Thick:</strong> {selectedOrder.frame_section} / {selectedOrder.door_thickness}</div>
                    <div><strong>Leaf / Qty:</strong> {selectedOrder.leaf_type} (Qty {selectedOrder.quantity})</div>
                    <div><strong>Polish:</strong> {selectedOrder.polish_shade}</div>
                    <div><strong>Order Date:</strong> {selectedOrder.created_at ? String(selectedOrder.created_at).slice(0, 10) : '—'}</div>
                    <div><strong>Delivery Date:</strong> {selectedOrder.expected_delivery_date}</div>
                    <div><strong>Stage:</strong> {selectedOrder.current_stage}/8 {selectedOrder.current_stage_name}</div>
                  </div>
                </div>

                {/* Production Assignment & Place */}
                <form
                  onSubmit={saveProductionAssignment}
                  style={{
                    padding: 14,
                    borderRadius: 10,
                    background: '#faf6f0',
                    border: '1px solid #e6dfd5',
                    display: 'grid',
                    gridTemplateColumns: '1fr 1fr auto',
                    gap: 10,
                    alignItems: 'end',
                  }}
                >
                  <div className="form-field">
                    <label>Production Team Member</label>
                    <select className="select" value={assignUserId} onChange={(e) => setAssignUserId(e.target.value)}>
                      <option value="">-- Select Production Member --</option>
                      {prodTeam.map((m) => (
                        <option key={m.id} value={m.id}>{m.name}{m.phone ? ` (${m.phone})` : ''}</option>
                      ))}
                    </select>
                  </div>
                  <div className="form-field">
                    <label>Production Place (Optional)</label>
                    <input
                      className="input"
                      placeholder="e.g. Workshop Bay 2 / Timber Unit"
                      value={assignPlace}
                      onChange={(e) => setAssignPlace(e.target.value)}
                    />
                  </div>
                  <button type="submit" className="btn btn-primary" disabled={assignSaving}>
                    {assignSaving ? 'Saving...' : 'Save Assignment'}
                  </button>
                </form>
                {assignMsg && <div className="alert-success">{assignMsg}</div>}

                {Boolean(selectedOrder.has_blocker) && (
                  <div className="alert-error">
                    <strong>Workshop Hold / Blocker:</strong> {selectedOrder.blocker_note}
                  </div>
                )}

                <div>
                  <h4 style={{ marginBottom: 10, color: '#3b210e' }}>
                    Production Process Sheet (Rows 1–5 Auto-filled, 6–36 Status)
                  </h4>
                  <div className="table-wrap" style={{ maxHeight: 360, overflowY: 'auto', border: '1px solid #e6dfd5', borderRadius: 10 }}>
                    <table>
                      <thead>
                        <tr>
                          <th style={{ width: 52 }}>S.No</th>
                          <th>Process</th>
                          <th style={{ width: 150 }}>Planning Date</th>
                          <th style={{ width: 190 }}>Actual Date</th>
                        </tr>
                      </thead>
                      <tbody>
                        {(selectedOrder.process_steps || []).map((step) => {
                          const isHeaderRow = Number(step.s_no) <= 5 || Boolean(Number(step.is_readonly));
                          const busy = busyStepSno === step.s_no;
                          return (
                            <tr
                              key={step.s_no}
                              style={{
                                background: isHeaderRow
                                  ? '#faf6f0'
                                  : step.actual_date && step.actual_date !== '-'
                                    ? '#eef9f2'
                                    : '#fff',
                              }}
                            >
                              <td style={{ fontWeight: 700 }}>{step.s_no}</td>
                              <td style={{ fontWeight: isHeaderRow ? 700 : 500 }}>{step.process_name}</td>
                              <td>
                                {isHeaderRow ? (
                                  ''
                                ) : (
                                  <input
                                    key={`plan-${step.s_no}-${step.planning_date || ''}`}
                                    className="input"
                                    style={{ padding: '4px 8px', fontSize: 12 }}
                                    placeholder="dd.mm.yy or -"
                                    defaultValue={step.planning_date || ''}
                                    disabled={busy}
                                    onBlur={(e) => {
                                      const val = e.target.value.trim();
                                      if (val !== (step.planning_date || '')) {
                                        updateProcessStep(step.s_no, { planning_date: val });
                                      }
                                    }}
                                  />
                                )}
                              </td>
                              <td>
                                {isHeaderRow ? (
                                  ''
                                ) : (
                                  <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
                                    <input
                                      key={`act-${step.s_no}-${step.actual_date || ''}`}
                                      className="input"
                                      style={{ padding: '4px 8px', fontSize: 12, flex: 1 }}
                                      placeholder="dd.mm.yy"
                                      defaultValue={step.actual_date || ''}
                                      disabled={busy}
                                      onBlur={(e) => {
                                        const val = e.target.value.trim();
                                        if (val !== (step.actual_date || '')) {
                                          updateProcessStep(step.s_no, { actual_date: val });
                                        }
                                      }}
                                    />
                                    <button
                                      type="button"
                                      className="btn btn-outline btn-sm"
                                      disabled={busy}
                                      title="Mark done today"
                                      onClick={() => updateProcessStep(step.s_no, { actual_date: todayShort() })}
                                    >
                                      Done
                                    </button>
                                  </div>
                                )}
                              </td>
                            </tr>
                          );
                        })}
                      </tbody>
                    </table>
                  </div>
                </div>

                {(selectedOrder.stage_history || []).length > 0 && (
                  <div>
                    <h4 style={{ marginBottom: 10, color: '#3b210e' }}>Timestamped Activity Log</h4>
                    <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                      {(selectedOrder.stage_history || []).map((h) => (
                        <div
                          key={h.id}
                          style={{
                            padding: '9px 12px',
                            background: h.is_blocker ? '#fdecec' : '#f8f5f0',
                            borderRadius: 8,
                            display: 'flex',
                            justifyContent: 'space-between',
                            fontSize: 13,
                          }}
                        >
                          <div>
                            <strong>{h.stage_name}</strong>
                            <div style={{ color: '#6f6256' }}>{h.notes} {h.updated_by_name ? `— by ${h.updated_by_name}` : ''}</div>
                          </div>
                          <div style={{ color: '#6f6256', fontSize: 12 }}>{String(h.created_at || '').slice(0, 16)}</div>
                        </div>
                      ))}
                    </div>
                  </div>
                )}

                {(selectedOrder.progress_photos || []).length > 0 && (
                  <div>
                    <h4 style={{ marginBottom: 10, color: '#3b210e' }}>Workshop Progress Photos</h4>
                    <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap' }}>
                      {selectedOrder.progress_photos.map((p) => (
                        <div key={p.id} style={{ width: 130 }}>
                          <img
                            src={mediaUrl(p.photo_url)}
                            alt={p.caption}
                            style={{ width: 130, height: 110, objectFit: 'cover', borderRadius: 8, border: '1px solid #ddd' }}
                          />
                          <div style={{ fontSize: 11, color: '#6f6256', marginTop: 4 }}>{p.stage_name}</div>
                        </div>
                      ))}
                    </div>
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      )}

      {lightboxImage && (
        <div
          className="modal-backdrop"
          style={{ zIndex: 1100, background: 'rgba(0, 0, 0, 0.85)' }}
          onClick={() => setLightboxImage(null)}
        >
          <div
            onClick={(e) => e.stopPropagation()}
            style={{
              background: '#ffffff',
              borderRadius: 16,
              padding: 16,
              maxWidth: '92vw',
              maxHeight: '92vh',
              display: 'flex',
              flexDirection: 'column',
              gap: 10,
            }}
          >
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12 }}>
              <strong style={{ color: '#3b210e' }}>{lightboxImage.title}</strong>
              <button className="btn btn-outline btn-sm" onClick={() => setLightboxImage(null)}>
                Close
              </button>
            </div>
            <img
              src={lightboxImage.url}
              alt={lightboxImage.title}
              style={{
                maxWidth: '86vw',
                maxHeight: '80vh',
                objectFit: 'contain',
                display: 'block',
                margin: '0 auto',
              }}
            />
          </div>
        </div>
      )}
    </div>
  );
}
