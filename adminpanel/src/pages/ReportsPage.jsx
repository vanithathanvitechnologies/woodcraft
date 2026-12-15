import { useEffect, useState } from 'react';
import { API_BASE, apiRequest, getToken } from '../api';
import { formatINR } from '../utils/pricingCalculator';

export default function ReportsPage() {
  const [report, setReport] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [drillModal, setDrillModal] = useState(null); // { title, loading, orders, error }

  // Order & Job & Half/Full Payment Report Tables with Date-wise Filter & Excel Export
  const [tableOrders, setTableOrders] = useState([]);
  const [tableJobs, setTableJobs] = useState([]);
  const [paymentSummary, setPaymentSummary] = useState(null);
  const [deliverySummary, setDeliverySummary] = useState(null);
  const [tableLoading, setTableLoading] = useState(true);
  const [reportViewTab, setReportViewTab] = useState('orders'); // orders | jobs | half_payment | full_payment
  const [dateField, setDateField] = useState('created_at');
  const [fromDate, setFromDate] = useState('');
  const [toDate, setToDate] = useState('');
  const [tableFilter, setTableFilter] = useState('all');
  const [deliveryFilter, setDeliveryFilter] = useState('all');
  const [tableSearch, setTableSearch] = useState('');

  // Price Unlock Code guard for viewing Half/Full Payment rupee totals
  const [priceUnlocked, setPriceUnlocked] = useState(false);
  const [showUnlockModal, setShowUnlockModal] = useState(false);
  const [unlockCodeInput, setUnlockCodeInput] = useState('');
  const [unlockError, setUnlockError] = useState('');
  const [unlockLoading, setUnlockLoading] = useState(false);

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

  function buildOrderReportParams(extra = {}) {
    const qs = new URLSearchParams();
    qs.set('date_field', dateField);
    qs.set('filter', tableFilter);
    if (deliveryFilter !== 'all') qs.set('delivery_status', deliveryFilter);
    if (fromDate) qs.set('from_date', fromDate);
    if (toDate) qs.set('to_date', toDate);
    if (tableSearch.trim()) qs.set('search', tableSearch.trim());
    for (const [k, v] of Object.entries(extra)) {
      if (v) qs.set(k, v);
    }
    return qs.toString();
  }

  async function loadOrderTable() {
    setTableLoading(true);
    try {
      const data = await apiRequest(`/reports/orders?${buildOrderReportParams()}`);
      setTableOrders(data.orders || []);
      setTableJobs(data.jobs_list || []);
      setPaymentSummary(data.payment_summary || null);
      setDeliverySummary(data.delivery_summary || null);
    } catch {
      // Fallback to existing /orders endpoint if live php_api/reports.php isn't updated on server yet
      try {
        const res = await apiRequest('/orders');
        const raw = res.orders || [];
        const q = tableSearch.trim().toLowerCase();
        const filtered = raw
          .map((o) => {
            const tot = Number(o.total_cost || 0);
            const adv = Number(o.advance_amount || 0);
            const bal = Math.max(0, tot - adv);
            const pStatus = tot > 0 && bal <= 0.01 ? 'full_payment' : (tot > 0 && adv > 0 && bal > 0.01 ? 'half_payment' : 'unpaid');
            const orderDate = o.created_at ? String(o.created_at).slice(0, 10) : '';
            const jobs = Array.isArray(o.jobs) && o.jobs.length ? o.jobs : [o];
            return {
              ...o,
              order_date: orderDate,
              delivery_status: o.delivery_status || 'pending',
              payment_status: pStatus,
              balance_amount: bal,
              jobs,
              job_count: jobs.length,
              process_total_steps: jobs.length * 31,
              jobs_summary: jobs
                .map((j, i) => `Job ${i + 1}: ${j.woodwork_category || o.woodwork_category} (${j.width_inches}x${j.height_inches}, Qty ${j.quantity || 1})`)
                .join(' | '),
            };
          })
          .filter((o) => {
            const dVal = dateField === 'expected_delivery_date' ? String(o.expected_delivery_date || '').slice(0, 10) : o.order_date;
            if (fromDate && dVal < fromDate) return false;
            if (toDate && dVal > toDate) return false;
            if (tableFilter === 'pending' && Number(o.current_stage) >= 8) return false;
            if (tableFilter === 'completed' && Number(o.current_stage) !== 8) return false;
            if (tableFilter === 'red_alert' && Number(o.red_alert_count || 0) <= 0) return false;
            if (deliveryFilter !== 'all' && o.delivery_status !== deliveryFilter) return false;
            if (q && !`${o.job_id} ${o.customer_name} ${o.customer_mobile} ${o.wood_species}`.toLowerCase().includes(q)) return false;
            return true;
          });

        const jobsFlat = [];
        const pSum = { half_payment_count: 0, half_payment_total: 0, half_payment_paid: 0, half_payment_balance: 0, full_payment_count: 0, full_payment_total: 0, unpaid_count: 0 };
        const dSum = { pending: 0, half_delivery: 0, full_delivery: 0 };
        for (const o of filtered) {
          if (dSum[o.delivery_status] !== undefined) dSum[o.delivery_status]++;
          if (o.payment_status === 'half_payment') {
            pSum.half_payment_count++;
            pSum.half_payment_total += Number(o.total_cost || 0);
            pSum.half_payment_paid += Number(o.advance_amount || 0);
            pSum.half_payment_balance += Number(o.balance_amount || 0);
          } else if (o.payment_status === 'full_payment') {
            pSum.full_payment_count++;
            pSum.full_payment_total += Number(o.total_cost || 0);
          } else {
            pSum.unpaid_count++;
          }
          o.jobs.forEach((j, idx) => {
            jobsFlat.push({
              order_id: o.id,
              job_id: o.job_id,
              branch_name: o.branch_name || 'Main Branch',
              job_index: j.job_index || idx + 1,
              customer_name: o.customer_name,
              customer_mobile: o.customer_mobile,
              woodwork_category: j.woodwork_category || o.woodwork_category,
              wood_species: j.wood_species || o.wood_species,
              width_inches: j.width_inches || o.width_inches,
              height_inches: j.height_inches || o.height_inches,
              frame_section: j.frame_section || o.frame_section,
              leaf_type: j.leaf_type || o.leaf_type,
              polish_shade: j.polish_shade || o.polish_shade,
              quantity: j.quantity || o.quantity || 1,
              order_date: o.order_date,
              expected_delivery_date: o.expected_delivery_date,
              delivery_status: o.delivery_status,
              payment_status: o.payment_status,
              current_stage_name: o.current_stage_name,
            });
          });
        }
        setTableOrders(filtered);
        setTableJobs(jobsFlat);
        setPaymentSummary(pSum);
        setDeliverySummary(dSum);
      } catch (err2) {
        setError(err2.message || 'Failed to load order report table');
      }
    } finally {
      setTableLoading(false);
    }
  }

  useEffect(() => {
    loadReport();
  }, []);

  useEffect(() => {
    loadOrderTable();
  }, [dateField, fromDate, toDate, tableFilter, deliveryFilter]);

  async function submitUnlockCode(e) {
    e.preventDefault();
    if (!unlockCodeInput.trim()) {
      setUnlockError('Enter Price Unlock Code');
      return;
    }
    setUnlockLoading(true);
    setUnlockError('');
    try {
      try {
        await apiRequest('/master-settings/verify-price-code', {
          method: 'POST',
          body: JSON.stringify({ code: unlockCodeInput.trim() }),
        });
      } catch (firstErr) {
        if (String(firstErr?.message || '').toLowerCase().includes('route not found')) {
          await apiRequest('/orders/verify-price-code', {
            method: 'POST',
            body: JSON.stringify({ code: unlockCodeInput.trim() }),
          });
        } else {
          throw firstErr;
        }
      }
      setPriceUnlocked(true);
      setShowUnlockModal(false);
      setUnlockCodeInput('');
    } catch (err) {
      setUnlockError(err.message || 'Incorrect Price Unlock Code');
    } finally {
      setUnlockLoading(false);
    }
  }

  async function downloadExport(kind, exportType = 'orders', extraParams = {}) {
    try {
      const ext = kind === 'excel' ? 'xlsx' : 'csv';
      const endpoint = kind === 'excel' ? 'excel' : 'csv';
      const qs = buildOrderReportParams({ export_type: exportType, ...extraParams });
      const res = await fetch(`${API_BASE}/reports/export/${endpoint}?${qs}`, {
        headers: {
          Authorization: `Bearer ${getToken()}`,
          'X-Auth-Token': getToken() || '',
        },
      });
      const blob = await res.blob();
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `woodcraft-${exportType}-report.${ext}`;
      a.click();
      URL.revokeObjectURL(url);
    } catch {
      setError(`Failed to export ${kind.toUpperCase()} report`);
    }
  }

  function renderDeliveryBadge(status, qty, totalQty) {
    if (status === 'full_delivery') {
      return <span className="badge badge-active">Full Delivery</span>;
    }
    if (status === 'half_delivery') {
      return (
        <span className="badge badge-warning">
          Half Delivery{Number(qty) > 0 ? ` (${qty}/${totalQty || qty})` : ''}
        </span>
      );
    }
    return <span className="badge" style={{ background: '#f3efe9', color: '#6f6256' }}>Pending</span>;
  }

  function renderPaymentBadge(status) {
    if (status === 'full_payment') {
      return <span className="badge badge-active">Full Payment</span>;
    }
    if (status === 'half_payment') {
      return <span className="badge badge-warning">Half Payment</span>;
    }
    return <span className="badge" style={{ background: '#f3efe9', color: '#6f6256' }}>Unpaid / N/A</span>;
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

      {/* Order List, Job List & Half / Full Payment Report Section (Date-wise Filter + Excel Export) */}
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
            <h3 style={{ margin: 0, color: '#3b210e' }}>
              Orders, Jobs &amp; Payment Reports ({tableOrders.length} Orders • {tableJobs.length} Jobs)
            </h3>
            <div style={{ fontSize: 12, color: '#6f6256' }}>
              Date-wise filter across Orders, Individual Jobs, Half Payments &amp; Full Payments with Excel (.xlsx) export
            </div>
          </div>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
            <button
              type="button"
              className={`btn btn-sm ${priceUnlocked ? 'btn-primary' : 'btn-outline'}`}
              onClick={() => (priceUnlocked ? setPriceUnlocked(false) : setShowUnlockModal(true))}
            >
              {priceUnlocked ? '🔓 Lock Payment Amounts' : '🔒 Unlock Payment Amounts'}
            </button>
            <select
              className="input"
              style={{ width: 140 }}
              value={dateField}
              onChange={(e) => setDateField(e.target.value)}
            >
              <option value="created_at">Order Date</option>
              <option value="expected_delivery_date">Delivery Date</option>
            </select>
            <input
              type="date"
              className="input"
              style={{ width: 145 }}
              value={fromDate}
              onChange={(e) => setFromDate(e.target.value)}
              title="From Date"
            />
            <span style={{ fontSize: 12, color: '#6f6256' }}>to</span>
            <input
              type="date"
              className="input"
              style={{ width: 145 }}
              value={toDate}
              onChange={(e) => setToDate(e.target.value)}
              title="To Date"
            />
            <select
              className="input"
              style={{ width: 130 }}
              value={tableFilter}
              onChange={(e) => setTableFilter(e.target.value)}
            >
              <option value="all">All Stages</option>
              <option value="pending">Pending</option>
              <option value="red_alert">Red Alert</option>
              <option value="completed">Completed</option>
            </select>
            <select
              className="input"
              style={{ width: 145 }}
              value={deliveryFilter}
              onChange={(e) => setDeliveryFilter(e.target.value)}
            >
              <option value="all">All Delivery</option>
              <option value="pending">Delivery Pending</option>
              <option value="half_delivery">Half Delivery</option>
              <option value="full_delivery">Full Delivery</option>
            </select>
            <input
              className="input"
              style={{ width: 165 }}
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
            {(fromDate || toDate || tableSearch || tableFilter !== 'all' || deliveryFilter !== 'all') && (
              <button
                type="button"
                className="btn btn-outline btn-sm"
                onClick={() => {
                  setFromDate('');
                  setToDate('');
                  setTableSearch('');
                  setTableFilter('all');
                  setDeliveryFilter('all');
                }}
              >
                Reset
              </button>
            )}
            <button
              type="button"
              className="btn btn-primary btn-sm"
              style={{ background: '#1d6f42', borderColor: '#1d6f42' }}
              onClick={() =>
                downloadExport(
                  'excel',
                  reportViewTab === 'jobs' ? 'jobs' : 'orders',
                  reportViewTab === 'half_payment'
                    ? { payment_status: 'half_payment' }
                    : reportViewTab === 'full_payment'
                    ? { payment_status: 'full_payment' }
                    : {}
                )
              }
            >
              {reportViewTab === 'jobs' ? 'Export Jobs Excel' : 'Export Excel (.xlsx)'}
            </button>
          </div>
        </div>

        {/* Summary Pills for Delivery & Payment Split */}
        {paymentSummary && (
          <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap', marginBottom: 14 }}>
            <div style={{ padding: '8px 12px', borderRadius: 8, background: '#fff8e6', border: '1px solid #ebd29b', fontSize: 12.5 }}>
              <strong>💳 Half Payment Orders:</strong> {paymentSummary.half_payment_count}{' '}
              {priceUnlocked
                ? `(Paid: ${formatINR(paymentSummary.half_payment_paid)} • Balance: ${formatINR(paymentSummary.half_payment_balance)})`
                : '• 🔒 Amounts Locked'}
            </div>
            <div style={{ padding: '8px 12px', borderRadius: 8, background: '#eaf7ef', border: '1px solid #a5d6b8', fontSize: 12.5 }}>
              <strong>✅ Full Payment Orders:</strong> {paymentSummary.full_payment_count}{' '}
              {priceUnlocked
                ? `(Total Collected: ${formatINR(paymentSummary.full_payment_total)})`
                : '• 🔒 Amounts Locked'}
            </div>
            {deliverySummary && (
              <div style={{ padding: '8px 12px', borderRadius: 8, background: '#f5f2ed', border: '1px solid #dfd7cc', fontSize: 12.5 }}>
                <strong>🚚 Delivery:</strong> Full {deliverySummary.full_delivery} • Half {deliverySummary.half_delivery} • Pending {deliverySummary.pending}
              </div>
            )}
          </div>
        )}

        {/* Sub-Tabs: Orders List | Jobs List | Half Payment | Full Payment */}
        <div className="pricing-tabs" style={{ marginBottom: 14 }}>
          <button
            type="button"
            className={`pricing-tab ${reportViewTab === 'orders' ? 'active' : ''}`}
            onClick={() => setReportViewTab('orders')}
          >
            📦 Orders List ({tableOrders.length})
          </button>
          <button
            type="button"
            className={`pricing-tab ${reportViewTab === 'jobs' ? 'active' : ''}`}
            onClick={() => setReportViewTab('jobs')}
          >
            🪵 Job List Details ({tableJobs.length})
          </button>
          <button
            type="button"
            className={`pricing-tab ${reportViewTab === 'half_payment' ? 'active' : ''}`}
            onClick={() => setReportViewTab('half_payment')}
          >
            💳 Half Payment ({tableOrders.filter((o) => o.payment_status === 'half_payment').length})
          </button>
          <button
            type="button"
            className={`pricing-tab ${reportViewTab === 'full_payment' ? 'active' : ''}`}
            onClick={() => setReportViewTab('full_payment')}
          >
            ✅ Full Payment ({tableOrders.filter((o) => o.payment_status === 'full_payment').length})
          </button>
        </div>

        {tableLoading ? (
          <p style={{ color: '#6f6256' }}>Loading report data...</p>
        ) : reportViewTab === 'jobs' ? (
          tableJobs.length === 0 ? (
            <p style={{ color: '#6f6256' }}>No jobs match the selected date filter.</p>
          ) : (
            <div className="table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>Order ID</th>
                    <th>Job #</th>
                    <th>Branch</th>
                    <th>Customer</th>
                    <th>Category</th>
                    <th>Wood &amp; Size</th>
                    <th>Qty</th>
                    <th>Order Date</th>
                    <th>Delivery Date</th>
                    <th>Delivery</th>
                    <th>Payment</th>
                    <th>Stage</th>
                  </tr>
                </thead>
                <tbody>
                  {tableJobs.map((j, idx) => (
                    <tr key={`${j.order_id}_${j.job_index}_${idx}`}>
                      <td style={{ fontWeight: 700, color: '#3b210e' }}>{j.job_id}</td>
                      <td><strong>Job #{j.job_index}</strong></td>
                      <td>{j.branch_name || 'Main Branch'}</td>
                      <td>
                        <div style={{ fontWeight: 600 }}>{j.customer_name}</div>
                        <div style={{ fontSize: 11.5, color: '#6f6256' }}>{j.customer_mobile}</div>
                      </td>
                      <td style={{ fontWeight: 600 }}>{j.woodwork_category}</td>
                      <td style={{ fontSize: 12.5 }}>
                        {j.wood_species} • {j.width_inches}&quot;×{j.height_inches}&quot;
                        <div style={{ fontSize: 11, color: '#6f6256' }}>
                          {j.frame_section} • {j.leaf_type} • {j.polish_shade}
                        </div>
                      </td>
                      <td><strong>{j.quantity}</strong></td>
                      <td>{j.order_date}</td>
                      <td>{j.expected_delivery_date}</td>
                      <td>{renderDeliveryBadge(j.delivery_status)}</td>
                      <td>{renderPaymentBadge(j.payment_status)}</td>
                      <td><span className="badge badge-stage">{j.current_stage_name}</span></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )
        ) : (() => {
          const rows =
            reportViewTab === 'half_payment'
              ? tableOrders.filter((o) => o.payment_status === 'half_payment')
              : reportViewTab === 'full_payment'
              ? tableOrders.filter((o) => o.payment_status === 'full_payment')
              : tableOrders;
          if (rows.length === 0) {
            return <p style={{ color: '#6f6256' }}>No orders match this view and date filter.</p>;
          }
          return (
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
                    <th>Delivery Status</th>
                    <th>Payment Status</th>
                    {(reportViewTab === 'half_payment' || reportViewTab === 'full_payment') && (
                      <>
                        <th>Total</th>
                        <th>Paid (Advance)</th>
                        <th>Balance</th>
                      </>
                    )}
                    <th>Done Steps</th>
                    <th>Stage</th>
                  </tr>
                </thead>
                <tbody>
                  {rows.map((o) => (
                    <tr key={o.id}>
                      <td style={{ fontWeight: 700, color: '#3b210e' }}>{o.job_id}</td>
                      <td>{o.branch_name || 'Main Branch'}</td>
                      <td>{o.order_date || (o.created_at ? String(o.created_at).slice(0, 10) : '-')}</td>
                      <td style={{ fontWeight: 600 }}>{o.expected_delivery_date}</td>
                      <td>
                        <div style={{ fontWeight: 600 }}>{o.customer_name}</div>
                        <div style={{ fontSize: 11.5, color: '#6f6256' }}>{o.customer_mobile}</div>
                      </td>
                      <td style={{ maxWidth: 250, fontSize: 12.5 }}>{o.jobs_summary || o.woodwork_category}</td>
                      <td>{o.quantity}</td>
                      <td>{renderDeliveryBadge(o.delivery_status, o.delivered_qty, o.quantity)}</td>
                      <td>{renderPaymentBadge(o.payment_status)}</td>
                      {(reportViewTab === 'half_payment' || reportViewTab === 'full_payment') && (
                        <>
                          <td style={{ fontFamily: 'Consolas, monospace', fontWeight: 700 }}>
                            {priceUnlocked ? formatINR(o.total_cost) : '🔒'}
                          </td>
                          <td style={{ fontFamily: 'Consolas, monospace', color: '#1f7a4c', fontWeight: 700 }}>
                            {priceUnlocked ? formatINR(o.advance_amount) : '🔒'}
                          </td>
                          <td style={{ fontFamily: 'Consolas, monospace', color: '#b26a00', fontWeight: 700 }}>
                            {priceUnlocked ? formatINR(o.balance_amount) : '🔒'}
                          </td>
                        </>
                      )}
                      <td>
                        {o.process_done_count ?? 0} / {o.process_total_steps ?? 31}
                      </td>
                      <td>
                        <span className="badge badge-stage">{o.current_stage_name}</span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          );
        })()}
      </div>

      {showUnlockModal && (
        <div className="modal-backdrop" style={{ zIndex: 1200 }} onClick={() => setShowUnlockModal(false)}>
          <div className="modal" style={{ maxWidth: 420 }} onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>🔒 Enter Price Unlock Code</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setShowUnlockModal(false)}>
                Close
              </button>
            </div>
            <form onSubmit={submitUnlockCode} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <p style={{ margin: 0, fontSize: 13.5, color: '#6f6256' }}>
                Enter the Price Unlock Code to reveal Half Payment &amp; Full Payment rupee totals.
              </p>
              {unlockError && <div className="alert-error">{unlockError}</div>}
              <div className="form-field">
                <label>Price Unlock Code *</label>
                <input
                  type="password"
                  className="input"
                  autoFocus
                  placeholder="Enter Price Unlock Code"
                  value={unlockCodeInput}
                  onChange={(e) => setUnlockCodeInput(e.target.value)}
                />
              </div>
              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
                <button type="button" className="btn btn-outline" onClick={() => setShowUnlockModal(false)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary" disabled={unlockLoading}>
                  {unlockLoading ? 'Verifying...' : '🔓 Unlock'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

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
