import { useEffect, useState } from 'react';
import { API_BASE, apiRequest, getToken } from '../api';

export default function ReportsPage() {
  const [report, setReport] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [drillModal, setDrillModal] = useState(null); // { title, loading, orders, error }

  // Order Table with Date-wise Filter & Excel Export
  const [tableOrders, setTableOrders] = useState([]);
  const [tableLoading, setTableLoading] = useState(true);
  const [dateField, setDateField] = useState('created_at');
  const [fromDate, setFromDate] = useState('');
  const [toDate, setToDate] = useState('');
  const [tableFilter, setTableFilter] = useState('all');
  const [tableSearch, setTableSearch] = useState('');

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

  function buildOrderReportParams() {
    const qs = new URLSearchParams();
    qs.set('date_field', dateField);
    qs.set('filter', tableFilter);
    if (fromDate) qs.set('from_date', fromDate);
    if (toDate) qs.set('to_date', toDate);
    if (tableSearch.trim()) qs.set('search', tableSearch.trim());
    return qs.toString();
  }

  async function loadOrderTable() {
    setTableLoading(true);
    try {
      const data = await apiRequest(`/reports/orders?${buildOrderReportParams()}`);
      setTableOrders(data.orders || []);
    } catch (err) {
      setError(err.message || 'Failed to load order report table');
    } finally {
      setTableLoading(false);
    }
  }

  useEffect(() => {
    loadReport();
  }, []);

  useEffect(() => {
    loadOrderTable();
  }, [dateField, fromDate, toDate, tableFilter]);

  async function downloadExport(kind) {
    try {
      const ext = kind === 'excel' ? 'xlsx' : 'csv';
      const endpoint = kind === 'excel' ? 'excel' : 'csv';
      const res = await fetch(`${API_BASE}/reports/export/${endpoint}?${buildOrderReportParams()}`, {
        headers: {
          Authorization: `Bearer ${getToken()}`,
          'X-Auth-Token': getToken() || '',
        },
      });
      const blob = await res.blob();
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `woodcraft-orders-report.${ext}`;
      a.click();
      URL.revokeObjectURL(url);
    } catch {
      setError(`Failed to export ${kind.toUpperCase()} report`);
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
          <button className="btn btn-outline" onClick={() => { loadReport(); loadOrderTable(); }}>Refresh</button>
          <button
            className="btn btn-primary"
            style={{ background: '#1d6f42', borderColor: '#1d6f42' }}
            onClick={() => downloadExport('excel')}
          >
            Export Excel (.xlsx)
          </button>
          <button className="btn btn-outline" onClick={() => downloadExport('csv')}>Export CSV</button>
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

      {/* Order Table with Date-wise Filter & Excel Export */}
      <div className="card" style={{ marginTop: 18 }}>
        <div
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            flexWrap: 'wrap',
            gap: 10,
            marginBottom: 14,
          }}
        >
          <div>
            <h3 style={{ margin: 0, color: '#3b210e' }}>Orders Report Table ({tableOrders.length})</h3>
            <div style={{ fontSize: 12, color: '#6f6256' }}>
              Filter by Order Date or Delivery Date and export the filtered rows directly to Excel (.xlsx)
            </div>
          </div>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
            <select
              className="input"
              style={{ width: 150 }}
              value={dateField}
              onChange={(e) => setDateField(e.target.value)}
            >
              <option value="created_at">Order Date</option>
              <option value="expected_delivery_date">Delivery Date</option>
            </select>
            <input
              type="date"
              className="input"
              style={{ width: 150 }}
              value={fromDate}
              onChange={(e) => setFromDate(e.target.value)}
              title="From Date"
            />
            <span style={{ fontSize: 12, color: '#6f6256' }}>to</span>
            <input
              type="date"
              className="input"
              style={{ width: 150 }}
              value={toDate}
              onChange={(e) => setToDate(e.target.value)}
              title="To Date"
            />
            <select
              className="input"
              style={{ width: 135 }}
              value={tableFilter}
              onChange={(e) => setTableFilter(e.target.value)}
            >
              <option value="all">All Status</option>
              <option value="pending">Pending</option>
              <option value="red_alert">Red Alert</option>
              <option value="completed">Completed</option>
            </select>
            <input
              className="input"
              style={{ width: 170 }}
              placeholder="Search Job ID / Customer..."
              value={tableSearch}
              onChange={(e) => setTableSearch(e.target.value)}
              onKeyDown={(e) => {
                if (e.key === 'Enter') loadOrderTable();
              }}
            />
            <button type="button" className="btn btn-outline btn-sm" onClick={loadOrderTable}>
              Filter
            </button>
            {(fromDate || toDate || tableSearch || tableFilter !== 'all') && (
              <button
                type="button"
                className="btn btn-outline btn-sm"
                onClick={() => {
                  setFromDate('');
                  setToDate('');
                  setTableSearch('');
                  setTableFilter('all');
                }}
              >
                Reset
              </button>
            )}
            <button
              type="button"
              className="btn btn-primary btn-sm"
              style={{ background: '#1d6f42', borderColor: '#1d6f42' }}
              onClick={() => downloadExport('excel')}
            >
              Excel (.xlsx)
            </button>
          </div>
        </div>

        {tableLoading ? (
          <p style={{ color: '#6f6256' }}>Loading order table...</p>
        ) : tableOrders.length === 0 ? (
          <p style={{ color: '#6f6256' }}>No orders match the selected date filter.</p>
        ) : (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Job ID</th>
                  <th>Branch</th>
                  <th>Order Date</th>
                  <th>Delivery Date</th>
                  <th>Customer</th>
                  <th>Jobs Breakdown</th>
                  <th>Qty</th>
                  <th>Dates Set</th>
                  <th>Done Steps</th>
                  <th>Stage</th>
                  <th>Priority</th>
                </tr>
              </thead>
              <tbody>
                {tableOrders.map((o) => (
                  <tr key={o.id}>
                    <td style={{ fontWeight: 700, color: '#3b210e' }}>{o.job_id}</td>
                    <td>{o.branch_name || 'Main Branch'}</td>
                    <td>{o.order_date || (o.created_at ? String(o.created_at).slice(0, 10) : '-')}</td>
                    <td style={{ fontWeight: 600 }}>{o.expected_delivery_date}</td>
                    <td>
                      <div style={{ fontWeight: 600 }}>{o.customer_name}</div>
                      <div style={{ fontSize: 11.5, color: '#6f6256' }}>{o.customer_mobile}</div>
                    </td>
                    <td style={{ maxWidth: 260, fontSize: 12.5 }}>{o.jobs_summary || o.woodwork_category}</td>
                    <td>{o.quantity}</td>
                    <td>{o.process_planned_count ?? 0}</td>
                    <td>
                      {o.process_done_count ?? 0} / {o.process_total_steps ?? 31}
                    </td>
                    <td>
                      <span className="badge badge-stage">{o.current_stage_name}</span>
                    </td>
                    <td>{o.priority}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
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
