import { useEffect, useState } from 'react';
import { API_BASE, apiRequest, getToken } from '../api';

export default function ReportsPage() {
  const [report, setReport] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [drillModal, setDrillModal] = useState(null); // { title, loading, orders, error }

  async function openOrdersDrilldown(title, query, filterFn) {
    setDrillModal({ title, loading: true, orders: [], error: '' });
    try {
      const data = await apiRequest(`/orders${query}`);
      const all = data.orders || [];
      const filtered = filterFn ? all.filter(filterFn) : all;
      setDrillModal({ title, loading: false, orders: filtered, error: '' });
    } catch (err) {
      setDrillModal({ title, loading: false, orders: [], error: err.message || 'Failed to load orders' });
    }
  }

  async function loadReport() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest('/reports/summary');
      setReport(data);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadReport();
  }, []);

  async function downloadCsv() {
    try {
      const res = await fetch(`${API_BASE}/reports/export/csv`, {
        headers: {
          Authorization: `Bearer ${getToken()}`,
          'X-Auth-Token': getToken() || '',
        },
      });
      const blob = await res.blob();
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = 'woodcraft-orders-report.csv';
      a.click();
      URL.revokeObjectURL(url);
    } catch {
      setError('Failed to export CSV report');
    }
  }

  if (loading) return <div className="card">Loading WoodCraft dashboard...</div>;
  if (error) return <div className="alert-error">{error}</div>;
  if (!report) return null;

  const { kpis, by_stage, by_wood, by_category, by_salesperson } = report;
  const maxStageCount = Math.max(1, ...(by_stage || []).map((x) => Number(x.count)));
  const maxWoodCount = Math.max(1, ...(by_wood || []).map((x) => Number(x.order_count)));

  const pendingOrders = Number(kpis.pending_orders ?? kpis.active_orders ?? 0);
  const reachedIncomplete = Number(kpis.delivery_reached_incomplete_orders ?? kpis.delayed_orders ?? 0);
  const dueSoon = Number(kpis.due_soon_orders ?? 0);

  const statCards = [
    { label: 'Total Customers', value: kpis.total_customers || 0, sub: `${kpis.active_staff || 0} active staff`, icon: '👥', bg: '#e8f1fd', color: '#2563eb' },
    { label: 'Pending Orders', value: pendingOrders, sub: `${dueSoon} due within 2 days`, icon: '⏳', bg: '#fef3c7', color: '#d97706' },
    { label: 'Delivery Reached (Incomplete)', value: reachedIncomplete, sub: `${kpis.blocked_orders || 0} workshop blockers`, icon: '🚨', bg: '#fdecec', color: '#b83227' },
    { label: 'Completed / Ready', value: kpis.completed_orders || 0, sub: `${kpis.total_orders || 0} total orders`, icon: '✅', bg: '#dcfce7', color: '#16a34a' },
  ];

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>WoodCraft Dashboard & Reports</h2>
          <p>Real-time pending orders, delivery alerts, workshop stage progress, and team activity</p>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          <button className="btn btn-outline" onClick={loadReport}>Refresh</button>
          <button className="btn btn-primary" onClick={downloadCsv}>Export CSV Report</button>
        </div>
      </div>

      {/* KPI Summary Cards */}
      <div className="kpi-grid">
        {statCards.map((c) => (
          <div className="kpi-card" key={c.label} style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <div
              style={{
                width: 50,
                height: 50,
                borderRadius: 14,
                background: c.bg,
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontSize: 22,
                flexShrink: 0,
              }}
            >
              {c.icon}
            </div>
            <div>
              <div className="label">{c.label}</div>
              <div className="value" style={{ fontSize: 24, marginTop: 2, color: c.color }}>{c.value}</div>
              <div className="sub">{c.sub}</div>
            </div>
          </div>
        ))}
      </div>

      <div className="two-col">
        <div className="card">
          <h3 style={{ marginBottom: 16, color: '#3b210e' }}>Orders by Production Stage</h3>
          {(by_stage || []).length === 0 ? (
            <p style={{ color: '#6f6256' }}>No stage data yet.</p>
          ) : (
            by_stage.map((s) => {
              const cnt = Number(s.count);
              return (
                <div
                  className="bar-row"
                  key={`${s.stage_number}-${s.stage_name}`}
                  style={{ cursor: 'pointer' }}
                  title="Click to view matching orders"
                  onClick={() =>
                    openOrdersDrilldown(
                      `${s.stage_number}. ${s.stage_name}`,
                      `?stage=${encodeURIComponent(s.stage_number)}`,
                      (o) => String(o.current_stage_name || '').trim() === String(s.stage_name || '').trim(),
                    )
                  }
                >
                  <div className="bar-label">{s.stage_number}. {s.stage_name}</div>
                  <div className="bar-track">
                    <div className="bar-fill" style={{ width: `${(cnt / maxStageCount) * 100}%` }} />
                  </div>
                  <div className="bar-val" style={{ textDecoration: 'underline' }}>
                    {cnt} {cnt === 1 ? 'job' : 'jobs'}
                  </div>
                </div>
              );
            })
          )}
        </div>

        <div className="card">
          <h3 style={{ marginBottom: 16, color: '#3b210e' }}>Orders by Wood Species</h3>
          {(by_wood || []).length === 0 ? (
            <p style={{ color: '#6f6256' }}>No wood species data yet.</p>
          ) : (
            by_wood.map((w) => {
              const cnt = Number(w.order_count);
              return (
                <div
                  className="bar-row"
                  key={w.wood_species}
                  style={{ cursor: 'pointer' }}
                  title="Click to view matching orders"
                  onClick={() =>
                    openOrdersDrilldown(
                      `${w.wood_species} Orders`,
                      '',
                      (o) => String(o.wood_species || '').trim() === String(w.wood_species || '').trim(),
                    )
                  }
                >
                  <div className="bar-label">{w.wood_species}</div>
                  <div className="bar-track">
                    <div className="bar-fill" style={{ width: `${(cnt / maxWoodCount) * 100}%` }} />
                  </div>
                  <div className="bar-val" style={{ textDecoration: 'underline' }}>
                    {cnt} {cnt === 1 ? 'order' : 'orders'}
                  </div>
                </div>
              );
            })
          )}
        </div>

        <div className="card">
          <h3 style={{ marginBottom: 14, color: '#3b210e' }}>Woodwork Categories</h3>
          <table>
            <thead>
              <tr><th>Category</th><th>Orders</th><th>Pending</th></tr>
            </thead>
            <tbody>
              {(by_category || []).map((c) => (
                <tr key={c.woodwork_category}>
                  <td style={{ fontWeight: 600 }}>{c.woodwork_category}</td>
                  <td>{c.order_count}</td>
                  <td style={{ fontWeight: 700, color: '#c87a12' }}>{c.pending_count ?? 0}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        <div className="card">
          <h3 style={{ marginBottom: 14, color: '#3b210e' }}>Sales Team Activity</h3>
          <table>
            <thead>
              <tr><th>Sales Person</th><th>Orders</th><th>Completed</th></tr>
            </thead>
            <tbody>
              {(by_salesperson || []).map((sp) => (
                <tr key={sp.sales_name}>
                  <td style={{ fontWeight: 600 }}>{sp.sales_name}</td>
                  <td>{sp.order_count}</td>
                  <td style={{ fontWeight: 700, color: '#1f7a4c' }}>{sp.completed_count ?? 0}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {drillModal && (
        <div className="modal-backdrop" onClick={() => setDrillModal(null)}>
          <div className="modal modal-lg" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>
                {drillModal.title} ({drillModal.orders.length}{' '}
                {drillModal.orders.length === 1 ? 'job' : 'jobs'})
              </h3>
              <button className="btn btn-outline btn-sm" onClick={() => setDrillModal(null)}>
                Close
              </button>
            </div>
            {drillModal.loading ? (
              <p>Loading matching orders...</p>
            ) : drillModal.error ? (
              <div className="alert-error">{drillModal.error}</div>
            ) : drillModal.orders.length === 0 ? (
              <p style={{ color: '#6f6256' }}>No matching orders found.</p>
            ) : (
              <div className="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th>Job ID</th>
                      <th>Customer</th>
                      <th>Woodwork</th>
                      <th>Production / Place</th>
                      <th>Order / Delivery</th>
                      <th>Stage</th>
                    </tr>
                  </thead>
                  <tbody>
                    {drillModal.orders.map((o) => (
                      <tr key={o.id}>
                        <td style={{ fontWeight: 700, color: '#3b210e' }}>{o.job_id}</td>
                        <td>
                          <div style={{ fontWeight: 600 }}>{o.customer_name}</div>
                          <div style={{ fontSize: 12, color: '#6f6256' }}>{o.customer_mobile}</div>
                        </td>
                        <td>
                          <div style={{ fontWeight: 600 }}>{o.woodwork_category}</div>
                          <div style={{ fontSize: 12, color: '#6f6256' }}>
                            {o.wood_species} • {o.width_inches}&quot;×{o.height_inches}&quot;
                          </div>
                        </td>
                        <td>
                          <div style={{ fontWeight: 600 }}>{o.assigned_production_user_name || 'Unassigned'}</div>
                          <div style={{ fontSize: 12, color: '#6f6256' }}>{o.production_place || '—'}</div>
                        </td>
                        <td>
                          <div style={{ fontSize: 12, color: '#6f6256' }}>
                            Order: {o.created_at ? String(o.created_at).slice(0, 10) : '—'}
                          </div>
                          <div style={{ fontWeight: 600 }}>Delivery: {o.expected_delivery_date}</div>
                        </td>
                        <td>
                          <span className="badge badge-stage">
                            {o.current_stage}/8 {o.current_stage_name}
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
    </div>
  );
}
