import { useEffect, useRef, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { apiRequest, mediaUrl } from '../api';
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
  const [branches, setBranches] = useState([]);
  const [branchFilter, setBranchFilter] = useState('all');
  const [prodTeam, setProdTeam] = useState([]);
  const [search, setSearch] = useState(() => searchParams.get('search') || '');
  const [stage, setStage] = useState('all');
  const [statusView, setStatusView] = useState('all'); // all | pending | due_reached
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [selectedOrder, setSelectedOrder] = useState(null);
  const [detailTab, setDetailTab] = useState('specs'); // specs | schedule
  const [selectedJobIdx, setSelectedJobIdx] = useState(0);
  const [expandedJobIdx, setExpandedJobIdx] = useState(null);
  const [stepFilter, setStepFilter] = useState('all'); // all | done | planned | red_alert | pending
  const jobProcessPanelRef = useRef(null);
  const [detailLoading, setDetailLoading] = useState(false);
  const [assignUserId, setAssignUserId] = useState('');
  const [assignPlace, setAssignPlace] = useState('');
  const [assignSaving, setAssignSaving] = useState(false);
  const [assignMsg, setAssignMsg] = useState('');
  const [lightboxImage, setLightboxImage] = useState(null);

  // Price Unlock Code guard (hidden in normal Order view until secret code is entered)
  const [priceUnlocked, setPriceUnlocked] = useState(false);
  const [showUnlockModal, setShowUnlockModal] = useState(false);
  const [unlockCodeInput, setUnlockCodeInput] = useState('');
  const [unlockError, setUnlockError] = useState('');
  const [unlockLoading, setUnlockLoading] = useState(false);
  const [pendingAfterUnlock, setPendingAfterUnlock] = useState(null);

  // Single-Order Fix Price Modal (from Orders List)
  const [priceModalOrder, setPriceModalOrder] = useState(null);
  const [priceModalTotal, setPriceModalTotal] = useState('');
  const [priceModalAdvance, setPriceModalAdvance] = useState('');
  const [priceModalSaving, setPriceModalSaving] = useState(false);

  // Bulk Select & Bulk Price Update
  const [selectedIds, setSelectedIds] = useState([]);
  const [showBulkModal, setShowBulkModal] = useState(false);
  const [bulkMode, setBulkMode] = useState('uniform'); // uniform | per_order
  const [bulkTotal, setBulkTotal] = useState('');
  const [bulkAdvance, setBulkAdvance] = useState('');
  const [bulkRows, setBulkRows] = useState([]);
  const [bulkSaving, setBulkSaving] = useState(false);
  const [bulkSuccess, setBulkSuccess] = useState('');

  // Half Delivery & Full Delivery Update state
  const [deliveryModalOrder, setDeliveryModalOrder] = useState(null);
  const [deliveryStatusForm, setDeliveryStatusForm] = useState('pending');
  const [deliveredQtyForm, setDeliveredQtyForm] = useState('0');
  const [deliveryNotesForm, setDeliveryNotesForm] = useState('');
  const [deliverySaving, setDeliverySaving] = useState(false);
  const [detailDeliveryStatus, setDetailDeliveryStatus] = useState('pending');
  const [detailDeliveredQty, setDetailDeliveredQty] = useState('0');
  const [detailDeliveryNotes, setDetailDeliveryNotes] = useState('');

  // Readymade Report Details (editable inside Order View for missing/report fields)
  const [repIncharge, setRepIncharge] = useState('');
  const [repBranchId, setRepBranchId] = useState('');
  const [repOrderNo, setRepOrderNo] = useState('');
  const [repOrderDate, setRepOrderDate] = useState('');
  const [repDeliveryDate, setRepDeliveryDate] = useState('');
  const [repHoldStatus, setRepHoldStatus] = useState('none');
  const [repProcessDetails, setRepProcessDetails] = useState('');
  const [repProcessHighlight, setRepProcessHighlight] = useState(false);
  const [repSaving, setRepSaving] = useState(false);
  const [repMsg, setRepMsg] = useState('');

  async function loadProductionTeam() {
    try {
      const data = await apiRequest('/production/team');
      setProdTeam(data.members || []);
    } catch {
      // Ignore if unavailable
    }
  }

  async function loadBranches() {
    try {
      let data = await apiRequest('/branches?include_inactive=true').catch(async (err) => {
        if (String(err?.message || '').toLowerCase().includes('route not found')) {
          return await apiRequest('/orders/branches?include_inactive=true');
        }
        throw err;
      });
      if (Array.isArray(data?.branches)) {
        setBranches(data.branches);
      }
    } catch {
      // Ignore if unavailable on older backend
    }
  }

  async function loadOrders() {
    setLoading(true);
    setError('');
    try {
      const qs = new URLSearchParams();
      if (search.trim()) qs.set('search', search.trim());
      if (stage !== 'all') qs.set('stage', stage);
      if (branchFilter !== 'all') qs.set('branch_id', branchFilter);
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
    loadBranches();
    const oidParam = searchParams.get('orderId');
    if (oidParam && /^\d+$/.test(oidParam)) {
      openOrderDetail(Number(oidParam), 'specs');
    }
  }, []);

  useEffect(() => {
    loadOrders();
  }, [stage, statusView, branchFilter]);

  async function openOrderDetail(id, initialTab = 'specs', preserveJobSelection = false) {
    setDetailLoading(true);
    setDetailTab(initialTab);
    if (!preserveJobSelection) {
      setSelectedJobIdx(0);
      setExpandedJobIdx(null);
      setStepFilter('all');
    }
    setAssignMsg('');
    setRepMsg('');
    try {
      const data = await apiRequest(`/orders/${id}`);
      const ord = data.order;
      setSelectedOrder(ord);
      setAssignUserId(ord?.assigned_production_user_id ? String(ord.assigned_production_user_id) : '');
      setAssignPlace(ord?.production_place || '');
      setDetailDeliveryStatus(ord?.delivery_status || 'pending');
      setDetailDeliveredQty(String(ord?.delivered_qty ?? 0));
      setDetailDeliveryNotes(ord?.delivery_notes || '');

      const paperNoCf = (ord?.custom_fields || []).find((c) => c?.field_key === 'paper_order_no')?.value || '';
      setRepIncharge(ord?.incharge_name || '');
      setRepBranchId(ord?.branch_id ? String(ord.branch_id) : '');
      setRepOrderNo(ord?.report_order_no || paperNoCf || '');
      setRepOrderDate(
        ord?.report_order_date
          ? String(ord.report_order_date).slice(0, 10)
          : (ord?.created_at ? String(ord.created_at).slice(0, 10) : '')
      );
      setRepDeliveryDate(ord?.expected_delivery_date ? String(ord.expected_delivery_date).slice(0, 10) : '');
      setRepHoldStatus(ord?.delivery_hold_status || (ord?.has_blocker ? 'date_hold' : 'none'));
      setRepProcessDetails(ord?.process_details_note || '');
      setRepProcessHighlight(Boolean(Number(ord?.process_details_highlight || 0)));
    } catch (err) {
      setError(err.message);
    } finally {
      setDetailLoading(false);
    }
  }

  async function saveReportDetails(e) {
    e.preventDefault();
    if (!selectedOrder) return;
    setRepSaving(true);
    setRepMsg('');
    setError('');
    try {
      const payload = {
        incharge_name: repIncharge.trim(),
        report_order_no: repOrderNo.trim(),
        report_order_date: repOrderDate.trim(),
        expected_delivery_date: repDeliveryDate.trim(),
        delivery_hold_status: repHoldStatus,
        process_details_note: repProcessDetails.trim(),
        process_details_highlight: repProcessHighlight ? 1 : 0,
      };
      if (repBranchId) {
        payload.branch_id = Number(repBranchId);
      }
      const res = await apiRequest(`/orders/${selectedOrder.id}/report-details`, {
        method: 'POST',
        body: JSON.stringify(payload),
      });
      if (res?.order) {
        setSelectedOrder(res.order);
      }
      setRepMsg('Readymade Report details saved! Updated live in Readymade Report & Excel Export.');
      await loadOrders();
    } catch (err) {
      setError(err.message || 'Failed to save report details');
    } finally {
      setRepSaving(false);
    }
  }

  async function saveProductionAssignment(e) {
    e.preventDefault();
    if (!selectedOrder) return;
    setAssignSaving(true);
    setAssignMsg('');
    try {
      await apiRequest(`/production/jobs/${selectedOrder.id}/assign`, {
        method: 'POST',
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

  function requirePriceUnlock(afterAction) {
    if (priceUnlocked) {
      if (afterAction) afterAction();
      return;
    }
    setUnlockCodeInput('');
    setUnlockError('');
    setPendingAfterUnlock(() => afterAction || null);
    setShowUnlockModal(true);
  }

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
      const cb = pendingAfterUnlock;
      setPendingAfterUnlock(null);
      if (typeof cb === 'function') cb();
    } catch (err) {
      setUnlockError(err.message || 'Incorrect Price Unlock Code');
    } finally {
      setUnlockLoading(false);
    }
  }

  function toggleOrderSelection(id) {
    setSelectedIds((prev) => (prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id]));
  }

  function toggleSelectAll() {
    if (orders.length > 0 && selectedIds.length === orders.length) {
      setSelectedIds([]);
    } else {
      setSelectedIds(orders.map((o) => o.id));
    }
  }

  function openSinglePriceModal(order) {
    requirePriceUnlock(() => {
      setPriceModalOrder(order);
      setPriceModalTotal(Number(order.total_cost) > 0 ? String(order.total_cost) : '');
      setPriceModalAdvance(Number(order.advance_amount) > 0 ? String(order.advance_amount) : '');
      setBulkSuccess('');
      setError('');
    });
  }

  async function submitSinglePrice(e) {
    e.preventDefault();
    if (!priceModalOrder) return;
    if (priceModalTotal === '' || Number(priceModalTotal) < 0) {
      setError('Please enter a valid Total Amount.');
      return;
    }
    const totalVal = Math.max(0, Number(priceModalTotal) || 0);
    const advVal = priceModalAdvance !== '' ? Math.max(0, Number(priceModalAdvance) || 0) : 0;
    const pendingVal = Math.max(0, totalVal - advVal);

    setPriceModalSaving(true);
    setError('');
    try {
      await apiRequest('/orders/bulk-price', {
        method: 'POST',
        body: JSON.stringify({
          items: [
            {
              order_id: priceModalOrder.id,
              total_cost: totalVal,
              advance_amount: advVal,
            },
          ],
        }),
      });
      setBulkSuccess(
        `Price fixed for ${priceModalOrder.job_id}: Total ${formatINR(totalVal)} • Advance ${formatINR(advVal)} • Pending ${formatINR(pendingVal)}`
      );
      setPriceModalOrder(null);
      await loadOrders();
    } catch (err) {
      setError(err.message || 'Failed to save order price');
    } finally {
      setPriceModalSaving(false);
    }
  }

  function openBulkPriceModal() {
    if (selectedIds.length === 0) return;
    requirePriceUnlock(() => {
      const chosen = orders.filter((o) => selectedIds.includes(o.id));
      setBulkRows(
        chosen.map((o) => ({
          order_id: o.id,
          job_id: o.job_id,
          customer_name: o.customer_name,
          woodwork_category: o.woodwork_category,
          quantity: o.quantity,
          total_cost: Number(o.total_cost) > 0 ? String(o.total_cost) : '',
          advance_amount: Number(o.advance_amount) > 0 ? String(o.advance_amount) : '',
        }))
      );
      setBulkMode('uniform');
      setBulkTotal('');
      setBulkAdvance('');
      setBulkSuccess('');
      setError('');
      setShowBulkModal(true);
    });
  }

  async function submitBulkPrice(e) {
    e.preventDefault();
    setBulkSaving(true);
    setError('');
    try {
      if (bulkMode === 'uniform') {
        await apiRequest('/orders/bulk-price', {
          method: 'POST',
          body: JSON.stringify({
            order_ids: selectedIds,
            ...(bulkTotal !== '' ? { total_cost: Number(bulkTotal) } : {}),
            ...(bulkAdvance !== '' ? { advance_amount: Number(bulkAdvance) } : {}),
          }),
        });
      } else {
        await apiRequest('/orders/bulk-price', {
          method: 'POST',
          body: JSON.stringify({
            items: bulkRows.map((r) => ({
              order_id: r.order_id,
              ...(r.total_cost !== '' ? { total_cost: Number(r.total_cost) } : {}),
              ...(r.advance_amount !== '' ? { advance_amount: Number(r.advance_amount) } : {}),
            })),
          }),
        });
      }
      setShowBulkModal(false);
      setBulkSuccess(`Price updated for ${selectedIds.length} selected order(s).`);
      setSelectedIds([]);
      await loadOrders();
    } catch (err) {
      setError(err.message || 'Failed to update bulk pricing');
    } finally {
      setBulkSaving(false);
    }
  }

  function openDeliveryModal(o) {
    setDeliveryModalOrder(o);
    setDeliveryStatusForm(o.delivery_status || 'pending');
    setDeliveredQtyForm(String(o.delivered_qty ?? 0));
    setDeliveryNotesForm(o.delivery_notes || '');
  }

  async function submitDeliveryUpdate(orderId, statusVal, qtyVal, notesVal, closeModal = false) {
    setDeliverySaving(true);
    setError('');
    try {
      const res = await apiRequest(`/orders/${orderId}/delivery`, {
        method: 'POST',
        body: JSON.stringify({
          delivery_status: statusVal,
          delivered_qty: Number(qtyVal) || 0,
          delivery_notes: notesVal.trim(),
        }),
      });
      if (closeModal) setDeliveryModalOrder(null);
      if (selectedOrder && selectedOrder.id === orderId && res.order) {
        setSelectedOrder(res.order);
        setDetailDeliveryStatus(res.order.delivery_status || 'pending');
        setDetailDeliveredQty(String(res.order.delivered_qty ?? 0));
        setDetailDeliveryNotes(res.order.delivery_notes || '');
      }
      await loadOrders();
    } catch (err) {
      setError(err.message || 'Failed to update delivery status');
    } finally {
      setDeliverySaving(false);
    }
  }

  async function handleDeleteOrder(o) {
    if (!window.confirm(`Permanently delete order "${o.job_id}" (${o.customer_name || 'Customer'})? This cannot be undone.`)) {
      return;
    }
    setError('');
    setBulkSuccess('');
    try {
      try {
        await apiRequest(`/orders/${o.id}/delete`, { method: 'POST', body: '{}' });
      } catch (err) {
        const msg = String(err?.message || '').toLowerCase();
        if (msg.includes('endpoint not found') || msg.includes('404') || msg.includes('405')) {
          await apiRequest(`/orders/${o.id}`, { method: 'DELETE' });
        } else {
          throw err;
        }
      }
      setBulkSuccess(`Deleted order "${o.job_id}".`);
      setSelectedIds((prev) => prev.filter((id) => id !== o.id));
      if (selectedOrder && selectedOrder.id === o.id) {
        setSelectedOrder(null);
      }
      await loadOrders();
    } catch (err) {
      setError(err.message || 'Failed to delete order');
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

  function renderUnlockModal() {
    if (!showUnlockModal) return null;
    return (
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
              Price details are hidden in standard Order View. Enter your Admin Price Unlock Code to view or update prices.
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
                {unlockLoading ? 'Verifying...' : '🔓 Unlock Prices'}
              </button>
            </div>
          </form>
        </div>
      </div>
    );
  }

  function isNonEmptyStepVal(v) {
    return Boolean(v && String(v).trim() !== '' && String(v).trim() !== '-' && String(v).trim().toLowerCase() !== 'null');
  }

  function evaluateStepStatus(step) {
    const isDone = Boolean(step?.is_done) || isNonEmptyStepVal(step?.actual_date);
    const hasPlan = isNonEmptyStepVal(step?.planning_date);
    let isRedAlert = false;
    let isDueToday = false;
    if (!isDone) {
      if (step?.is_red_alert === true) {
        isRedAlert = true;
      } else if (step?.is_due_today === true) {
        isDueToday = true;
      } else if (isNonEmptyStepVal(step?.planned_date_iso)) {
        const iso = String(step.planned_date_iso).slice(0, 10);
        const now = new Date();
        const todayIso = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`;
        if (iso < todayIso || (iso === todayIso && now.getHours() >= 21)) {
          isRedAlert = true;
        } else if (iso === todayIso) {
          isDueToday = true;
        }
      }
    }
    return { isDone, hasPlan, isRedAlert, isDueToday };
  }

  function getJobProcessInfo(order, job, jobIdx = 0) {
    const rawSteps =
      Array.isArray(job?.process_steps) && job.process_steps.length > 0
        ? job.process_steps
        : jobIdx === 0 && Array.isArray(order?.process_steps)
          ? order.process_steps
          : [];
    const trackable = rawSteps.filter((s) => Number(s.s_no) >= 6);
    const summary = job?.process_summary || null;

    let doneCount = 0;
    let plannedCount = 0;
    let redAlertCount = 0;
    let dueTodayCount = 0;
    const completed = [];
    const planned = [];
    let nextPending = null;

    for (const s of trackable) {
      const st = evaluateStepStatus(s);
      if (st.hasPlan) {
        plannedCount++;
        planned.push(s);
      }
      if (st.isDone) {
        doneCount++;
        completed.push(s);
      } else {
        if (!nextPending) nextPending = s;
        if (st.isRedAlert) redAlertCount++;
        else if (st.isDueToday) dueTodayCount++;
      }
    }

    const total = trackable.length || Number(summary?.total_steps) || 31;
    if (trackable.length === 0 && summary) {
      doneCount = Number(summary.done_count || 0);
      plannedCount = Number(summary.planned_count || 0);
      redAlertCount = Number(summary.red_alert_count || 0);
      dueTodayCount = Number(summary.due_today_count || 0);
    }

    const candidates = completed.length > 0 ? [...completed] : [...planned];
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

    const pendingCount = Math.max(0, total - doneCount);
    const pct = Math.round((doneCount / Math.max(1, total)) * 100);
    const jobStatus = String(job?.job_status || 'pending').toLowerCase();
    const isCompleted = jobStatus === 'completed' || doneCount >= total;
    const stageName =
      summary?.stage_name ||
      (isCompleted
        ? 'Completed / Ready'
        : latest && isNonEmptyStepVal(latest.actual_date)
          ? `#${latest.s_no} ${latest.process_name}`
          : plannedCount > 0
            ? 'Planning Scheduled'
            : 'Pending / New Job');

    return {
      allSteps: rawSteps,
      trackable,
      total,
      doneCount,
      plannedCount,
      pendingCount,
      redAlertCount,
      dueTodayCount,
      pct,
      latest,
      nextPending,
      stageName,
      isCompleted,
      jobStatus,
    };
  }

  function getLatestProcessInfo(order) {
    const jobsList = Array.isArray(order?.jobs) && order.jobs.length > 0 ? order.jobs : [];
    if (jobsList.length > 1) {
      let totalDone = 0;
      let totalSteps = 0;
      let totalPlanned = 0;
      let totalRedAlerts = 0;
      let latest = null;
      let latestTs = -1;
      jobsList.forEach((j, idx) => {
        const info = getJobProcessInfo(order, j, idx);
        totalDone += info.doneCount;
        totalSteps += info.total;
        totalPlanned += info.plannedCount;
        totalRedAlerts += info.redAlertCount;
        if (info.latest) {
          const ts = info.latest.updated_at ? new Date(String(info.latest.updated_at).replace(' ', 'T')).getTime() : 0;
          if (ts >= latestTs) {
            latestTs = ts;
            latest = { ...info.latest, _jobIndex: j.job_index || idx + 1, _jobCat: j.woodwork_category };
          }
        }
      });
      return {
        doneCount: totalDone,
        total: totalSteps || jobsList.length * 31,
        plannedCount: totalPlanned,
        redAlertCount: totalRedAlerts,
        latest,
      };
    }
    const info = getJobProcessInfo(order, jobsList[0] || null, 0);
    return {
      doneCount: info.doneCount,
      total: info.total,
      plannedCount: info.plannedCount,
      redAlertCount: info.redAlertCount,
      latest: info.latest,
    };
  }

  function renderJobProcessStatusTable(order, job, jobIdx, { inline = false } = {}) {
    const info = getJobProcessInfo(order, job, jobIdx);
    const jobsList = Array.isArray(order?.jobs) && order.jobs.length > 0 ? order.jobs : [];
    const trackable = info.trackable;
    const headerRows = info.allSteps.filter((s) => Number(s.s_no) < 6);

    const filteredTrackable = trackable.filter((s) => {
      const st = evaluateStepStatus(s);
      if (stepFilter === 'done') return st.isDone;
      if (stepFilter === 'planned') return st.hasPlan;
      if (stepFilter === 'red_alert') return st.isRedAlert;
      if (stepFilter === 'pending') return !st.isDone;
      return true;
    });
    const rowsToShow = stepFilter === 'all' ? [...headerRows, ...filteredTrackable] : filteredTrackable;

    return (
      <div
        style={{
          marginTop: inline ? 12 : 0,
          padding: inline ? 14 : 0,
          borderRadius: inline ? 12 : 0,
          background: inline ? '#ffffff' : 'transparent',
          border: inline ? '1.5px solid #c7a987' : 'none',
          display: 'flex',
          flexDirection: 'column',
          gap: 12,
        }}
      >
        {/* Header + Job Switcher */}
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 10, flexWrap: 'wrap' }}>
          <div>
            <h4 style={{ margin: 0, color: '#3b210e', fontSize: 15.5 }}>
              📋 Job #{job?.job_index || jobIdx + 1}: {job?.woodwork_category || order.woodwork_category} (
              {job?.width_inches || order.width_inches}&quot; × {job?.height_inches || order.height_inches}&quot; • Qty{' '}
              {job?.quantity || order.quantity}) — Production Process Status
            </h4>
            <div style={{ fontSize: 12.5, color: '#6f6256', marginTop: 3 }}>
              Stage: <strong>{info.stageName}</strong>
              {info.nextPending && !info.isCompleted
                ? ` • Next Pending: #${info.nextPending.s_no} ${info.nextPending.process_name}`
                : ' • All trackable steps completed!'}
            </div>
          </div>
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', alignItems: 'center' }}>
            <button
              type="button"
              className="btn btn-outline btn-sm"
              onClick={() => openOrderDetail(order.id, detailTab, true)}
              disabled={detailLoading}
            >
              🔄 Refresh
            </button>
            {inline && (
              <>
                <button
                  type="button"
                  className="btn btn-outline btn-sm"
                  onClick={() => {
                    setSelectedJobIdx(jobIdx);
                    setDetailTab('schedule');
                  }}
                >
                  Open Full Schedule Tab →
                </button>
                <button
                  type="button"
                  className="btn btn-outline btn-sm"
                  onClick={() => setExpandedJobIdx(null)}
                >
                  ✕ Close
                </button>
              </>
            )}
          </div>
        </div>

        {/* Multi-Job Switcher Pills */}
        {jobsList.length > 1 && (
          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
            {jobsList.map((jItem, idx) => {
              const jInfo = getJobProcessInfo(order, jItem, idx);
              const active = idx === jobIdx;
              return (
                <button
                  key={jItem.id || idx}
                  type="button"
                  className={`btn btn-sm ${active ? 'btn-primary' : 'btn-outline'}`}
                  style={{
                    fontSize: 12,
                    padding: '5px 10px',
                    borderColor: !active && jInfo.redAlertCount > 0 ? '#dc2626' : undefined,
                    color: !active && jInfo.redAlertCount > 0 ? '#b91c1c' : undefined,
                  }}
                  onClick={() => {
                    setSelectedJobIdx(idx);
                    if (inline) setExpandedJobIdx(idx);
                  }}
                >
                  Job #{jItem.job_index || idx + 1}: {jItem.woodwork_category} ({jInfo.doneCount}/{jInfo.total})
                  {jInfo.redAlertCount > 0 ? ` 🔴${jInfo.redAlertCount}` : ''}
                </button>
              );
            })}
          </div>
        )}

        {/* Progress Bar & Summary Stats */}
        <div
          style={{
            padding: '10px 12px',
            borderRadius: 10,
            background: '#faf6f0',
            border: '1px solid #e6dfd5',
            display: 'flex',
            flexDirection: 'column',
            gap: 8,
          }}
        >
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 8 }}>
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center', fontSize: 12.5 }}>
              <span className="badge badge-active">✓ Done: {info.doneCount}/{info.total} ({info.pct}%)</span>
              <span className="badge badge-stage">📅 Planned: {info.plannedCount}/{info.total}</span>
              <span className="badge" style={{ background: '#f3efe9', color: '#5c4b3b' }}>
                ⏳ Pending: {info.pendingCount}
              </span>
              {info.redAlertCount > 0 && (
                <span className="badge" style={{ background: '#fee2e2', color: '#b91c1c', fontWeight: 700 }}>
                  🔴 Red Alert: {info.redAlertCount}
                </span>
              )}
              {info.dueTodayCount > 0 && (
                <span className="badge badge-warning">⏰ Due Today: {info.dueTodayCount}</span>
              )}
            </div>
            <div style={{ display: 'flex', gap: 5, flexWrap: 'wrap' }}>
              {[
                { key: 'all', label: `All (${info.total})` },
                { key: 'done', label: `Done (${info.doneCount})` },
                { key: 'planned', label: `Planned (${info.plannedCount})` },
                ...(info.redAlertCount > 0 ? [{ key: 'red_alert', label: `Red Alert (${info.redAlertCount})` }] : []),
                { key: 'pending', label: `Pending (${info.pendingCount})` },
              ].map((flt) => (
                <button
                  key={flt.key}
                  type="button"
                  className={`btn btn-sm ${stepFilter === flt.key ? 'btn-primary' : 'btn-outline'}`}
                  style={{ padding: '2px 8px', fontSize: 11.5 }}
                  onClick={() => setStepFilter(flt.key)}
                >
                  {flt.label}
                </button>
              ))}
            </div>
          </div>
          <div style={{ height: 7, background: '#e8dfd3', borderRadius: 6, overflow: 'hidden' }}>
            <div
              style={{
                width: `${info.pct}%`,
                height: '100%',
                background: info.isCompleted ? '#16a34a' : info.redAlertCount > 0 ? '#dc2626' : '#6b3e1d',
                transition: 'width 0.25s ease',
              }}
            />
          </div>
        </div>

        {/* 31-Step Process Table */}
        <div className="table-wrap" style={inline ? { maxHeight: 420, overflowY: 'auto' } : undefined}>
          <table>
            <thead>
              <tr>
                <th style={{ width: 60 }}>S.No</th>
                <th>Process Name</th>
                <th style={{ width: 130 }}>Status</th>
                <th style={{ width: 130 }}>Planning Date</th>
                <th style={{ width: 130 }}>Actual Date</th>
                <th>Updated By / Notes</th>
              </tr>
            </thead>
            <tbody>
              {rowsToShow.length === 0 ? (
                <tr>
                  <td colSpan={6} style={{ textAlign: 'center', color: '#6f6256', padding: 20 }}>
                    No process steps match this filter for Job #{job?.job_index || jobIdx + 1}.
                  </td>
                </tr>
              ) : (
                rowsToShow.map((step) => {
                  const sNo = Number(step.s_no);
                  const isHeader = sNo < 6;
                  const st = evaluateStepStatus(step);
                  const rowBg = st.isRedAlert
                    ? '#fef2f2'
                    : st.isDone && !isHeader
                      ? '#f2fbf5'
                      : st.isDueToday
                        ? '#fffbeb'
                        : undefined;
                  return (
                    <tr key={`${job?.id || jobIdx}_${step.s_no}`} style={{ background: rowBg }}>
                      <td style={{ fontWeight: 700 }}>{step.s_no}</td>
                      <td style={{ fontWeight: 600 }}>{step.process_name}</td>
                      <td>
                        {isHeader ? (
                          <span className="badge" style={{ background: '#f3efe9', color: '#6f6256' }}>Info</span>
                        ) : st.isDone ? (
                          <span className="badge badge-active">✓ Done</span>
                        ) : st.isRedAlert ? (
                          <span className="badge" style={{ background: '#fee2e2', color: '#b91c1c', fontWeight: 700 }}>
                            🔴 Red Alert
                          </span>
                        ) : st.isDueToday ? (
                          <span className="badge badge-warning">⏰ Due Today</span>
                        ) : st.hasPlan ? (
                          <span className="badge badge-stage">📅 Scheduled</span>
                        ) : (
                          <span className="badge" style={{ background: '#f3efe9', color: '#6f6256' }}>⏳ Pending</span>
                        )}
                      </td>
                      <td>{isNonEmptyStepVal(step.planning_date) ? step.planning_date : '—'}</td>
                      <td>
                        {isNonEmptyStepVal(step.actual_date) ? (
                          <span className="badge badge-active">{step.actual_date}</span>
                        ) : (
                          '—'
                        )}
                      </td>
                      <td style={{ color: '#6f6256', fontSize: 12 }}>
                        {step.revert_reason && (
                          <div style={{ color: '#b91c1c', fontWeight: 600 }}>
                            Reverted: {step.revert_reason}
                          </div>
                        )}
                        {step.notes && <div>{step.notes}</div>}
                        {(step.updated_by_name || step.updated_at) && !isHeader && (
                          <div style={{ fontSize: 11, color: '#8a7b6d' }}>
                            {step.updated_by_name ? `By ${step.updated_by_name}` : ''}
                            {step.updated_by_name && step.updated_at ? ' • ' : ''}
                            {step.updated_at ? String(step.updated_at).slice(0, 16) : ''}
                          </div>
                        )}
                        {!step.revert_reason && !step.notes && !step.updated_by_name && !step.updated_at && '—'}
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>
    );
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
              {selectedOrder ? `Order ${selectedOrder.job_id} — Order Details` : 'Loading order...'}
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
                    <small>Order Size{selectedOrder.leaf_type ? ' & Leaf' : ''}</small>
                    <strong>
                      {selectedOrder.width_inches}&quot; × {selectedOrder.height_inches}&quot;
                      {selectedOrder.leaf_type ? ` • ${selectedOrder.leaf_type}` : ''} (Qty {selectedOrder.quantity})
                    </strong>
                    <div style={{ fontSize: 11.5, color: '#6f6256' }}>
                      Delivery: {selectedOrder.expected_delivery_date}
                    </div>
                  </div>
                  <div>
                    <small>Frame / Thick / Polish</small>
                    <strong>
                      {[selectedOrder.frame_section, selectedOrder.door_thickness].filter(Boolean).join(' • ') || '—'}
                    </strong>
                    <div style={{ fontSize: 11.5, color: '#6f6256' }}>{selectedOrder.polish_shade || '—'}</div>
                  </div>
                </div>
              </div>

              {/* Clean 2-Tab Switcher inside Order Detail (Price setting hidden on View page) */}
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
                  className={`pricing-tab ${detailTab === 'schedule' ? 'active' : ''}`}
                  onClick={() => setDetailTab('schedule')}
                >
                  📅 31-Step Process Schedule
                  {Array.isArray(selectedOrder.jobs) && selectedOrder.jobs.length > 1
                    ? ` (${selectedOrder.jobs.length} Jobs)`
                    : ''}
                </button>
              </div>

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
                      {selectedOrder.wood_species && <div><strong>Wood:</strong> {selectedOrder.wood_species}</div>}
                      <div><strong>Size:</strong> {selectedOrder.width_inches}&quot; × {selectedOrder.height_inches}&quot;</div>
                      {(selectedOrder.frame_section || selectedOrder.door_thickness) && (
                        <div>
                          <strong>Frame / Thick:</strong> {[selectedOrder.frame_section, selectedOrder.door_thickness].filter(Boolean).join(' / ')}
                        </div>
                      )}
                      <div>
                        <strong>{selectedOrder.leaf_type ? 'Leaf / Qty:' : 'Qty:'}</strong>{' '}
                        {selectedOrder.leaf_type ? `${selectedOrder.leaf_type} (Qty ${selectedOrder.quantity})` : selectedOrder.quantity}
                      </div>
                      {selectedOrder.polish_shade && <div><strong>Polish:</strong> {selectedOrder.polish_shade}</div>}
                      <div><strong>Carving:</strong> {selectedOrder.carving_pattern || '—'}</div>
                      <div><strong>Hardware:</strong> {selectedOrder.hardware || '—'}</div>
                      <div><strong>Order Date:</strong> {selectedOrder.created_at ? String(selectedOrder.created_at).slice(0, 10) : '—'}</div>
                      <div><strong>Delivery Date:</strong> {selectedOrder.expected_delivery_date}</div>
                      <div>
                        <strong>Delivery Status:</strong>{' '}
                        {renderDeliveryBadge(selectedOrder.delivery_status, selectedOrder.delivered_qty, selectedOrder.quantity)}
                      </div>
                      <div>
                        <strong>Total Amount:</strong>{' '}
                        {priceUnlocked ? (
                          Number(selectedOrder.total_cost) > 0 ? formatINR(selectedOrder.total_cost) : 'Not Set'
                        ) : (
                          <button
                            type="button"
                            className="btn btn-outline btn-sm"
                            style={{ padding: '2px 8px', fontSize: 11.5 }}
                            onClick={() => requirePriceUnlock(null)}
                          >
                            🔒 Enter Code
                          </button>
                        )}
                      </div>
                      <div>
                        <strong>Advance Amount:</strong>{' '}
                        {priceUnlocked
                          ? (Number(selectedOrder.total_cost) > 0 || Number(selectedOrder.advance_amount) > 0
                              ? formatINR(selectedOrder.advance_amount || 0)
                              : '—')
                          : '🔒 Locked'}
                      </div>
                      <div>
                        <strong>Pending Amount:</strong>{' '}
                        {priceUnlocked
                          ? (Number(selectedOrder.total_cost) > 0
                              ? formatINR(Math.max(0, Number(selectedOrder.total_cost || 0) - Number(selectedOrder.advance_amount || 0)))
                              : '—')
                          : '🔒 Locked'}
                      </div>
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

                  {/* Multi-Job Breakdown (Clickable cards showing Job-Wise Production Process Status) */}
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
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
                        <div>
                          <h4 style={{ margin: 0, color: '#3b210e' }}>
                            Order Jobs Breakdown ({selectedOrder.jobs.length} {selectedOrder.jobs.length === 1 ? 'Job' : 'Jobs'})
                          </h4>
                          <div style={{ fontSize: 12, color: '#6f6256', marginTop: 2 }}>
                            Click any Job card below to view its live 31-Step Production Process Status
                          </div>
                        </div>
                        <button
                          type="button"
                          className="btn btn-outline btn-sm"
                          onClick={() => openOrderDetail(selectedOrder.id, detailTab, true)}
                          disabled={detailLoading}
                        >
                          🔄 Refresh Status
                        </button>
                      </div>
                      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(290px, 1fr))', gap: 10 }}>
                        {selectedOrder.jobs.map((job, jIdx) => {
                          const jInfo = getJobProcessInfo(selectedOrder, job, jIdx);
                          const isExpanded = expandedJobIdx === jIdx;
                          return (
                            <div
                              key={job.id || jIdx}
                              role="button"
                              tabIndex={0}
                              onClick={() => {
                                const nextIdx = expandedJobIdx === jIdx ? null : jIdx;
                                setSelectedJobIdx(jIdx);
                                setStepFilter('all');
                                setExpandedJobIdx(nextIdx);
                                if (nextIdx !== null) {
                                  setTimeout(() => {
                                    jobProcessPanelRef.current?.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
                                  }, 40);
                                }
                              }}
                              onKeyDown={(e) => {
                                if (e.key === 'Enter' || e.key === ' ') {
                                  e.preventDefault();
                                  setSelectedJobIdx(jIdx);
                                  setStepFilter('all');
                                  setExpandedJobIdx((prev) => (prev === jIdx ? null : jIdx));
                                }
                              }}
                              style={{
                                background: isExpanded ? '#fffaf2' : '#fff',
                                border: isExpanded
                                  ? '2px solid #6b3e1d'
                                  : jInfo.redAlertCount > 0
                                    ? '1.5px solid #ef4444'
                                    : '1px solid #e6dfd5',
                                borderRadius: 10,
                                padding: 12,
                                display: 'flex',
                                flexDirection: 'column',
                                gap: 10,
                                cursor: 'pointer',
                                transition: 'border-color 0.15s ease, box-shadow 0.15s ease',
                                boxShadow: isExpanded ? '0 4px 14px rgba(107, 62, 29, 0.12)' : 'none',
                              }}
                            >
                              <div style={{ display: 'flex', gap: 10, alignItems: 'flex-start' }}>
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
                                    onClick={(e) => {
                                      e.stopPropagation();
                                      setLightboxImage({
                                        url: mediaUrl(job.ai_output_image_url),
                                        title: `${job.job_code || `Job #${jIdx + 1}`} • ${job.woodwork_category}`,
                                      });
                                    }}
                                  />
                                ) : (
                                  <div
                                    style={{
                                      width: 58,
                                      height: 80,
                                      background: isExpanded ? '#6b3e1d' : '#f6f3ee',
                                      borderRadius: 6,
                                      display: 'flex',
                                      alignItems: 'center',
                                      justifyContent: 'center',
                                      fontSize: 12,
                                      fontWeight: 800,
                                      color: isExpanded ? '#ffffff' : '#6b3e1d',
                                      flexShrink: 0,
                                    }}
                                  >
                                    #{job.job_index || jIdx + 1}
                                  </div>
                                )}
                                <div style={{ flex: 1, fontSize: 12.5, lineHeight: 1.45 }}>
                                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 6 }}>
                                    <div style={{ fontWeight: 800, color: '#3b210e' }}>
                                      Job #{job.job_index || jIdx + 1}: {job.woodwork_category} (Qty {job.quantity})
                                    </div>
                                    <span
                                      className={`badge ${
                                        jInfo.isCompleted
                                          ? 'badge-active'
                                          : jInfo.redAlertCount > 0
                                            ? ''
                                            : jInfo.doneCount > 0 || jInfo.plannedCount > 0
                                              ? 'badge-stage'
                                              : ''
                                      }`}
                                      style={
                                        jInfo.redAlertCount > 0 && !jInfo.isCompleted
                                          ? { background: '#fee2e2', color: '#b91c1c', fontSize: 10.5, fontWeight: 700 }
                                          : !jInfo.isCompleted && jInfo.doneCount === 0 && jInfo.plannedCount === 0
                                            ? { background: '#f3efe9', color: '#6f6256', fontSize: 10.5 }
                                            : { fontSize: 10.5 }
                                      }
                                    >
                                      {jInfo.isCompleted
                                        ? 'Completed'
                                        : jInfo.redAlertCount > 0
                                          ? `🔴 ${jInfo.redAlertCount} Red Alert`
                                          : `${jInfo.doneCount}/${jInfo.total} Done`}
                                    </span>
                                  </div>
                                  <div>
                                    {[`${job.width_inches}" × ${job.height_inches}"`, job.leaf_type, job.wood_species].filter(Boolean).join(' • ')}
                                  </div>
                                  {[job.frame_section, job.door_thickness, job.polish_shade].filter(Boolean).length > 0 && (
                                    <div style={{ color: '#6f6256' }}>
                                      {[job.frame_section, job.door_thickness, job.polish_shade].filter(Boolean).join(' • ')}
                                    </div>
                                  )}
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

                              {/* Live Job-Wise Production Progress Footer */}
                              <div
                                style={{
                                  borderTop: '1px solid #efe7dc',
                                  paddingTop: 8,
                                  display: 'flex',
                                  flexDirection: 'column',
                                  gap: 5,
                                }}
                              >
                                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: 11.5, color: '#5c4b3b' }}>
                                  <span>
                                    <strong>Status:</strong> {jInfo.stageName}
                                  </span>
                                  <span style={{ fontWeight: 700, color: jInfo.isCompleted ? '#16a34a' : '#3b210e' }}>
                                    {jInfo.pct}%
                                  </span>
                                </div>
                                <div style={{ height: 5, background: '#ece4d9', borderRadius: 4, overflow: 'hidden' }}>
                                  <div
                                    style={{
                                      width: `${jInfo.pct}%`,
                                      height: '100%',
                                      background: jInfo.isCompleted
                                        ? '#16a34a'
                                        : jInfo.redAlertCount > 0
                                          ? '#dc2626'
                                          : '#6b3e1d',
                                    }}
                                  />
                                </div>
                                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 6, flexWrap: 'wrap', fontSize: 11.5 }}>
                                  <span style={{ color: '#6f6256' }}>
                                    Done: <strong>{jInfo.doneCount}/{jInfo.total}</strong> • Planned: <strong>{jInfo.plannedCount}</strong>
                                    {jInfo.latest
                                      ? ` • Last: #${jInfo.latest.s_no} ${jInfo.latest.process_name}`
                                      : jInfo.nextPending
                                        ? ` • Next: #${jInfo.nextPending.s_no} ${jInfo.nextPending.process_name}`
                                        : ''}
                                  </span>
                                  <span style={{ color: '#6b3e1d', fontWeight: 700 }}>
                                    {isExpanded ? '▲ Hide Process Status' : '📋 View Process Status ▾'}
                                  </span>
                                </div>
                              </div>
                            </div>
                          );
                        })}
                      </div>

                      {/* Inline Expanded Job-Wise 31-Step Process Status */}
                      {expandedJobIdx !== null && selectedOrder.jobs[expandedJobIdx] && (
                        <div ref={jobProcessPanelRef}>
                          {renderJobProcessStatusTable(
                            selectedOrder,
                            selectedOrder.jobs[expandedJobIdx],
                            expandedJobIdx,
                            { inline: true }
                          )}
                        </div>
                      )}
                    </div>
                  )}

                  {/* Readymade Report Details (Fill Missing Incharge, Order No, Hold, Process Details) */}
                  {(() => {
                    const missing = [];
                    if (!repIncharge.trim()) missing.push('Incharge Name');
                    if (!repBranchId && !selectedOrder.branch_name) missing.push('Branch');
                    if (!repOrderNo.trim()) missing.push('Order No');
                    if (!repProcessDetails.trim()) missing.push('Process Details');
                    const quickProcessChips = [
                      'SEASONING',
                      'A2 SEASONING',
                      'A2 PENDING',
                      'TODAY DELIVERY',
                      'HALF DELIVERY',
                      'DOOR CNC',
                      'WINDOW POLISH',
                      'DOOR POLISH',
                      'WPC HOLD',
                    ];
                    const inchargeSuggestions = Array.from(
                      new Set([
                        ...orders.map((o) => String(o.incharge_name || '').trim()).filter(Boolean),
                        ...prodTeam.map((m) => String(m.name || '').trim()).filter(Boolean),
                      ])
                    );
                    return (
                      <form
                        onSubmit={saveReportDetails}
                        style={{
                          padding: 16,
                          borderRadius: 12,
                          background: '#f3f7fc',
                          border: '1.5px solid #bfd3ee',
                          display: 'flex',
                          flexDirection: 'column',
                          gap: 12,
                        }}
                      >
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
                          <div>
                            <h4 style={{ margin: 0, color: '#1e3a8a' }}>
                              📋 Readymade Report Details (Incharge, Order No, Hold &amp; Process Details)
                            </h4>
                            <div style={{ fontSize: 12, color: '#475569', marginTop: 2 }}>
                              Fill any missing fields here — they sync directly into the Readymade Report list &amp; Excel export.
                            </div>
                          </div>
                          {missing.length > 0 ? (
                            <span className="badge badge-warning" style={{ fontSize: 11.5 }}>
                              Missing: {missing.join(', ')}
                            </span>
                          ) : (
                            <span className="badge badge-active" style={{ fontSize: 11.5 }}>
                              ✓ Ready for Report Export
                            </span>
                          )}
                        </div>

                        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(190px, 1fr))', gap: 10 }}>
                          <div className="form-field">
                            <label>Incharge Name</label>
                            <input
                              className="input"
                              list="incharge-suggestions-list"
                              placeholder="e.g. VEERA, MOORTHY, GOPI"
                              value={repIncharge}
                              onChange={(e) => setRepIncharge(e.target.value)}
                            />
                            <datalist id="incharge-suggestions-list">
                              {inchargeSuggestions.map((nm) => (
                                <option key={nm} value={nm.toUpperCase()} />
                              ))}
                            </datalist>
                          </div>

                          <div className="form-field">
                            <label>Branch</label>
                            <select
                              className="select"
                              value={repBranchId}
                              onChange={(e) => setRepBranchId(e.target.value)}
                            >
                              <option value="">{selectedOrder.branch_name || '-- Select Branch --'}</option>
                              {branches.map((b) => (
                                <option key={b.id} value={String(b.id)}>
                                  {b.name} ({b.order_prefix})
                                </option>
                              ))}
                            </select>
                          </div>

                          <div className="form-field">
                            <label>Order No (Report / Paper No)</label>
                            <input
                              className="input"
                              placeholder={`e.g. 35, 44 (default: ${selectedOrder.job_id})`}
                              value={repOrderNo}
                              onChange={(e) => setRepOrderNo(e.target.value)}
                            />
                          </div>

                          <div className="form-field">
                            <label>Order Date</label>
                            <input
                              type="date"
                              className="input"
                              value={repOrderDate}
                              onChange={(e) => setRepOrderDate(e.target.value)}
                            />
                          </div>

                          <div className="form-field">
                            <label>Delivery Date</label>
                            <input
                              type="date"
                              className="input"
                              value={repDeliveryDate}
                              onChange={(e) => setRepDeliveryDate(e.target.value)}
                            />
                          </div>

                          <div className="form-field">
                            <label>Delivery Hold Tag</label>
                            <select
                              className="select"
                              value={repHoldStatus}
                              onChange={(e) => setRepHoldStatus(e.target.value)}
                            >
                              <option value="none">Normal (Date Only — e.g. 11.12.26)</option>
                              <option value="date_hold">Date + HOLD (e.g. 10.11.26 HOLD)</option>
                              <option value="hold_only">HOLD Only (shows HOLD)</option>
                            </select>
                          </div>
                        </div>

                        <div className="form-field">
                          <label>Process Details (shown in Excel Column G)</label>
                          <input
                            className="input"
                            placeholder="e.g. HALF DELIVERY , A2 SEASONING / DOOR CNC 05.12.26 / TODAY DELIVERY"
                            value={repProcessDetails}
                            onChange={(e) => setRepProcessDetails(e.target.value)}
                          />
                          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', marginTop: 6 }}>
                            {quickProcessChips.map((chip) => (
                              <button
                                key={chip}
                                type="button"
                                className="btn btn-outline btn-sm"
                                style={{ padding: '2px 8px', fontSize: 11 }}
                                onClick={() =>
                                  setRepProcessDetails((prev) =>
                                    prev.trim() ? `${prev.trim()} , ${chip}` : chip
                                  )
                                }
                              >
                                + {chip}
                              </button>
                            ))}
                          </div>
                        </div>

                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12, flexWrap: 'wrap' }}>
                          <label
                            style={{
                              display: 'flex',
                              alignItems: 'center',
                              gap: 8,
                              cursor: 'pointer',
                              fontSize: 13,
                              fontWeight: 700,
                              color: repProcessHighlight ? '#b91c1c' : '#334155',
                              padding: '6px 10px',
                              borderRadius: 8,
                              background: repProcessHighlight ? '#fee2e2' : '#ffffff',
                              border: `1px solid ${repProcessHighlight ? '#f87171' : '#cbd5e1'}`,
                            }}
                          >
                            <input
                              type="checkbox"
                              checked={repProcessHighlight}
                              onChange={(e) => setRepProcessHighlight(e.target.checked)}
                            />
                            🔴 Highlight Process Details Cell in Red (Excel &amp; Report List)
                          </label>

                          <button type="submit" className="btn btn-primary" disabled={repSaving}>
                            {repSaving ? 'Saving...' : '💾 Save Report Details'}
                          </button>
                        </div>

                        {repMsg && <div className="alert-success">{repMsg}</div>}
                      </form>
                    );
                  })()}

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

                  {/* Half Delivery & Full Delivery Update Control */}
                  <div
                    style={{
                      padding: 14,
                      borderRadius: 10,
                      background: '#f5f9f6',
                      border: '1px solid #d5e5da',
                      display: 'flex',
                      flexDirection: 'column',
                      gap: 10,
                    }}
                  >
                    <h4 style={{ margin: 0, color: '#1b5e37' }}>🚚 Delivery Status Update (Half / Full Delivery)</h4>
                    <div style={{ display: 'grid', gridTemplateColumns: '1fr 130px 1.4fr auto', gap: 10, alignItems: 'end' }}>
                      <div className="form-field">
                        <label>Delivery Status</label>
                        <select
                          className="select"
                          value={detailDeliveryStatus}
                          onChange={(e) => {
                            const val = e.target.value;
                            setDetailDeliveryStatus(val);
                            if (val === 'full_delivery') setDetailDeliveredQty(String(selectedOrder.quantity || 1));
                            if (val === 'pending') setDetailDeliveredQty('0');
                          }}
                        >
                          <option value="pending">Pending (Not Delivered)</option>
                          <option value="half_delivery">Half Delivery (Partial)</option>
                          <option value="full_delivery">Full Delivery (Completed)</option>
                        </select>
                      </div>
                      <div className="form-field">
                        <label>Delivered Qty</label>
                        <input
                          type="number"
                          min={0}
                          className="input"
                          value={detailDeliveredQty}
                          onChange={(e) => setDetailDeliveredQty(e.target.value)}
                        />
                      </div>
                      <div className="form-field">
                        <label>Delivery Notes (Optional)</label>
                        <input
                          className="input"
                          placeholder="e.g. 2 Doors delivered, Windows pending"
                          value={detailDeliveryNotes}
                          onChange={(e) => setDetailDeliveryNotes(e.target.value)}
                        />
                      </div>
                      <button
                        type="button"
                        className="btn btn-primary"
                        disabled={deliverySaving}
                        onClick={() =>
                          submitDeliveryUpdate(
                            selectedOrder.id,
                            detailDeliveryStatus,
                            detailDeliveredQty,
                            detailDeliveryNotes,
                            false
                          )
                        }
                      >
                        {deliverySaving ? 'Saving...' : 'Save Delivery'}
                      </button>
                    </div>
                  </div>

                  {Boolean(selectedOrder.has_blocker) && (
                    <div className="alert-error">
                      <strong>Workshop Hold / Blocker:</strong> {selectedOrder.blocker_note}
                    </div>
                  )}

                  {(() => {
                    const { doneCount, total, latest } = getLatestProcessInfo(selectedOrder);
                    const pct = Math.round((doneCount / Math.max(1, total)) * 100);
                    const title = latest
                      ? `${latest._jobIndex ? `Job #${latest._jobIndex} • ` : ''}${latest.s_no}. ${latest.process_name}`
                      : selectedOrder.current_stage_name || 'Pending / New Job';
                    const jobsList = Array.isArray(selectedOrder.jobs) ? selectedOrder.jobs : [];
                    return (
                      <div
                        style={{
                          padding: 14,
                          borderRadius: 10,
                          background: '#faf6f0',
                          border: '1px solid #e6dfd5',
                        }}
                      >
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8, flexWrap: 'wrap', gap: 8 }}>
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
                        {jobsList.length > 1 && (
                          <div style={{ marginTop: 10, paddingTop: 10, borderTop: '1px solid #e6dfd5', display: 'flex', flexDirection: 'column', gap: 6 }}>
                            <div style={{ fontSize: 12, fontWeight: 700, color: '#3b210e' }}>Job-Wise Progress Summary (Click to open):</div>
                            {jobsList.map((jItem, jIdx) => {
                              const jInfo = getJobProcessInfo(selectedOrder, jItem, jIdx);
                              return (
                                <button
                                  key={jItem.id || jIdx}
                                  type="button"
                                  onClick={() => {
                                    setSelectedJobIdx(jIdx);
                                    setStepFilter('all');
                                    setDetailTab('schedule');
                                  }}
                                  style={{
                                    display: 'flex',
                                    justifyContent: 'space-between',
                                    alignItems: 'center',
                                    gap: 10,
                                    padding: '7px 10px',
                                    borderRadius: 8,
                                    border: '1px solid #e6dfd5',
                                    background: '#ffffff',
                                    cursor: 'pointer',
                                    textAlign: 'left',
                                    fontSize: 12.5,
                                  }}
                                >
                                  <span>
                                    <strong>Job #{jItem.job_index || jIdx + 1}:</strong> {jItem.woodwork_category} ({jItem.width_inches}&quot;×{jItem.height_inches}&quot; • Qty {jItem.quantity})
                                  </span>
                                  <span style={{ color: '#6f6256' }}>
                                    {jInfo.stageName} • <strong>{jInfo.doneCount}/{jInfo.total} Done</strong>
                                    {jInfo.redAlertCount > 0 ? ` • 🔴 ${jInfo.redAlertCount}` : ''} →
                                  </span>
                                </button>
                              );
                            })}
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

              {/* TAB: 31-STEP PROCESS SCHEDULE (Job-Wise) */}
              {detailTab === 'schedule' && (() => {
                const jobsList = Array.isArray(selectedOrder.jobs) && selectedOrder.jobs.length > 0
                  ? selectedOrder.jobs
                  : [selectedOrder];
                const safeIdx = Math.min(selectedJobIdx, jobsList.length - 1);
                const activeJob = jobsList[safeIdx] || selectedOrder;
                return (
                  <div className="card">
                    <div className="pricing-card-head" style={{ marginBottom: 12 }}>
                      <div>
                        <h3>31-Step Workshop Process Schedule (Job-Wise)</h3>
                        <p>Select any job below to view live planning dates, actual completion dates &amp; red alerts synced from Production App</p>
                      </div>
                    </div>
                    {renderJobProcessStatusTable(selectedOrder, activeJob, safeIdx, { inline: false })}
                  </div>
                );
              })()}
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
        {renderUnlockModal()}
      </div>
    );
  }

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>Orders &amp; Live Production List</h2>
          <p>All custom door &amp; woodwork orders — enter Price Code to view Total, Advance &amp; Pending amounts and fix prices from the list</p>
        </div>
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
          <button
            className={`btn ${priceUnlocked ? 'btn-primary' : 'btn-outline'}`}
            onClick={() => (priceUnlocked ? setPriceUnlocked(false) : requirePriceUnlock(null))}
          >
            {priceUnlocked ? '🔓 Price Unlocked (Click to Lock)' : '🔒 Enter Price Code'}
          </button>
          <button className="btn btn-outline" onClick={loadOrders}>Refresh Orders</button>
        </div>
      </div>

      {error && <div className="alert-error">{error}</div>}
      {bulkSuccess && <div className="alert-success">{bulkSuccess}</div>}

      {selectedIds.length > 0 && (
        <div
          className="card"
          style={{
            marginBottom: 12,
            padding: '10px 14px',
            background: '#fff8ec',
            border: '1px solid #d4af37',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            flexWrap: 'wrap',
            gap: 10,
          }}
        >
          <strong style={{ color: '#3b210e' }}>
            ☑ {selectedIds.length} Order(s) Selected
          </strong>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
            <button type="button" className="btn btn-primary btn-sm" onClick={openBulkPriceModal}>
              💰 Bulk Add / Update Price ({selectedIds.length})
            </button>
            <button type="button" className="btn btn-outline btn-sm" onClick={() => setSelectedIds([])}>
              Clear Selection
            </button>
          </div>
        </div>
      )}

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
          {branches.length > 0 && (
            <select className="select" value={branchFilter} onChange={(e) => setBranchFilter(e.target.value)}>
              <option value="all">All Branches ({branches.length})</option>
              {branches.map((b) => (
                <option key={b.id} value={String(b.id)}>
                  {b.name} ({b.order_prefix})
                </option>
              ))}
            </select>
          )}
          <button className="btn btn-outline" onClick={loadOrders}>Filter</button>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th style={{ width: 34 }}>
                  <input
                    type="checkbox"
                    checked={orders.length > 0 && selectedIds.length === orders.length}
                    onChange={toggleSelectAll}
                    title="Select all visible orders"
                  />
                </th>
                <th>Design</th>
                <th>Job ID</th>
                <th>Customer</th>
                <th>Woodwork Specs</th>
                {priceUnlocked ? (
                  <>
                    <th>
                      Total Amount{' '}
                      <button
                        type="button"
                        className="btn btn-outline btn-sm"
                        style={{ padding: '1px 6px', fontSize: 10.5, marginLeft: 4 }}
                        title="Lock Price View"
                        onClick={() => setPriceUnlocked(false)}
                      >
                        🔓
                      </button>
                    </th>
                    <th>Advance Amount</th>
                    <th>Pending Amount</th>
                  </>
                ) : (
                  <th>
                    Price Details{' '}
                    <button
                      type="button"
                      className="btn btn-outline btn-sm"
                      style={{ padding: '1px 6px', fontSize: 10.5, marginLeft: 4 }}
                      title="Enter Price Code to view amounts"
                      onClick={() => requirePriceUnlock(null)}
                    >
                      🔒
                    </button>
                  </th>
                )}
                <th>Delivery Status</th>
                <th>Production / Place</th>
                <th>Order / Delivery Date</th>
                <th>Live Stage</th>
                <th>Action</th>
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr><td colSpan={priceUnlocked ? 13 : 11}>Loading orders...</td></tr>
              ) : orders.length === 0 ? (
                <tr><td colSpan={priceUnlocked ? 13 : 11}>No orders found.</td></tr>
              ) : (
                orders.map((o) => {
                  const isReached = Boolean(o.is_delivery_reached || o.is_delayed);
                  const totalAmt = Number(o.total_cost || 0);
                  const advanceAmt = Number(o.advance_amount || 0);
                  const pendingAmt = Math.max(0, totalAmt - advanceAmt);
                  const hasPrice = totalAmt > 0;
                  const isChecked = selectedIds.includes(o.id);
                  return (
                    <tr key={o.id} style={isChecked ? { background: '#fffaf0' } : undefined}>
                      <td>
                        <input
                          type="checkbox"
                          checked={isChecked}
                          onChange={() => toggleOrderSelection(o.id)}
                        />
                      </td>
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
                          {[o.wood_species, `${o.width_inches}"×${o.height_inches}"`, o.leaf_type].filter(Boolean).join(' • ')}
                        </div>
                      </td>
                      {!priceUnlocked ? (
                        <td>
                          <button
                            type="button"
                            className="btn btn-outline btn-sm"
                            style={{ fontSize: 11.5, padding: '4px 8px' }}
                            onClick={() => requirePriceUnlock(null)}
                          >
                            🔒 Enter Code
                          </button>
                        </td>
                      ) : (
                        <>
                          <td style={{ fontFamily: 'Consolas, monospace', fontWeight: 800, color: '#3b210e' }}>
                            {hasPrice ? formatINR(totalAmt) : <span className="badge badge-warning">Not Priced</span>}
                          </td>
                          <td style={{ fontFamily: 'Consolas, monospace', fontWeight: 700, color: '#1f7a4c' }}>
                            {hasPrice || advanceAmt > 0 ? formatINR(advanceAmt) : '—'}
                          </td>
                          <td
                            style={{
                              fontFamily: 'Consolas, monospace',
                              fontWeight: 800,
                              color: pendingAmt > 0 ? '#b26a00' : '#1f7a4c',
                            }}
                          >
                            {hasPrice ? formatINR(pendingAmt) : '—'}
                          </td>
                        </>
                      )}
                      <td>
                        <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-start', gap: 4 }}>
                          {renderDeliveryBadge(o.delivery_status, o.delivered_qty, o.quantity)}
                          <button
                            type="button"
                            className="btn-link"
                            style={{ fontSize: 11.5 }}
                            onClick={() => openDeliveryModal(o)}
                          >
                            Update Delivery
                          </button>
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
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                          <button
                            className="btn btn-primary btn-sm"
                            onClick={() => openSinglePriceModal(o)}
                            title="Fix Total & Advance Amount for this order"
                          >
                            {priceUnlocked ? '💰 Fix Price' : '🔒 Fix Price'}
                          </button>
                          <button
                            className="btn btn-outline btn-sm"
                            onClick={() => openOrderDetail(o.id, 'specs')}
                          >
                            View
                          </button>
                          <button
                            className="btn btn-danger btn-sm"
                            onClick={() => handleDeleteOrder(o)}
                            title="Delete order"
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

      {/* SINGLE ORDER FIX PRICE MODAL (Right from Orders List) */}
      {priceModalOrder && (
        <div className="modal-backdrop" style={{ zIndex: 1150 }} onClick={() => setPriceModalOrder(null)}>
          <div className="modal" style={{ maxWidth: 460 }} onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>💰 Fix Order Price — {priceModalOrder.job_id}</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setPriceModalOrder(null)}>
                Close
              </button>
            </div>
            <form onSubmit={submitSinglePrice} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              <div
                style={{
                  padding: '10px 12px',
                  borderRadius: 10,
                  background: '#faf6f0',
                  border: '1px solid #e6dfd5',
                  fontSize: 13,
                  color: '#3b210e',
                }}
              >
                <div><strong>{priceModalOrder.customer_name}</strong> ({priceModalOrder.customer_mobile})</div>
                <div style={{ fontSize: 12, color: '#6f6256', marginTop: 2 }}>
                  {priceModalOrder.woodwork_category} • {priceModalOrder.wood_species} • Qty {priceModalOrder.quantity}
                </div>
              </div>

              <div className="form-field">
                <label>Total Amount (₹) *</label>
                <input
                  type="number"
                  min={0}
                  step="any"
                  required
                  autoFocus
                  className="input"
                  placeholder="Enter Total Order Amount"
                  value={priceModalTotal}
                  onChange={(e) => setPriceModalTotal(e.target.value)}
                />
              </div>

              <div className="form-field">
                <label>Advance Amount (₹)</label>
                <input
                  type="number"
                  min={0}
                  step="any"
                  className="input"
                  placeholder="Enter Advance Paid (0 if none)"
                  value={priceModalAdvance}
                  onChange={(e) => setPriceModalAdvance(e.target.value)}
                />
              </div>

              {(() => {
                const tot = Math.max(0, Number(priceModalTotal) || 0);
                const adv = Math.max(0, Number(priceModalAdvance) || 0);
                const pend = Math.max(0, tot - adv);
                return (
                  <div
                    style={{
                      display: 'grid',
                      gridTemplateColumns: '1fr 1fr 1fr',
                      gap: 8,
                      padding: 12,
                      borderRadius: 10,
                      background: '#f5f9f6',
                      border: '1px solid #d5e5da',
                      textAlign: 'center',
                    }}
                  >
                    <div>
                      <div style={{ fontSize: 11, color: '#6f6256' }}>Total Amount</div>
                      <div style={{ fontWeight: 800, color: '#3b210e', fontFamily: 'Consolas, monospace' }}>
                        {formatINR(tot)}
                      </div>
                    </div>
                    <div>
                      <div style={{ fontSize: 11, color: '#6f6256' }}>Advance Amount</div>
                      <div style={{ fontWeight: 800, color: '#1f7a4c', fontFamily: 'Consolas, monospace' }}>
                        {formatINR(adv)}
                      </div>
                    </div>
                    <div>
                      <div style={{ fontSize: 11, color: '#6f6256' }}>Pending Amount</div>
                      <div
                        style={{
                          fontWeight: 800,
                          color: pend > 0 ? '#b26a00' : '#1f7a4c',
                          fontFamily: 'Consolas, monospace',
                        }}
                      >
                        {formatINR(pend)}
                      </div>
                    </div>
                  </div>
                );
              })()}

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10 }}>
                <button type="button" className="btn btn-outline" onClick={() => setPriceModalOrder(null)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-success" disabled={priceModalSaving}>
                  {priceModalSaving ? 'Saving...' : 'Save Order Price'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* BULK PRICE UPDATE MODAL */}
      {showBulkModal && (
        <div className="modal-backdrop" style={{ zIndex: 1150 }} onClick={() => setShowBulkModal(false)}>
          <div className="modal modal-lg" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>💰 Bulk Add / Update Price ({selectedIds.length} Orders)</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setShowBulkModal(false)}>
                Close
              </button>
            </div>
            <form onSubmit={submitBulkPrice} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className={`btn btn-sm ${bulkMode === 'uniform' ? 'btn-primary' : 'btn-outline'}`}
                  onClick={() => setBulkMode('uniform')}
                >
                  Apply Same Price / Advance to All Selected
                </button>
                <button
                  type="button"
                  className={`btn btn-sm ${bulkMode === 'per_order' ? 'btn-primary' : 'btn-outline'}`}
                  onClick={() => setBulkMode('per_order')}
                >
                  Edit Individual Order Prices ({bulkRows.length})
                </button>
              </div>

              {bulkMode === 'uniform' ? (
                <div className="form-grid">
                  <div className="form-field">
                    <label>Total Amount (₹) for all {selectedIds.length} selected orders</label>
                    <input
                      type="number"
                      min={0}
                      className="input"
                      placeholder="Leave blank to keep existing"
                      value={bulkTotal}
                      onChange={(e) => setBulkTotal(e.target.value)}
                    />
                  </div>
                  <div className="form-field">
                    <label>Advance Amount (₹) for all selected orders</label>
                    <input
                      type="number"
                      min={0}
                      className="input"
                      placeholder="Leave blank to keep existing"
                      value={bulkAdvance}
                      onChange={(e) => setBulkAdvance(e.target.value)}
                    />
                  </div>
                  {(bulkTotal !== '' || bulkAdvance !== '') && (
                    <div className="form-field" style={{ gridColumn: '1 / -1' }}>
                      <div
                        style={{
                          padding: '10px 12px',
                          borderRadius: 8,
                          background: '#f5f9f6',
                          border: '1px solid #d5e5da',
                          fontSize: 13,
                          fontWeight: 700,
                          color: '#3b210e',
                        }}
                      >
                        Calculated Pending Amount:{' '}
                        <span style={{ color: '#b26a00', fontFamily: 'Consolas, monospace' }}>
                          {formatINR(Math.max(0, (Number(bulkTotal) || 0) - (Number(bulkAdvance) || 0)))}
                        </span>
                      </div>
                    </div>
                  )}
                </div>
              ) : (
                <div className="table-wrap" style={{ maxHeight: 340, overflowY: 'auto' }}>
                  <table>
                    <thead>
                      <tr>
                        <th>Job ID</th>
                        <th>Customer / Specs</th>
                        <th>Total Amount (₹)</th>
                        <th>Advance Amount (₹)</th>
                        <th>Pending Amount (₹)</th>
                      </tr>
                    </thead>
                    <tbody>
                      {bulkRows.map((row, idx) => {
                        const bal = Math.max(0, (Number(row.total_cost) || 0) - (Number(row.advance_amount) || 0));
                        return (
                          <tr key={row.order_id}>
                            <td style={{ fontWeight: 700 }}>{row.job_id}</td>
                            <td style={{ fontSize: 12.5 }}>
                              <strong>{row.customer_name}</strong>
                              <div style={{ color: '#6f6256' }}>{row.woodwork_category} • Qty {row.quantity}</div>
                            </td>
                            <td>
                              <input
                                type="number"
                                min={0}
                                className="input"
                                style={{ width: 125 }}
                                value={row.total_cost}
                                onChange={(e) => {
                                  const next = [...bulkRows];
                                  next[idx] = { ...next[idx], total_cost: e.target.value };
                                  setBulkRows(next);
                                }}
                              />
                            </td>
                            <td>
                              <input
                                type="number"
                                min={0}
                                className="input"
                                style={{ width: 125 }}
                                value={row.advance_amount}
                                onChange={(e) => {
                                  const next = [...bulkRows];
                                  next[idx] = { ...next[idx], advance_amount: e.target.value };
                                  setBulkRows(next);
                                }}
                              />
                            </td>
                            <td style={{ fontWeight: 700, fontFamily: 'Consolas, monospace' }}>{formatINR(bal)}</td>
                          </tr>
                        );
                      })}
                    </tbody>
                  </table>
                </div>
              )}

              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10 }}>
                <button type="button" className="btn btn-outline" onClick={() => setShowBulkModal(false)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-success" disabled={bulkSaving}>
                  {bulkSaving ? 'Saving Prices...' : `Save Prices for ${selectedIds.length} Order(s)`}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* HALF / FULL DELIVERY MODAL */}
      {deliveryModalOrder && (
        <div className="modal-backdrop" style={{ zIndex: 1150 }} onClick={() => setDeliveryModalOrder(null)}>
          <div className="modal" style={{ maxWidth: 460 }} onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>🚚 Update Delivery — {deliveryModalOrder.job_id}</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setDeliveryModalOrder(null)}>
                Close
              </button>
            </div>
            <form
              onSubmit={(e) => {
                e.preventDefault();
                submitDeliveryUpdate(
                  deliveryModalOrder.id,
                  deliveryStatusForm,
                  deliveredQtyForm,
                  deliveryNotesForm,
                  true
                );
              }}
              style={{ display: 'flex', flexDirection: 'column', gap: 12 }}
            >
              <div style={{ fontSize: 13, color: '#6f6256' }}>
                Customer: <strong>{deliveryModalOrder.customer_name}</strong> • Total Order Qty: <strong>{deliveryModalOrder.quantity}</strong>
              </div>
              <div className="form-field">
                <label>Delivery Status *</label>
                <select
                  className="select"
                  value={deliveryStatusForm}
                  onChange={(e) => {
                    const v = e.target.value;
                    setDeliveryStatusForm(v);
                    if (v === 'full_delivery') setDeliveredQtyForm(String(deliveryModalOrder.quantity || 1));
                    if (v === 'pending') setDeliveredQtyForm('0');
                  }}
                >
                  <option value="pending">Pending (Not Delivered)</option>
                  <option value="half_delivery">Half Delivery (Partial)</option>
                  <option value="full_delivery">Full Delivery (Completed)</option>
                </select>
              </div>
              <div className="form-field">
                <label>Delivered Quantity</label>
                <input
                  type="number"
                  min={0}
                  className="input"
                  value={deliveredQtyForm}
                  onChange={(e) => setDeliveredQtyForm(e.target.value)}
                />
              </div>
              <div className="form-field">
                <label>Delivery Notes</label>
                <input
                  className="input"
                  placeholder="e.g. Sent 2 items by lorry, remaining 3 next week"
                  value={deliveryNotesForm}
                  onChange={(e) => setDeliveryNotesForm(e.target.value)}
                />
              </div>
              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
                <button type="button" className="btn btn-outline" onClick={() => setDeliveryModalOrder(null)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary" disabled={deliverySaving}>
                  {deliverySaving ? 'Saving...' : 'Save Delivery Status'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {renderUnlockModal()}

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
