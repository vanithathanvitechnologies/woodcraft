import { useEffect, useState } from 'react';
import { apiRequest } from '../api';
import { DEFAULT_PRICING_SETTINGS } from '../utils/pricingCalculator';

const CHARGE_GROUPS = ['All', 'Carving', 'Polish', 'Pillars', 'Labour'];
const CHARGE_UNITS = ['Fixed', 'Per Nos', 'Per CFT', 'Per kg'];

export default function PricingSettingsPage() {
  const [settings, setSettings] = useState(DEFAULT_PRICING_SETTINGS);
  const [activeTab, setActiveTab] = useState('wood'); // wood | charges | terms
  const [chargeFilter, setChargeFilter] = useState('All');
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [resetting, setResetting] = useState(false);
  const [error, setError] = useState('');
  const [successMsg, setSuccessMsg] = useState('');

  async function loadSettings() {
    setLoading(true);
    setError('');
    try {
      const data = await apiRequest('/pricing/settings');
      if (data?.settings) {
        setSettings({ ...DEFAULT_PRICING_SETTINGS, ...data.settings });
      }
    } catch (err) {
      setError(err.message || 'Failed to load pricing settings');
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadSettings();
  }, []);

  function updateField(key, value) {
    setSettings((prev) => ({ ...prev, [key]: value }));
    setSuccessMsg('');
  }

  function updateWoodRow(index, key, value) {
    setSettings((prev) => {
      const next = [...(prev.wood_rates || [])];
      next[index] = { ...next[index], [key]: value };
      return { ...prev, wood_rates: next };
    });
    setSuccessMsg('');
  }

  function addWoodRow() {
    setSettings((prev) => ({
      ...prev,
      wood_rates: [
        ...(prev.wood_rates || []),
        {
          id: `wood_${Date.now()}`,
          name: 'New Wood Species',
          regular_rate: 6000,
          plank_std_rate: 8500,
          plank_heavy_rate: 9500,
          plank_jumbo_rate: 11000,
        },
      ],
    }));
    setSuccessMsg('');
  }

  function deleteWoodRow(index) {
    if ((settings.wood_rates || []).length <= 1) {
      setError('At least one wood species must remain in the price list.');
      return;
    }
    setSettings((prev) => ({
      ...prev,
      wood_rates: (prev.wood_rates || []).filter((_, i) => i !== index),
    }));
    setSuccessMsg('');
  }

  function updateChargeRow(index, key, value) {
    setSettings((prev) => {
      const next = [...(prev.charge_items || [])];
      next[index] = { ...next[index], [key]: value };
      return { ...prev, charge_items: next };
    });
    setSuccessMsg('');
  }

  function addChargeRow() {
    const group = chargeFilter === 'All' ? 'Carving' : chargeFilter;
    setSettings((prev) => ({
      ...prev,
      charge_items: [
        ...(prev.charge_items || []),
        {
          id: `chg_${Date.now()}`,
          group,
          name: 'New Charge Item',
          unit: group === 'Pillars' ? 'Per Nos' : 'Fixed',
          price: 10000,
        },
      ],
    }));
    setSuccessMsg('');
  }

  function deleteChargeRow(index) {
    setSettings((prev) => ({
      ...prev,
      charge_items: (prev.charge_items || []).filter((_, i) => i !== index),
    }));
    setSuccessMsg('');
  }

  async function handleSave() {
    setSaving(true);
    setError('');
    setSuccessMsg('');
    try {
      const payload = {
        ...settings,
        plank_width_threshold: Number(settings.plank_width_threshold) || 6,
        planing_rate_per_cft: Number(settings.planing_rate_per_cft) || 0,
        seasoning_rate_per_cft: Number(settings.seasoning_rate_per_cft) || 0,
        gst_percent: Number(settings.gst_percent) || 0,
        ms_grill_rate_per_kg: Number(settings.ms_grill_rate_per_kg) || 0,
        wood_rates: (settings.wood_rates || []).map((w) => ({
          ...w,
          name: String(w.name || '').trim(),
          regular_rate: Number(w.regular_rate) || 0,
          plank_std_rate: Number(w.plank_std_rate) || 0,
          plank_heavy_rate: Number(w.plank_heavy_rate) || 0,
          plank_jumbo_rate: Number(w.plank_jumbo_rate) || 0,
        })),
        charge_items: (settings.charge_items || []).map((c) => ({
          ...c,
          name: String(c.name || '').trim(),
          price: Number(c.price) || 0,
        })),
      };
      const data = await apiRequest('/pricing/settings', {
        method: 'PUT',
        body: JSON.stringify(payload),
      });
      if (data?.settings) {
        setSettings({ ...DEFAULT_PRICING_SETTINGS, ...data.settings });
      }
      setSuccessMsg('Pricing settings saved! New rates apply automatically inside Order Price Calculator.');
    } catch (err) {
      setError(err.message || 'Failed to save pricing settings');
    } finally {
      setSaving(false);
    }
  }

  async function handleResetDefaults() {
    if (!window.confirm('Reset all wood rates, charge presets, and quotation terms back to Suresh Timbers defaults?')) {
      return;
    }
    setResetting(true);
    setError('');
    setSuccessMsg('');
    try {
      const data = await apiRequest('/pricing/settings/reset', { method: 'POST' });
      if (data?.settings) {
        setSettings({ ...DEFAULT_PRICING_SETTINGS, ...data.settings });
      }
      setSuccessMsg('Pricing settings reset to Suresh Timbers default rate card.');
    } catch (err) {
      setError(err.message || 'Failed to reset settings');
    } finally {
      setResetting(false);
    }
  }

  const indexedCharges = (settings.charge_items || [])
    .map((item, idx) => ({ ...item, _idx: idx }))
    .filter((item) => chargeFilter === 'All' || item.group === chargeFilter);

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>Pricing Settings</h2>
          <p>Simple editable rate card — click any box to edit wood rates, GST, carvings, polish, or PDF terms</p>
        </div>
        <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
          <button
            className="btn btn-outline"
            onClick={handleResetDefaults}
            disabled={loading || saving || resetting}
          >
            {resetting ? 'Resetting...' : 'Reset Defaults'}
          </button>
          <button
            className="btn btn-success"
            onClick={handleSave}
            disabled={loading || saving}
          >
            {saving ? 'Saving...' : '💾 Save Changes'}
          </button>
        </div>
      </div>

      {error && <div className="alert-error">{error}</div>}
      {successMsg && <div className="alert-success">{successMsg}</div>}

      {/* Simple 3-Tab Bar */}
      <div className="pricing-tabs">
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'wood' ? 'active' : ''}`}
          onClick={() => setActiveTab('wood')}
        >
          1. 🪵 Wood Rates &amp; GST
        </button>
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'charges' ? 'active' : ''}`}
          onClick={() => setActiveTab('charges')}
        >
          2. 🎨 Carving, Polish &amp; Work Charges ({(settings.charge_items || []).length})
        </button>
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'terms' ? 'active' : ''}`}
          onClick={() => setActiveTab('terms')}
        >
          3. 📄 Quotation Terms
        </button>
      </div>

      {loading ? (
        <div className="card" style={{ padding: 32, textAlign: 'center', color: '#6f6256' }}>
          Loading pricing settings...
        </div>
      ) : (
        <>
          {/* TAB 1: WOOD RATES & GST */}
          {activeTab === 'wood' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
              <div className="card">
                <div className="pricing-card-head">
                  <div>
                    <h3>Wood Species &amp; CFT Price List (₹ / CFT)</h3>
                    <p>Tap any box to edit rates, or click &ldquo;+ Add Wood&rdquo; to add a new wood type</p>
                  </div>
                  <button type="button" className="btn btn-primary" onClick={addWoodRow}>
                    + Add Wood
                  </button>
                </div>

                <div className="table-wrap">
                  <table>
                    <thead>
                      <tr>
                        <th style={{ minWidth: 230 }}>Wood Name</th>
                        <th style={{ minWidth: 130 }}>Regular (≤ {settings.plank_width_threshold}&quot;)</th>
                        <th style={{ minWidth: 130 }}>பலகை Standard</th>
                        <th style={{ minWidth: 130 }}>பலகை Heavy</th>
                        <th style={{ minWidth: 130 }}>பலகை Jumbo</th>
                        <th style={{ width: 70, textAlign: 'center' }}>Delete</th>
                      </tr>
                    </thead>
                    <tbody>
                      {(settings.wood_rates || []).map((w, idx) => (
                        <tr key={w.id || idx}>
                          <td>
                            <input
                              className="input pricing-input"
                              style={{ width: '100%' }}
                              value={w.name}
                              onChange={(e) => updateWoodRow(idx, 'name', e.target.value)}
                              placeholder="Wood species name"
                            />
                          </td>
                          <td>
                            <div className="rupee-input-wrap">
                              <span>₹</span>
                              <input
                                type="number"
                                min="0"
                                className="input pricing-num-input"
                                value={w.regular_rate}
                                onChange={(e) => updateWoodRow(idx, 'regular_rate', e.target.value)}
                              />
                            </div>
                          </td>
                          <td>
                            <div className="rupee-input-wrap">
                              <span>₹</span>
                              <input
                                type="number"
                                min="0"
                                className="input pricing-num-input"
                                value={w.plank_std_rate}
                                onChange={(e) => updateWoodRow(idx, 'plank_std_rate', e.target.value)}
                              />
                            </div>
                          </td>
                          <td>
                            <div className="rupee-input-wrap">
                              <span>₹</span>
                              <input
                                type="number"
                                min="0"
                                className="input pricing-num-input"
                                value={w.plank_heavy_rate}
                                onChange={(e) => updateWoodRow(idx, 'plank_heavy_rate', e.target.value)}
                              />
                            </div>
                          </td>
                          <td>
                            <div className="rupee-input-wrap">
                              <span>₹</span>
                              <input
                                type="number"
                                min="0"
                                className="input pricing-num-input"
                                value={w.plank_jumbo_rate}
                                onChange={(e) => updateWoodRow(idx, 'plank_jumbo_rate', e.target.value)}
                              />
                            </div>
                          </td>
                          <td style={{ textAlign: 'center' }}>
                            <button
                              type="button"
                              className="btn btn-danger btn-sm"
                              title="Remove wood species"
                              onClick={() => deleteWoodRow(idx)}
                            >
                              🗑
                            </button>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>

                <div className="pricing-rule-banner">
                  <span>📏 Auto Split Rule:</span>
                  <span>Section Width ≤</span>
                  <input
                    type="number"
                    min="1"
                    step="0.5"
                    className="input"
                    style={{ width: 72, padding: '4px 8px', textAlign: 'center', fontWeight: 700 }}
                    value={settings.plank_width_threshold}
                    onChange={(e) => updateField('plank_width_threshold', e.target.value)}
                  />
                  <span>
                    inch → <strong>Regular Rate</strong> &nbsp;|&nbsp; Width above {settings.plank_width_threshold} inch or (Joint) →{' '}
                    <strong>பலகை Rate</strong>
                  </span>
                </div>
              </div>

              <div className="card">
                <div className="pricing-card-head">
                  <div>
                    <h3>Planing, Seasoning, GST &amp; Grill Rate</h3>
                    <p>Default rates used in auto-calculation (can still be edited per order inside Order Details)</p>
                  </div>
                </div>

                <div className="pricing-four-grid">
                  <div className="pricing-stat-field">
                    <label>Planing Charge (per CFT)</label>
                    <div className="rupee-input-wrap">
                      <span>₹</span>
                      <input
                        type="number"
                        min="0"
                        className="input pricing-num-input"
                        value={settings.planing_rate_per_cft}
                        onChange={(e) => updateField('planing_rate_per_cft', e.target.value)}
                      />
                    </div>
                    <div className="pricing-quick-pills">
                      {[200, 300, 350].map((v) => (
                        <button
                          key={v}
                          type="button"
                          className={`quick-pill ${Number(settings.planing_rate_per_cft) === v ? 'active' : ''}`}
                          onClick={() => updateField('planing_rate_per_cft', v)}
                        >
                          ₹{v}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div className="pricing-stat-field">
                    <label>Seasoning Charge (per CFT)</label>
                    <div className="rupee-input-wrap">
                      <span>₹</span>
                      <input
                        type="number"
                        min="0"
                        className="input pricing-num-input"
                        value={settings.seasoning_rate_per_cft}
                        onChange={(e) => updateField('seasoning_rate_per_cft', e.target.value)}
                      />
                    </div>
                    <div className="pricing-quick-pills">
                      {[0, 300, 350].map((v) => (
                        <button
                          key={v}
                          type="button"
                          className={`quick-pill ${Number(settings.seasoning_rate_per_cft) === v ? 'active' : ''}`}
                          onClick={() => updateField('seasoning_rate_per_cft', v)}
                        >
                          {v === 0 ? 'OFF' : `₹${v}`}
                        </button>
                      ))}
                    </div>
                  </div>

                  <div className="pricing-stat-field">
                    <label>GST Percentage (%)</label>
                    <div className="rupee-input-wrap">
                      <input
                        type="number"
                        min="0"
                        max="100"
                        step="0.5"
                        className="input pricing-num-input"
                        value={settings.gst_percent}
                        onChange={(e) => updateField('gst_percent', e.target.value)}
                      />
                      <span>%</span>
                    </div>
                    <small style={{ color: '#7b6c5d', fontSize: 11.5 }}>Applied on Wood Subtotal only when enabled</small>
                  </div>

                  <div className="pricing-stat-field">
                    <label>MS 16mm Grill (per kg)</label>
                    <div className="rupee-input-wrap">
                      <span>₹</span>
                      <input
                        type="number"
                        min="0"
                        className="input pricing-num-input"
                        value={settings.ms_grill_rate_per_kg}
                        onChange={(e) => updateField('ms_grill_rate_per_kg', e.target.value)}
                      />
                    </div>
                    <small style={{ color: '#7b6c5d', fontSize: 11.5 }}>Multiplied by window grill kg</small>
                  </div>
                </div>

                <div className="pricing-toggles-grid">
                  <label className="pricing-toggle-card">
                    <span>Apply GST on Wood Cost Only</span>
                    <input
                      type="checkbox"
                      checked={Boolean(settings.gst_wood_only)}
                      onChange={(e) => updateField('gst_wood_only', e.target.checked)}
                    />
                  </label>
                  <label className="pricing-toggle-card">
                    <span>Allow 2-Wood Comparison Quote</span>
                    <input
                      type="checkbox"
                      checked={Boolean(settings.enable_wood_compare)}
                      onChange={(e) => updateField('enable_wood_compare', e.target.checked)}
                    />
                  </label>
                  <label className="pricing-toggle-card">
                    <span>Round-Up CFT (e.g. 96.62 → 97)</span>
                    <input
                      type="checkbox"
                      checked={Boolean(settings.round_up_cft)}
                      onChange={(e) => updateField('round_up_cft', e.target.checked)}
                    />
                  </label>
                </div>
              </div>
            </div>
          )}

          {/* TAB 2: CARVING, POLISH & WORK CHARGES */}
          {activeTab === 'charges' && (
            <div className="card">
              <div className="pricing-card-head">
                <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                  {CHARGE_GROUPS.map((grp) => (
                    <button
                      key={grp}
                      type="button"
                      className={`pricing-filter-pill ${chargeFilter === grp ? 'active' : ''}`}
                      onClick={() => setChargeFilter(grp)}
                    >
                      {grp === 'All'
                        ? `All Items (${(settings.charge_items || []).length})`
                        : grp === 'Pillars'
                          ? 'Pillars & Heads'
                          : grp === 'Labour'
                            ? 'Labour & Paste'
                            : grp}
                    </button>
                  ))}
                </div>
                <button type="button" className="btn btn-primary" onClick={addChargeRow}>
                  + Add New Charge Item
                </button>
              </div>

              <div className="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th style={{ width: 145 }}>Group</th>
                      <th style={{ minWidth: 260 }}>Charge Name (Editable)</th>
                      <th style={{ width: 155 }}>Rate Type</th>
                      <th style={{ width: 165 }}>Default Price (₹)</th>
                      <th style={{ width: 70, textAlign: 'center' }}>Delete</th>
                    </tr>
                  </thead>
                  <tbody>
                    {indexedCharges.length === 0 ? (
                      <tr>
                        <td colSpan={5} style={{ textAlign: 'center', color: '#7b6c5d', padding: 28 }}>
                          No charge items in this group. Click &ldquo;+ Add New Charge Item&rdquo; to add one.
                        </td>
                      </tr>
                    ) : (
                      indexedCharges.map((item) => (
                        <tr key={item.id || item._idx}>
                          <td>
                            <select
                              className="select"
                              style={{ width: '100%' }}
                              value={item.group}
                              onChange={(e) => updateChargeRow(item._idx, 'group', e.target.value)}
                            >
                              {['Carving', 'Polish', 'Pillars', 'Labour'].map((g) => (
                                <option key={g} value={g}>
                                  {g}
                                </option>
                              ))}
                            </select>
                          </td>
                          <td>
                            <input
                              className="input pricing-input"
                              style={{ width: '100%' }}
                              value={item.name}
                              onChange={(e) => updateChargeRow(item._idx, 'name', e.target.value)}
                              placeholder="Enter charge label"
                            />
                          </td>
                          <td>
                            <select
                              className="select"
                              style={{ width: '100%' }}
                              value={item.unit}
                              onChange={(e) => updateChargeRow(item._idx, 'unit', e.target.value)}
                            >
                              {CHARGE_UNITS.map((u) => (
                                <option key={u} value={u}>
                                  {u === 'Per Nos' ? 'Per Nos (× Qty)' : u}
                                </option>
                              ))}
                            </select>
                          </td>
                          <td>
                            <div className="rupee-input-wrap">
                              <span>₹</span>
                              <input
                                type="number"
                                min="0"
                                className="input pricing-num-input"
                                value={item.price}
                                onChange={(e) => updateChargeRow(item._idx, 'price', e.target.value)}
                              />
                            </div>
                          </td>
                          <td style={{ textAlign: 'center' }}>
                            <button
                              type="button"
                              className="btn btn-danger btn-sm"
                              title="Delete charge item"
                              onClick={() => deleteChargeRow(item._idx)}
                            >
                              🗑
                            </button>
                          </td>
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>

              <div className="pricing-tip-banner">
                💡 All items above appear as quick dropdown presets inside Order Price Calculator — and Admin/Owner can still type any custom amount for a specific order.
              </div>
            </div>
          )}

          {/* TAB 3: QUOTATION TERMS */}
          {activeTab === 'terms' && (
            <div className="card" style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              <div className="pricing-card-head" style={{ marginBottom: 0 }}>
                <div>
                  <h3>PDF Quotation Terms &amp; Exclusions</h3>
                  <p>Printed automatically at the bottom of every customer Estimate PDF</p>
                </div>
              </div>

              <div className="form-field">
                <label>Extra / Excluded Charges Highlight Note</label>
                <input
                  className="input"
                  value={settings.extra_charges_note || ''}
                  onChange={(e) => updateField('extra_charges_note', e.target.value)}
                  placeholder="Extra: Delivery, Door Hardwares, Locks, Glass & Fitting separate"
                />
              </div>

              <div className="form-field">
                <label>Terms &amp; Conditions (One item per line — Tamil &amp; English supported)</label>
                <textarea
                  className="textarea"
                  rows={10}
                  style={{ lineHeight: 1.7 }}
                  value={settings.terms_text || ''}
                  onChange={(e) => updateField('terms_text', e.target.value)}
                />
              </div>
            </div>
          )}
        </>
      )}
    </div>
  );
}
