import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { API_BASE, apiRequest, getToken } from '../api';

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

function todayIso() {
  const d = new Date();
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

function addDaysIso(offsetDays) {
  const d = new Date();
  d.setDate(d.getDate() + offsetDays);
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

function formatShortDate(iso) {
  if (!iso || !/^\d{4}-\d{2}-\d{2}/.test(iso)) return '';
  return `${iso.slice(8, 10)}.${iso.slice(5, 7)}.${iso.slice(2, 4)}`;
}

export default function ReadymadeReportPage() {
  const navigate = useNavigate();

  // Report Banner Customization (Row 1 of exported Excel)
  const [reportTitle, setReportTitle] = useState('CHENNAI & THANJAVUR DIVISION READYMADE REPORT');
  const [reportDate, setReportDate] = useState(() => todayIso());

  // Comprehensive Filters
  const [dateField, setDateField] = useState('order_date'); // order_date | expected_delivery_date
  const [fromDate, setFromDate] = useState('');
  const [toDate, setToDate] = useState('');
  const [inchargeName, setInchargeName] = useState('all');
  const [branchName, setBranchName] = useState('all');
  const [holdStatus, setHoldStatus] = useState('all');
  const [deliveryStatus, setDeliveryStatus] = useState('all');
  const [stage, setStage] = useState('all');
  const [category, setCategory] = useState('all');
  const [woodSpecies, setWoodSpecies] = useState('all');
  const [priority, setPriority] = useState('all');
  const [paymentStatus, setPaymentStatus] = useState('all');
  const [highlightOnly, setHighlightOnly] = useState(false);
  const [missingOnly, setMissingOnly] = useState(false);
  const [hasBlocker, setHasBlocker] = useState(false);
  const [redAlertOnly, setRedAlertOnly] = useState(false);
  const [search, setSearch] = useState('');
  const [sortBy, setSortBy] = useState('incharge');

  // Data state
  const [rows, setRows] = useState([]);
  const [bannerTitle, setBannerTitle] = useState('');
  const [summary, setSummary] = useState({
    total_orders: 0,
    hold_count: 0,
    today_delivery_count: 0,
    half_delivery_count: 0,
    highlighted_count: 0,
    missing_details_count: 0,
    overdue_count: 0,
  });
  const [filterOptions, setFilterOptions] = useState({
    incharge_names: [],
    branches: [],
    categories: [],
    wood_species: [],
    priorities: [],
  });
  const [loading, setLoading] = useState(true);
  const [exporting, setExporting] = useState('');
  const [error, setError] = useState('');

  function buildQueryParams() {
    const qs = new URLSearchParams();
    qs.set('date_field', dateField);
    if (fromDate) qs.set('from_date', fromDate);
    if (toDate) qs.set('to_date', toDate);
    if (inchargeName !== 'all') qs.set('incharge_name', inchargeName);
    if (branchName !== 'all') qs.set('branch_name', branchName);
    if (holdStatus !== 'all') qs.set('hold_status', holdStatus);
    if (deliveryStatus !== 'all') qs.set('delivery_status', deliveryStatus);
    if (stage !== 'all') qs.set('stage', stage);
    if (category !== 'all') qs.set('category', category);
    if (woodSpecies !== 'all') qs.set('wood_species', woodSpecies);
    if (priority !== 'all') qs.set('priority', priority);
    if (paymentStatus !== 'all') qs.set('payment_status', paymentStatus);
    if (highlightOnly) qs.set('highlight_only', 'true');
    if (missingOnly) qs.set('missing_only', 'true');
    if (hasBlocker) qs.set('has_blocker', 'true');
    if (redAlertOnly) qs.set('red_alert_only', 'true');
    if (search.trim()) qs.set('search', search.trim());
    if (sortBy) qs.set('sort_by', sortBy);
    if (reportTitle.trim()) qs.set('report_title', reportTitle.trim());
    if (reportDate) qs.set('report_date', reportDate);
    return qs.toString();
  }

  async function loadReport() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest(`/reports/readymade?${buildQueryParams()}`);
      setRows(data.rows || []);
      setBannerTitle(data.banner_title || `${reportTitle.trim().toUpperCase()} ${formatShortDate(reportDate)}`);
      if (data.summary) setSummary(data.summary);
      if (data.filter_options) setFilterOptions(data.filter_options);
    } catch (err) {
      setError(err.message || 'Failed to load Readymade Report');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadReport();
  }, [
    dateField,
    fromDate,
    toDate,
    inchargeName,
    branchName,
    holdStatus,
    deliveryStatus,
    stage,
    category,
    woodSpecies,
    priority,
    paymentStatus,
    highlightOnly,
    missingOnly,
    hasBlocker,
    redAlertOnly,
    sortBy,
  ]);

  function applyDatePreset(preset) {
    const today = todayIso();
    if (preset === 'all') {
      setDateField('order_date');
      setFromDate('');
      setToDate('');
      setDeliveryStatus('all');
      return;
    }
    if (preset === 'today') {
      setDateField('order_date');
      setFromDate(today);
      setToDate(today);
      setDeliveryStatus('all');
      return;
    }
    if (preset === 'yesterday') {
      const yest = addDaysIso(-1);
      setDateField('order_date');
      setFromDate(yest);
      setToDate(yest);
      setDeliveryStatus('all');
      return;
    }
    if (preset === 'last7') {
      setDateField('order_date');
      setFromDate(addDaysIso(-6));
      setToDate(today);
      setDeliveryStatus('all');
      return;
    }
    if (preset === 'this_month') {
      const d = new Date();
      const first = `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-01`;
      setDateField('order_date');
      setFromDate(first);
      setToDate(today);
      setDeliveryStatus('all');
      return;
    }
    if (preset === 'last_month') {
      const d = new Date();
      const start = new Date(d.getFullYear(), d.getMonth() - 1, 1);
      const end = new Date(d.getFullYear(), d.getMonth(), 0);
      const fmt = (x) =>
        `${x.getFullYear()}-${String(x.getMonth() + 1).padStart(2, '0')}-${String(x.getDate()).padStart(2, '0')}`;
      setDateField('order_date');
      setFromDate(fmt(start));
      setToDate(fmt(end));
      setDeliveryStatus('all');
      return;
    }
    if (preset === 'delivery_today') {
      setDateField('expected_delivery_date');
      setFromDate(today);
      setToDate(today);
      setDeliveryStatus('all');
      return;
    }
    if (preset === 'overdue') {
      setDateField('expected_delivery_date');
      setFromDate('');
      setToDate(today);
      setStage('incomplete');
      return;
    }
  }

  function resetAllFilters() {
    setDateField('order_date');
    setFromDate('');
    setToDate('');
    setInchargeName('all');
    setBranchName('all');
    setHoldStatus('all');
    setDeliveryStatus('all');
    setStage('all');
    setCategory('all');
    setWoodSpecies('all');
    setPriority('all');
    setPaymentStatus('all');
    setHighlightOnly(false);
    setMissingOnly(false);
    setHasBlocker(false);
    setRedAlertOnly(false);
    setSearch('');
    setSortBy('incharge');
  }

  async function downloadFile(format) {
    setExporting(format);
    setError('');
    try {
      const endpoint = format === 'xlsx' ? 'readymade-excel' : 'readymade-csv';
      const ext = format === 'xlsx' ? 'xlsx' : 'csv';
      const qs = buildQueryParams();
      const res = await fetch(`${API_BASE}/reports/export/${endpoint}?${qs}`, {
        headers: {
          Authorization: `Bearer ${getToken()}`,
          'X-Auth-Token': getToken() || '',
        },
      });
      if (!res.ok) {
        let msg = `Export failed (HTTP ${res.status})`;
        try {
          const j = await res.json();
          if (j?.message) msg = j.message;
        } catch {
          // Ignore non-JSON error
        }
        throw new Error(msg);
      }
      const blob = await res.blob();
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `Readymade_Report_${formatShortDate(reportDate) || todayIso()}.${ext}`;
      document.body.appendChild(a);
      a.click();
      a.remove();
      URL.revokeObjectURL(url);
    } catch (err) {
      setError(err.message || 'Export failed');
    } finally {
      setExporting('');
    }
  }

  const activeBannerDisplay = `${(reportTitle.trim() || 'CHENNAI & THANJAVUR DIVISION READYMADE REPORT').toUpperCase()} ${formatShortDate(reportDate)}`;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
      <div className="page-header">
        <div>
          <h2>Readymade Division Report</h2>
          <p>
            Date-wise &amp; multi-filter order report matching the exact <strong>NEW ORDER</strong> Excel layout — edit any missing details directly in Order View
          </p>
        </div>
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          <button
            type="button"
            className="btn btn-success"
            disabled={exporting !== '' || loading}
            onClick={() => downloadFile('xlsx')}
          >
            {exporting === 'xlsx' ? 'Exporting Excel...' : '📊 Export Excel (.xlsx)'}
          </button>
          <button
            type="button"
            className="btn btn-outline"
            disabled={exporting !== '' || loading}
            onClick={() => downloadFile('csv')}
          >
            {exporting === 'csv' ? 'Exporting CSV...' : '📄 Export CSV'}
          </button>
          <button type="button" className="btn btn-outline" onClick={loadReport} disabled={loading}>
            🔄 Refresh
          </button>
        </div>
      </div>

      {error && <div className="alert-error">{error}</div>}

      {/* Interactive KPI Strip */}
      <div className="kpi-grid" style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(150px, 1fr))' }}>
        <div
          className="kpi-card"
          style={{ cursor: 'pointer' }}
          onClick={resetAllFilters}
          title="Show all matching orders"
        >
          <div className="label">Filtered Orders</div>
          <div className="value" style={{ color: '#2F5597' }}>{summary.total_orders}</div>
        </div>
        <div
          className="kpi-card"
          style={{ cursor: 'pointer', borderColor: holdStatus === 'any_hold' ? '#c87a12' : undefined }}
          onClick={() => setHoldStatus((v) => (v === 'any_hold' ? 'all' : 'any_hold'))}
          title="Filter HOLD orders"
        >
          <div className="label">On Hold (HOLD)</div>
          <div className="value" style={{ color: '#c87a12' }}>{summary.hold_count}</div>
        </div>
        <div
          className="kpi-card"
          style={{ cursor: 'pointer', borderColor: deliveryStatus === 'today_delivery' ? '#1b8a5a' : undefined }}
          onClick={() => setDeliveryStatus((v) => (v === 'today_delivery' ? 'all' : 'today_delivery'))}
          title="Filter Today Delivery orders"
        >
          <div className="label">Today Delivery</div>
          <div className="value" style={{ color: '#1b8a5a' }}>{summary.today_delivery_count}</div>
        </div>
        <div
          className="kpi-card"
          style={{ cursor: 'pointer', borderColor: deliveryStatus === 'half_delivery' ? '#2563eb' : undefined }}
          onClick={() => setDeliveryStatus((v) => (v === 'half_delivery' ? 'all' : 'half_delivery'))}
          title="Filter Half Delivery orders"
        >
          <div className="label">Half Delivery</div>
          <div className="value" style={{ color: '#2563eb' }}>{summary.half_delivery_count}</div>
        </div>
        <div
          className="kpi-card"
          style={{ cursor: 'pointer', borderColor: highlightOnly ? '#d9534f' : undefined }}
          onClick={() => setHighlightOnly((v) => !v)}
          title="Filter Red Highlighted Process Details"
        >
          <div className="label">Red Highlighted</div>
          <div className="value" style={{ color: '#d9534f' }}>{summary.highlighted_count}</div>
        </div>
        <div
          className="kpi-card"
          style={{ cursor: 'pointer', borderColor: missingOnly ? '#b83227' : undefined }}
          onClick={() => setMissingOnly((v) => !v)}
          title="Filter orders with missing Incharge / Order No / Process Details"
        >
          <div className="label">Missing Details</div>
          <div className="value" style={{ color: '#b83227' }}>{summary.missing_details_count}</div>
        </div>
        <div
          className="kpi-card"
          style={{ cursor: 'pointer', borderColor: deliveryStatus === 'overdue' ? '#b83227' : undefined }}
          onClick={() => setDeliveryStatus((v) => (v === 'overdue' ? 'all' : 'overdue'))}
          title="Filter Overdue Delivery orders"
        >
          <div className="label">Overdue Delivery</div>
          <div className="value" style={{ color: '#b83227' }}>{summary.overdue_count}</div>
        </div>
      </div>

      {/* Report Banner Title + ALL Filter Options Card */}
      <div className="card" style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
        {/* Row A: Editable Excel Title & Report Date */}
        <div style={{ display: 'grid', gridTemplateColumns: '2fr 180px', gap: 10, alignItems: 'end' }}>
          <div className="form-field">
            <label>Excel Banner Heading (Row 1 in Sheet)</label>
            <input
              className="input"
              value={reportTitle}
              onChange={(e) => setReportTitle(e.target.value)}
              placeholder="CHENNAI & THANJAVUR DIVISION READYMADE REPORT"
            />
          </div>
          <div className="form-field">
            <label>Report Date</label>
            <input
              type="date"
              className="input"
              value={reportDate}
              onChange={(e) => setReportDate(e.target.value)}
            />
          </div>
        </div>

        {/* Row B: Quick Date Presets */}
        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', alignItems: 'center' }}>
          <span style={{ fontSize: 12, fontWeight: 700, color: '#475569', marginRight: 4 }}>Quick Date:</span>
          {[
            ['all', 'All Dates'],
            ['today', 'Today'],
            ['yesterday', 'Yesterday'],
            ['last7', 'Last 7 Days'],
            ['this_month', 'This Month'],
            ['last_month', 'Last Month'],
            ['delivery_today', 'Delivery Today'],
            ['overdue', 'Overdue Delivery'],
          ].map(([key, label]) => (
            <button
              key={key}
              type="button"
              className="btn btn-outline btn-sm"
              style={{ fontSize: 11.5, padding: '4px 9px' }}
              onClick={() => applyDatePreset(key)}
            >
              {label}
            </button>
          ))}
        </div>

        {/* Row C: Date Range + All Dropdown Filters */}
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(175px, 1fr))', gap: 10 }}>
          <div className="form-field">
            <label>Date Filter Type</label>
            <select className="select" value={dateField} onChange={(e) => setDateField(e.target.value)}>
              <option value="order_date">Order Date</option>
              <option value="expected_delivery_date">Delivery Date</option>
            </select>
          </div>
          <div className="form-field">
            <label>From Date</label>
            <input type="date" className="input" value={fromDate} onChange={(e) => setFromDate(e.target.value)} />
          </div>
          <div className="form-field">
            <label>To Date</label>
            <input type="date" className="input" value={toDate} onChange={(e) => setToDate(e.target.value)} />
          </div>
          <div className="form-field">
            <label>Incharge Name</label>
            <select className="select" value={inchargeName} onChange={(e) => setInchargeName(e.target.value)}>
              <option value="all">All Incharges ({filterOptions.incharge_names.length})</option>
              <option value="__missing__">⚠️ Missing Incharge Only</option>
              {filterOptions.incharge_names.map((nm) => (
                <option key={nm} value={nm}>{nm}</option>
              ))}
            </select>
          </div>
          <div className="form-field">
            <label>Branch</label>
            <select className="select" value={branchName} onChange={(e) => setBranchName(e.target.value)}>
              <option value="all">All Branches ({filterOptions.branches.length})</option>
              {filterOptions.branches.map((b) => (
                <option key={b.name} value={b.name}>{b.name}</option>
              ))}
            </select>
          </div>
          <div className="form-field">
            <label>Hold Status</label>
            <select className="select" value={holdStatus} onChange={(e) => setHoldStatus(e.target.value)}>
              <option value="all">All (Normal &amp; HOLD)</option>
              <option value="any_hold">Any HOLD Orders</option>
              <option value="date_hold">Date + HOLD Only</option>
              <option value="hold_only">HOLD Only (No Date)</option>
              <option value="no_hold">Non-Hold Orders Only</option>
            </select>
          </div>
          <div className="form-field">
            <label>Delivery Status</label>
            <select className="select" value={deliveryStatus} onChange={(e) => setDeliveryStatus(e.target.value)}>
              <option value="all">All Delivery Statuses</option>
              <option value="pending">Pending Delivery</option>
              <option value="half_delivery">Half Delivery</option>
              <option value="full_delivery">Full Delivery</option>
              <option value="today_delivery">Today Delivery</option>
              <option value="overdue">Overdue / Date Reached</option>
            </select>
          </div>
          <div className="form-field">
            <label>Production Stage</label>
            <select className="select" value={stage} onChange={(e) => setStage(e.target.value)}>
              <option value="all">All Stages</option>
              <option value="incomplete">Incomplete (Stages 1–7)</option>
              <option value="completed">Completed (Stage 8)</option>
              {STAGES.map((s, idx) => (
                <option key={s} value={String(idx + 1)}>
                  {idx + 1}. {s}
                </option>
              ))}
            </select>
          </div>
          <div className="form-field">
            <label>Woodwork Category</label>
            <select className="select" value={category} onChange={(e) => setCategory(e.target.value)}>
              <option value="all">All Categories</option>
              {filterOptions.categories.map((c) => (
                <option key={c} value={c}>{c}</option>
              ))}
            </select>
          </div>
          <div className="form-field">
            <label>Wood Species</label>
            <select className="select" value={woodSpecies} onChange={(e) => setWoodSpecies(e.target.value)}>
              <option value="all">All Wood Species</option>
              {filterOptions.wood_species.map((w) => (
                <option key={w} value={w}>{w}</option>
              ))}
            </select>
          </div>
          <div className="form-field">
            <label>Priority</label>
            <select className="select" value={priority} onChange={(e) => setPriority(e.target.value)}>
              <option value="all">All Priorities</option>
              <option value="Normal">Normal</option>
              <option value="High">High</option>
              <option value="Urgent">Urgent</option>
            </select>
          </div>
          <div className="form-field">
            <label>Payment Status</label>
            <select className="select" value={paymentStatus} onChange={(e) => setPaymentStatus(e.target.value)}>
              <option value="all">All Payments</option>
              <option value="unpaid">Unpaid / Not Priced</option>
              <option value="half_payment">Half Payment</option>
              <option value="full_payment">Full Payment</option>
            </select>
          </div>
          <div className="form-field">
            <label>Sort Order</label>
            <select className="select" value={sortBy} onChange={(e) => setSortBy(e.target.value)}>
              <option value="incharge">Incharge Name (A-Z — Excel Style)</option>
              <option value="branch">Branch (A-Z)</option>
              <option value="order_date_desc">Order Date (Newest First)</option>
              <option value="order_date_asc">Order Date (Oldest First)</option>
              <option value="delivery_date_asc">Delivery Date (Earliest First)</option>
              <option value="delivery_date_desc">Delivery Date (Latest First)</option>
              <option value="order_no">Order No</option>
            </select>
          </div>
        </div>

        {/* Row D: Search + Flag Toggles + Reset */}
        <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap', alignItems: 'center', justifyContent: 'space-between' }}>
          <div style={{ display: 'flex', gap: 8, flex: '1 1 320px', maxWidth: 480 }}>
            <input
              className="input"
              style={{ flex: 1 }}
              placeholder="Search Incharge, Branch, Order No, Customer, Mobile, Process Details..."
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              onKeyDown={(e) => e.key === 'Enter' && loadReport()}
            />
            <button type="button" className="btn btn-primary btn-sm" onClick={loadReport}>
              Search
            </button>
          </div>

          <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap', alignItems: 'center', fontSize: 12.5 }}>
            <label style={{ display: 'flex', alignItems: 'center', gap: 5, cursor: 'pointer', fontWeight: 600 }}>
              <input type="checkbox" checked={highlightOnly} onChange={(e) => setHighlightOnly(e.target.checked)} />
              🔴 Red Highlighted
            </label>
            <label style={{ display: 'flex', alignItems: 'center', gap: 5, cursor: 'pointer', fontWeight: 600 }}>
              <input type="checkbox" checked={missingOnly} onChange={(e) => setMissingOnly(e.target.checked)} />
              ⚠️ Missing Details
            </label>
            <label style={{ display: 'flex', alignItems: 'center', gap: 5, cursor: 'pointer', fontWeight: 600 }}>
              <input type="checkbox" checked={hasBlocker} onChange={(e) => setHasBlocker(e.target.checked)} />
              ⛔ Blocker
            </label>
            <label style={{ display: 'flex', alignItems: 'center', gap: 5, cursor: 'pointer', fontWeight: 600 }}>
              <input type="checkbox" checked={redAlertOnly} onChange={(e) => setRedAlertOnly(e.target.checked)} />
              🚨 9 PM Red Alert
            </label>
            <button type="button" className="btn btn-outline btn-sm" onClick={resetAllFilters}>
              Clear All Filters
            </button>
          </div>
        </div>
      </div>

      {/* Exact Attachment-Style Report Table (Sheet: NEW ORDER) */}
      <div className="card" style={{ padding: 0, overflow: 'hidden', border: '1.5px solid #2F5597' }}>
        {/* Row 1 Banner (#2F5597) */}
        <div
          style={{
            background: '#2F5597',
            color: '#FFFFFF',
            textAlign: 'center',
            padding: '12px 16px',
            fontWeight: 800,
            fontSize: 15.5,
            letterSpacing: '0.4px',
          }}
        >
          {bannerTitle || activeBannerDisplay}
        </div>

        <div className="table-wrap" style={{ margin: 0 }}>
          <table style={{ borderCollapse: 'collapse', width: '100%' }}>
            <thead>
              <tr>
                {[
                  'INCHARGE NAME',
                  'BRANCH',
                  'ORDER NO',
                  'CUSTOMER NAME',
                  'ORDER DATE',
                  'DELIVERY DATE',
                  'PROCESS DETAILS',
                  'ACTION',
                ].map((col, idx) => (
                  <th
                    key={col}
                    style={{
                      background: '#3B6998',
                      color: '#FFFFFF',
                      fontWeight: 800,
                      fontSize: 12,
                      textAlign: [2, 4, 5, 7].includes(idx) ? 'center' : 'left',
                      padding: '10px 10px',
                      border: '1px solid #2c5178',
                      whiteSpace: 'nowrap',
                    }}
                  >
                    {col}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={8} style={{ textAlign: 'center', padding: 28, color: '#64748b' }}>
                    Loading Readymade Report...
                  </td>
                </tr>
              ) : rows.length === 0 ? (
                <tr>
                  <td colSpan={8} style={{ textAlign: 'center', padding: 28, color: '#64748b' }}>
                    No orders match the selected filters. Try adjusting the date range or clearing filters.
                  </td>
                </tr>
              ) : (
                rows.map((r, idx) => {
                  const rowBg = idx % 2 === 0 ? '#FFFFFF' : '#F5F8FC';
                  const hasMissing = Array.isArray(r.missing_fields) && r.missing_fields.length > 0;
                  return (
                    <tr key={r.id} style={{ background: rowBg }}>
                      <td style={{ border: '1px solid #d0d7e5', padding: '8px 10px', fontWeight: 700, color: '#1e293b' }}>
                        {r.display_incharge || <span style={{ color: '#b45309', fontSize: 11.5 }}>— Missing</span>}
                      </td>
                      <td style={{ border: '1px solid #d0d7e5', padding: '8px 10px', fontWeight: 600, color: '#1e293b', whiteSpace: 'nowrap' }}>
                        {r.display_branch || <span style={{ color: '#b45309', fontSize: 11.5 }}>— Missing</span>}
                      </td>
                      <td style={{ border: '1px solid #d0d7e5', padding: '8px 10px', textAlign: 'center', fontWeight: 700, color: '#1e293b', whiteSpace: 'nowrap' }}>
                        {r.display_order_no}
                      </td>
                      <td style={{ border: '1px solid #d0d7e5', padding: '8px 10px', fontWeight: 600, color: '#1e293b' }}>
                        {r.display_customer}
                      </td>
                      <td style={{ border: '1px solid #d0d7e5', padding: '8px 10px', textAlign: 'center', whiteSpace: 'nowrap', color: '#1e293b' }}>
                        {r.display_order_date}
                      </td>
                      <td
                        style={{
                          border: '1px solid #d0d7e5',
                          padding: '8px 10px',
                          textAlign: 'center',
                          whiteSpace: 'nowrap',
                          fontWeight: r.is_hold ? 800 : 600,
                          color: r.is_hold ? '#b45309' : '#1e293b',
                        }}
                      >
                        {r.display_delivery_date}
                      </td>
                      <td
                        style={{
                          border: '1px solid #d0d7e5',
                          padding: '8px 10px',
                          fontWeight: r.is_highlighted ? 800 : 600,
                          background: r.is_highlighted ? '#D9534F' : rowBg,
                          color: r.is_highlighted ? '#FFFFFF' : '#1e293b',
                        }}
                      >
                        {r.display_process_details || <span style={{ color: '#b45309', fontSize: 11.5 }}>— Missing</span>}
                      </td>
                      <td style={{ border: '1px solid #d0d7e5', padding: '6px 8px', textAlign: 'center', whiteSpace: 'nowrap' }}>
                        <button
                          type="button"
                          className={`btn btn-sm ${hasMissing ? 'btn-primary' : 'btn-outline'}`}
                          style={{ fontSize: 11.5, padding: '4px 9px' }}
                          title={hasMissing ? `Missing: ${r.missing_fields.join(', ')}` : 'Open Order View to edit details'}
                          onClick={() => navigate(`/orders?orderId=${r.id}`)}
                        >
                          {hasMissing ? '✏️ Fill Details' : 'View / Edit'}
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
    </div>
  );
}
