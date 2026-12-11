import { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { apiRequest, mediaUrl } from '../api';
import OrderPriceCalculator from '../components/OrderPriceCalculator';
import { formatINR } from '../utils/pricingCalculator';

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
  const [detailTab, setDetailTab] = useState('pricing'); // specs | pricing | schedule
  const [detailLoading, setDetailLoading] = useState(false);
  const [assignUserId, setAssignUserId] = useState('');
  const [assignPlace, setAssignPlace] = useState('');
  const [assignSaving, setAssignSaving] = useState(false);
  const [assignMsg, setAssignMsg] = useState('');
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

  async function openOrderDetail(id, initialTab = 'specs') {
    setDetailLoading(true);
    setDetailTab(initialTab);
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
      await openOrderDetail(selectedOrder.id, detailTab);
      await loadOrders();
    } catch (err) {
      setError(err.message);
    } finally {
      setAssignSaving(false);
    }
  }

  function getLatestProcessInfo(order) {
    const steps = (order?.process_steps || []).filter((s) => Number(s.s_no) >= 6);
    const total = steps.length || 31;
    const isVal = (v) => Boolean(v && String(v).trim() !== '' && String(v).trim() !== '-');
    const completed = steps.filter((s) => isVal(s.actual_date));
    const candidates = completed.length > 0 ? completed : steps.filter((s) => isVal(s.planning_date));
    let latest = null;
    if (candidates.length > 0) {
      candidates.sort((a, b) => {
        const ta = a.updated_at ? new Date(String(a.updated_at).replace(' ', 'T')).getTime() : 0;
        const tb = b.updated_at ? new Date(String(b.updated_at).replace(' ', 'T')).getTime() : 0;
        if (ta !== tb) return ta - tb;
        return Number(a.s_no) - Number(b.s_no);
      });
      latest = candidates[candidates.length - 1];
    }
    return { doneCount: completed.length, total, latest };
  }

  // FULL-WIDTH ORDER DETAIL VIEW (Matches Approved Price & Estimate Calculation Layout)
  if (selectedOrder || detailLoading) {
    return (
      <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
        <div className="order-detail-header">
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, flexWrap: 'wrap' }}>
            <button
              type="button"
              className="btn btn-outline btn-sm"
              onClick={() => {
                setSelectedOrder(null);
                setDetailLoading(false);
              }}
            >
              ← Back to Orders
            </button>
            <h2 style={{ margin: 0, fontSize: 22, color: '#261b12' }}>
              {selectedOrder
                ? `Order ${selectedOrder.job_id} — ${detailTab === 'pricing' ? 'Price & Estimate Calculation' : 'Order Details'}`
                : 'Loading order...'}
            </h2>
          </div>
          {selectedOrder && (
            <span className="badge badge-stage" style={{ fontSize: 12.5, padding: '6px 12px' }}>
              Stage {selectedOrder.current_stage}/8 • {selectedOrder.current_stage_name}
            </span>
          )}
        </div>

        {error && <div className="alert-error">{error}</div>}

        {detailLoading && !selectedOrder ? (
          <div className="card" style={{ padding: 36, textAlign: 'center', color: '#6f6256' }}>
            Loading order details...
          </div>
        ) : (
          selectedOrder && (
            <>
              {/* Top Order Summary Strip */}
              <div className="order-summary-strip">
                {selectedOrder.ai_output_image_url ? (
                  <img
                    src={mediaUrl(selectedOrder.ai_output_image_url)}
                    alt={selectedOrder.job_id}
                    title="Click to view full size"
                    className="order-strip-thumb"
                    onClick={() =>
                      setLightboxImage({
                        url: mediaUrl(selectedOrder.ai_output_image_url),
                        title: `${selectedOrder.job_id} • ${selectedOrder.woodwork_category}`,
                      })
                    }
                  />
                ) : (
                  <div className="order-strip-thumb placeholder">🚪<br />DOOR</div>
                )}
                <div className="order-strip-grid">
                  <div>
                    <small>Customer</small>
                    <strong>{selectedOrder.customer_name}</strong>
                    <div style={{ fontSize: 11.5, color: '#6f6256' }}>{selectedOrder.customer_mobile}</div>
                  </div>
                  <div>
                    <small>Selected Wood</small>
                    <strong>{selectedOrder.wood_species}</strong>
                    <div style={{ fontSize: 11.5, color: '#6f6256' }}>{selectedOrder.woodwork_category}</div>
                  </div>
                  <div>
                    <small>Order Size &amp; Leaf</small>
                    <strong>
                      {selectedOrder.width_inches}&quot; × {selectedOrder.height_inches}&quot; • {selectedOrder.leaf_type} (Qty {selectedOrder.quantity})
                    </strong>
                    <div style={{ fontSize: 11.5, color: '#6f6256' }}>
                      Delivery: {selectedOrder.expected_delivery_date}
                    </div>
                  </div>
                  <div>
                    <small>Frame / Thick / Polish</small>
                    <strong>
                      {selectedOrder.frame_section} • {selectedOrder.door_thickness}
                    </strong>
                    <div style={{ fontSize: 11.5, color: '#6f6256' }}>{selectedOrder.polish_shade}</div>
                  </div>
                </div>
              </div>

              {/* Clean 3-Tab Switcher inside Order Detail */}
              <div className="pricing-tabs">
                <button
                  type="button"
                  className={`pricing-tab ${detailTab === 'specs' ? 'active' : ''}`}
                  onClick={() => setDetailTab('specs')}
                >
                  📋 Order Specs &amp; Production Assignment
                </button>
                <button
                  type="button"
                  className={`pricing-tab ${detailTab === 'pricing' ? 'active' : ''}`}
                  onClick={() => setDetailTab('pricing')}
                >
                  💰 Price &amp; Quotation Calculator (Auto from Order Details)
                </button>
                <button
                  type="button"
                  className={`pricing-tab ${detailTab === 'schedule' ? 'active' : ''}`}
                  onClick={() => setDetailTab('schedule')}
                >
                  📅 31-Step Process Schedule
                </button>
              </div>

              {/* TAB: PRICE & QUOTATION CALCULATOR */}
              {detailTab === 'pricing' && (
                <OrderPriceCalculator
                  order={selectedOrder}
                  onSaved={(est) => {
                    if (est) {
                      setSelectedOrder((prev) =>
                        prev
                          ? {
                              ...prev,
                              total_cost: est.final_agreed_price,
                              advance_amount: est.advance_amount,
                              balance_amount: est.balance_amount,
                            }
                          : prev
                      );
                    }
                    loadOrders();
                  }}
                />
              )}

              {/* TAB: ORDER SPECS & PRODUCTION ASSIGNMENT */}
              {detailTab === 'specs' && (
                <div className="card" style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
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
                      <div><strong>Branch:</strong> {selectedOrder.branch_name || '—'}</div>
                      <div><strong>Jobs in Order:</strong> {selectedOrder.job_count || (selectedOrder.jobs || []).length || 1} (Total Qty {selectedOrder.quantity})</div>
                      <div style={{ gridColumn: '1 / -1' }}><strong>Address:</strong> {selectedOrder.customer_address || '—'}</div>
                      <div><strong>Category:</strong> {selectedOrder.woodwork_category}</div>
                      <div><strong>Wood:</strong> {selectedOrder.wood_species}</div>
                      <div><strong>Size:</strong> {selectedOrder.width_inches}&quot; × {selectedOrder.height_inches}&quot;</div>
                      <div><strong>Frame / Thick:</strong> {selectedOrder.frame_section} / {selectedOrder.door_thickness}</div>
                      <div><strong>Leaf / Qty:</strong> {selectedOrder.leaf_type} (Qty {selectedOrder.quantity})</div>
                      <div><strong>Polish:</strong> {selectedOrder.polish_shade}</div>
                      <div><strong>Carving:</strong> {selectedOrder.carving_pattern || '—'}</div>
                      <div><strong>Hardware:</strong> {selectedOrder.hardware || '—'}</div>
                      <div><strong>Order Date:</strong> {selectedOrder.created_at ? String(selectedOrder.created_at).slice(0, 10) : '—'}</div>
                      <div><strong>Delivery Date:</strong> {selectedOrder.expected_delivery_date}</div>
                      <div><strong>Total Agreed:</strong> {Number(selectedOrder.total_cost) > 0 ? formatINR(selectedOrder.total_cost) : 'Not Set'}</div>
                      <div><strong>Advance / Balance:</strong> {Number(selectedOrder.total_cost) > 0 ? `${formatINR(selectedOrder.advance_amount)} / ${formatINR(selectedOrder.balance_amount)}` : '—'}</div>
                      {(selectedOrder.custom_fields || []).map((cf, idx) => (
                        <div key={`ocf_${idx}`}><strong>{cf.label}:</strong> {cf.value}</div>
                      ))}
                      {selectedOrder.job_sheet_url && (
                        <div style={{ gridColumn: '1 / -1', marginTop: 4 }}>
                          <a
                            href={mediaUrl(selectedOrder.job_sheet_url)}
                            target="_blank"
                            rel="noreferrer"
                            className="btn btn-outline btn-sm"
                          >
                            📄 View Uploaded Job Sheet
                          </a>
                        </div>
                      )}
                    </div>
                  </div>

                  {/* Multi-Job Breakdown (if order contains 1 or more jobs) */}
                  {Array.isArray(selectedOrder.jobs) && selectedOrder.jobs.length > 0 && (
                    <div
                      style={{
                        padding: 14,
                        borderRadius: 10,
                        background: '#faf6f0',
                        border: '1px solid #e6dfd5',
                        display: 'flex',
                        flexDirection: 'column',
                        gap: 10,
                      }}
                    >
                      <h4 style={{ margin: 0, color: '#3b210e' }}>
                        Order Jobs Breakdown ({selectedOrder.jobs.length} {selectedOrder.jobs.length === 1 ? 'Job' : 'Jobs'})
                      </h4>
                      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(290px, 1fr))', gap: 10 }}>
                        {selectedOrder.jobs.map((job, jIdx) => (
                          <div
                            key={job.id || jIdx}
                            style={{
                              background: '#fff',
                              border: '1px solid #e6dfd5',
                              borderRadius: 10,
                              padding: 12,
                              display: 'flex',
                              gap: 10,
                              alignItems: 'flex-start',
                            }}
                          >
                            {job.ai_output_image_url ? (
                              <img
                                src={mediaUrl(job.ai_output_image_url)}
                                alt={job.job_code || `Job ${jIdx + 1}`}
                                style={{
                                  width: 58,
                                  height: 80,
                                  objectFit: 'contain',
                                  background: '#fff',
                                  borderRadius: 6,
                                  border: '1px solid #eee',
                                  cursor: 'zoom-in',
                                }}
                                onClick={() =>
                                  setLightboxImage({
                                    url: mediaUrl(job.ai_output_image_url),
                                    title: `${job.job_code || `Job #${jIdx + 1}`} • ${job.woodwork_category}`,
                                  })
                                }
                              />
                            ) : (
                              <div
                                style={{
                                  width: 58,
                                  height: 80,
                                  background: '#f6f3ee',
                                  borderRadius: 6,
                                  display: 'flex',
                                  alignItems: 'center',
                                  justifyContent: 'center',
                                  fontSize: 11,
                                  fontWeight: 700,
                                  color: '#6b3e1d',
                                }}
                              >
                                #{job.job_index || jIdx + 1}
                              </div>
                            )}
                            <div style={{ flex: 1, fontSize: 12.5, lineHeight: 1.45 }}>
                              <div style={{ fontWeight: 800, color: '#3b210e' }}>
                                Job #{job.job_index || jIdx + 1}: {job.woodwork_category} (Qty {job.quantity})
                              </div>
                              <div>
                                {job.width_inches}&quot; × {job.height_inches}&quot; • {job.leaf_type} • {job.wood_species}
                              </div>
                              <div style={{ color: '#6f6256' }}>
                                {job.frame_section} • {job.door_thickness} • {job.polish_shade}
                              </div>
                              {job.carving_pattern && <div><strong>Carving:</strong> {job.carving_pattern}</div>}
                              {job.hardware && <div><strong>Hardware:</strong> {job.hardware}</div>}
                              {job.workshop_notes && <div><strong>Notes:</strong> {job.workshop_notes}</div>}
                              {(job.custom_fields || []).map((cf, cIdx) => (
                                <div key={`jcf_${cIdx}`}>
                                  <strong>{cf.label}:</strong> {cf.value}
                                </div>
                              ))}
                            </div>
                          </div>
                        ))}
                      </div>
                    </div>
                  )}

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

                  {(() => {
                    const { doneCount, total, latest } = getLatestProcessInfo(selectedOrder);
                    const pct = Math.round((doneCount / Math.max(1, total)) * 100);
                    const title = latest
                      ? `${latest.s_no}. ${latest.process_name}`
                      : selectedOrder.current_stage_name || 'Pending / New Job';
                    return (
                      <div
                        style={{
                          padding: 14,
                          borderRadius: 10,
                          background: '#faf6f0',
                          border: '1px solid #e6dfd5',
                        }}
                      >
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
                          <h4 style={{ margin: 0, color: '#3b210e' }}>Latest Production Status</h4>
                          <span className="badge badge-stage">
                            {doneCount} / {total} Processes Done ({pct}%)
                          </span>
                        </div>
                        <div style={{ fontSize: 15, fontWeight: 700, color: '#2d180a', marginBottom: 8 }}>
                          {title}
                        </div>
                        {latest ? (
                          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 12, fontSize: 12.5, color: '#6f6256' }}>
                            {latest.planning_date && latest.planning_date !== '-' && (
                              <span><strong>Planned:</strong> {latest.planning_date}</span>
                            )}
                            {latest.actual_date && latest.actual_date !== '-' && (
                              <span><strong>Actual:</strong> {latest.actual_date}</span>
                            )}
                            {latest.updated_at && (
                              <span><strong>Updated:</strong> {String(latest.updated_at).slice(0, 16)}</span>
                            )}
                            {latest.updated_by_name && (
                              <span><strong>By:</strong> {latest.updated_by_name}</span>
                            )}
                          </div>
                        ) : (
                          <div style={{ fontSize: 12.5, color: '#6f6256' }}>
                            No production steps updated yet by workshop.
                          </div>
                        )}
                      </div>
                    );
                  })()}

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

              {/* TAB: 31-STEP PROCESS SCHEDULE */}
              {detailTab === 'schedule' && (
                <div className="card">
                  <div className="pricing-card-head">
                    <div>
                      <h3>31-Step Workshop Process Schedule</h3>
                      <p>Live planning &amp; actual completion dates synced from Sales &amp; Production apps</p>
                    </div>
                  </div>
                  <div className="table-wrap">
                    <table>
                      <thead>
                        <tr>
                          <th style={{ width: 64 }}>S.No</th>
                          <th>Process Name</th>
                          <th style={{ width: 150 }}>Planning Date</th>
                          <th style={{ width: 150 }}>Actual Date</th>
                          <th>Notes</th>
                        </tr>
                      </thead>
                      <tbody>
                        {(selectedOrder.process_steps || []).length === 0 ? (
                          <tr>
                            <td colSpan={5} style={{ textAlign: 'center', color: '#6f6256', padding: 24 }}>
                              No process steps recorded yet for this order.
                            </td>
                          </tr>
                        ) : (
                          (selectedOrder.process_steps || []).map((step) => (
                            <tr key={step.s_no}>
                              <td style={{ fontWeight: 700 }}>{step.s_no}</td>
                              <td style={{ fontWeight: 600 }}>{step.process_name}</td>
                              <td>{step.planning_date || '—'}</td>
                              <td>
                                {step.actual_date && step.actual_date !== '-' ? (
                                  <span className="badge badge-active">{step.actual_date}</span>
                                ) : (
                                  '—'
                                )}
                              </td>
                              <td style={{ color: '#6f6256', fontSize: 12.5 }}>{step.notes || '—'}</td>
                            </tr>
                          ))
                        )}
                      </tbody>
                    </table>
                  </div>
                </div>
              )}
            </>
          )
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

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>Orders &amp; Live Production List</h2>
          <p>All custom door &amp; woodwork orders with auto price calculation, workshop assignment &amp; delivery tracking</p>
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
                <th>Price / Balance</th>
                <th>Production / Place</th>
                <th>Order / Delivery Date</th>
                <th>Live Stage</th>
                <th>Action</th>
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr><td colSpan={9}>Loading orders...</td></tr>
              ) : orders.length === 0 ? (
                <tr><td colSpan={9}>No orders found.</td></tr>
              ) : (
                orders.map((o) => {
                  const isReached = Boolean(o.is_delivery_reached || o.is_delayed);
                  const hasPrice = Number(o.total_cost) > 0;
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
                        {o.branch_name && <div style={{ fontSize: 11.5, color: '#6b3e1d', fontWeight: 600 }}>{o.branch_name}</div>}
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
                        <div style={{ fontWeight: 600 }}>
                          {o.woodwork_category}
                          {Number(o.job_count || (o.jobs || []).length || 1) > 1 && (
                            <span className="badge badge-stage" style={{ marginLeft: 6, fontSize: 10.5 }}>
                              {o.job_count || o.jobs.length} Jobs • Qty {o.quantity}
                            </span>
                          )}
                        </div>
                        <div style={{ fontSize: 12, color: '#6f6256' }}>
                          {o.wood_species} • {o.width_inches}&quot;×{o.height_inches}&quot; • {o.leaf_type}
                        </div>
                      </td>
                      <td>
                        {hasPrice ? (
                          <div>
                            <div style={{ fontWeight: 800, color: '#3b210e', fontFamily: 'Consolas, monospace' }}>
                              {formatINR(o.total_cost)}
                            </div>
                            <div style={{ fontSize: 11.5, color: Number(o.balance_amount) > 0 ? '#b26a00' : '#1f7a4c' }}>
                              Bal: {formatINR(o.balance_amount)}
                            </div>
                          </div>
                        ) : (
                          <span className="badge badge-warning">Not Priced</span>
                        )}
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
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          <button
                            className="btn btn-primary btn-sm"
                            onClick={() => openOrderDetail(o.id, 'pricing')}
                            title="Calculate & save price from order details"
                          >
                            💰 Price
                          </button>
                          <button
                            className="btn btn-outline btn-sm"
                            onClick={() => openOrderDetail(o.id, 'specs')}
                          >
                            Inspect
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
