import { useEffect, useState } from 'react';
import { apiRequest } from '../api';
import {
  DEFAULT_CUTLIST_TEMPLATES,
  DEFAULT_PRICING_SETTINGS,
  PLANK_TIERS,
  calculateRowCft,
  isPlankRow,
  summarizeTemplateCft,
} from '../utils/pricingCalculator';

const CHARGE_GROUPS = ['All', 'Carving', 'Polish', 'Pillars', 'Labour'];
const CHARGE_UNITS = ['Fixed', 'Per Nos', 'Per CFT', 'Per kg'];

export default function PricingSettingsPage() {
  const [settings, setSettings] = useState(DEFAULT_PRICING_SETTINGS);
  const [activeTab, setActiveTab] = useState('wood'); // wood | charges | templates | terms
  const [selectedTplId, setSelectedTplId] = useState(DEFAULT_CUTLIST_TEMPLATES[0].id);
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
        const merged = {
          ...DEFAULT_PRICING_SETTINGS,
          ...data.settings,
          cutlist_templates:
            Array.isArray(data.settings.cutlist_templates) && data.settings.cutlist_templates.length > 0
              ? data.settings.cutlist_templates
              : DEFAULT_CUTLIST_TEMPLATES,
        };
        setSettings(merged);
        if (merged.cutlist_templates.length > 0) {
          setSelectedTplId(merged.cutlist_templates[0].id);
        }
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

  // --- Wood Species ---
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

  // --- Charge Presets ---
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

  // --- Cut-List Templates ---
  const templates = settings.cutlist_templates || [];
  const activeTplIdx = templates.findIndex((t) => t.id === selectedTplId);
  const currentTplIdx = activeTplIdx >= 0 ? activeTplIdx : templates.length > 0 ? 0 : -1;
  const currentTpl = currentTplIdx >= 0 ? templates[currentTplIdx] : null;

  function updateTemplate(idx, updates) {
    setSettings((prev) => {
      const next = [...(prev.cutlist_templates || [])];
      next[idx] = { ...next[idx], ...updates };
      return { ...prev, cutlist_templates: next };
    });
    setSuccessMsg('');
  }

  function addTemplate() {
    const newId = `tpl_${Date.now()}`;
    const newTpl = {
      id: newId,
      name: 'New Door Cut-List Template',
      description: 'Custom timber pieces & default charges',
      plank_tier: 'plank_heavy_rate',
      regular_rate_override: '',
      planing_enabled: true,
      planing_rate: Number(settings.planing_rate_per_cft) || 300,
      seasoning_enabled: true,
      seasoning_rate: Number(settings.seasoning_rate_per_cft) || 350,
      round_up_cft: false,
      compare_enabled: false,
      carving_id: '',
      carving_label: 'Hand Carving',
      carving_amount: 35000,
      polish_id: '',
      polish_label: 'Sealer + Primer + Polish',
      polish_amount: 60000,
      labour_id: '',
      labour_label: 'Labour Charge',
      labour_amount: 50400,
      paste_id: '',
      paste_label: 'Paste + கிளாம்பு (Clamp)',
      paste_amount: 3500,
      cnc_amount: 0,
      grill_kg: 0,
      extra_items: [],
      size_rows: [
        { id: `r_${Date.now()}_1`, label: 'Main Frame (5×3)', width_in: 5, thick_in: 3, length_ft: 17.5, qty: 1, is_joint: false },
        { id: `r_${Date.now()}_2`, label: 'Door Shutter (42×1.75)', width_in: 42, thick_in: 1.75, length_ft: 7, qty: 1, is_joint: false },
      ],
    };
    setSettings((prev) => ({
      ...prev,
      cutlist_templates: [...(prev.cutlist_templates || []), newTpl],
    }));
    setSelectedTplId(newId);
    setSuccessMsg('');
  }

  function duplicateTemplate(idx) {
    const src = templates[idx];
    if (!src) return;
    const copyId = `tpl_${Date.now()}`;
    const copy = {
      ...src,
      id: copyId,
      name: `${src.name} (Copy)`,
      size_rows: (src.size_rows || []).map((r, i) => ({ ...r, id: `rc_${Date.now()}_${i}` })),
      extra_items: (src.extra_items || []).map((e, i) => ({ ...e, id: `ec_${Date.now()}_${i}` })),
    };
    setSettings((prev) => ({
      ...prev,
      cutlist_templates: [...(prev.cutlist_templates || []), copy],
    }));
    setSelectedTplId(copyId);
    setSuccessMsg('');
  }

  function deleteTemplate(idx) {
    if (!window.confirm(`Delete cut-list template "${templates[idx]?.name}"?`)) return;
    const remaining = templates.filter((_, i) => i !== idx);
    setSettings((prev) => ({ ...prev, cutlist_templates: remaining }));
    setSelectedTplId(remaining[0]?.id || '');
    setSuccessMsg('');
  }

  function addTemplateSizeRow(tplIdx) {
    const tpl = templates[tplIdx];
    if (!tpl) return;
    const nextRows = [
      ...(tpl.size_rows || []),
      {
        id: `tr_${Date.now()}`,
        label: 'Timber Piece',
        width_in: 12,
        thick_in: 2.5,
        length_ft: 8,
        qty: 1,
        is_joint: false,
      },
    ];
    updateTemplate(tplIdx, { size_rows: nextRows });
  }

  function updateTemplateSizeRow(tplIdx, rowIdx, key, val) {
    const tpl = templates[tplIdx];
    if (!tpl) return;
    const nextRows = [...(tpl.size_rows || [])];
    nextRows[rowIdx] = { ...nextRows[rowIdx], [key]: val };
    updateTemplate(tplIdx, { size_rows: nextRows });
  }

  function deleteTemplateSizeRow(tplIdx, rowIdx) {
    const tpl = templates[tplIdx];
    if (!tpl) return;
    updateTemplate(tplIdx, { size_rows: (tpl.size_rows || []).filter((_, i) => i !== rowIdx) });
  }

  function addTemplateExtra(tplIdx) {
    const tpl = templates[tplIdx];
    if (!tpl) return;
    updateTemplate(tplIdx, {
      extra_items: [
        ...(tpl.extra_items || []),
        { id: `tex_${Date.now()}`, name: 'Pillar / கஜமுகம் / Yali', qty: 2, rate: 50000 },
      ],
    });
  }

  function updateTemplateExtra(tplIdx, exIdx, key, val) {
    const tpl = templates[tplIdx];
    if (!tpl) return;
    const next = [...(tpl.extra_items || [])];
    next[exIdx] = { ...next[exIdx], [key]: val };
    updateTemplate(tplIdx, { extra_items: next });
  }

  function deleteTemplateExtra(tplIdx, exIdx) {
    const tpl = templates[tplIdx];
    if (!tpl) return;
    updateTemplate(tplIdx, { extra_items: (tpl.extra_items || []).filter((_, i) => i !== exIdx) });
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
        cutlist_templates: (settings.cutlist_templates || []).map((t) => ({
          ...t,
          name: String(t.name || '').trim(),
          description: String(t.description || '').trim(),
          regular_rate_override:
            t.regular_rate_override !== '' && t.regular_rate_override !== null && t.regular_rate_override !== undefined
              ? Number(t.regular_rate_override)
              : null,
          planing_rate: Number(t.planing_rate) || 0,
          seasoning_rate: Number(t.seasoning_rate) || 0,
          carving_amount: Number(t.carving_amount) || 0,
          polish_amount: Number(t.polish_amount) || 0,
          labour_amount: Number(t.labour_amount) || 0,
          paste_amount: Number(t.paste_amount) || 0,
          cnc_amount: Number(t.cnc_amount) || 0,
          grill_kg: Number(t.grill_kg) || 0,
          size_rows: (t.size_rows || []).map((r) => ({
            ...r,
            width_in: Number(r.width_in) || 0,
            thick_in: Number(r.thick_in) || 0,
            length_ft: Number(r.length_ft) || 0,
            qty: Math.max(1, Number(r.qty) || 1),
            is_joint: Boolean(r.is_joint),
          })),
          extra_items: (t.extra_items || []).map((ex) => ({
            ...ex,
            qty: Number(ex.qty) || 0,
            rate: Number(ex.rate) || 0,
          })),
        })),
      };
      const data = await apiRequest('/pricing/settings', {
        method: 'PUT',
        body: JSON.stringify(payload),
      });
      if (data?.settings) {
        setSettings({
          ...DEFAULT_PRICING_SETTINGS,
          ...data.settings,
          cutlist_templates: data.settings.cutlist_templates || [],
        });
      }
      setSuccessMsg('Pricing settings & Cut-List Templates saved! Ready to use inside Order Price Calculator.');
    } catch (err) {
      setError(err.message || 'Failed to save pricing settings');
    } finally {
      setSaving(false);
    }
  }

  async function handleResetDefaults() {
    if (!window.confirm('Reset wood rates, charge presets, cut-list templates, and quotation terms to Suresh Timbers defaults?')) {
      return;
    }
    setResetting(true);
    setError('');
    setSuccessMsg('');
    try {
      const data = await apiRequest('/pricing/settings/reset', { method: 'POST' });
      if (data?.settings) {
        const merged = { ...DEFAULT_PRICING_SETTINGS, ...data.settings };
        setSettings(merged);
        setSelectedTplId(merged.cutlist_templates?.[0]?.id || '');
      }
      setSuccessMsg('Pricing settings & Cut-List Templates reset to Suresh Timbers defaults.');
    } catch (err) {
      setError(err.message || 'Failed to reset settings');
    } finally {
      setResetting(false);
    }
  }

  const indexedCharges = (settings.charge_items || [])
    .map((item, idx) => ({ ...item, _idx: idx }))
    .filter((item) => chargeFilter === 'All' || item.group === chargeFilter);

  const threshold = Number(settings.plank_width_threshold) || 6;

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>Pricing Settings</h2>
          <p>Simple editable rate card — edit wood rates, GST, carvings, polish, cut-list templates &amp; PDF terms</p>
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

      {/* Clean 4-Tab Bar */}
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
          2. 🎨 Carving, Polish &amp; Work ({(settings.charge_items || []).length})
        </button>
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'templates' ? 'active' : ''}`}
          onClick={() => setActiveTab('templates')}
        >
          3. 📐 Cut-List Templates ({templates.length})
        </button>
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'terms' ? 'active' : ''}`}
          onClick={() => setActiveTab('terms')}
        >
          4. 📄 Quotation Terms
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

          {/* TAB 3: CUT-LIST TEMPLATES */}
          {activeTab === 'templates' && (
            <div className="cutlist-manager-grid">
              {/* Left Template Sidebar List */}
              <div className="card" style={{ minWidth: 0, display: 'flex', flexDirection: 'column', gap: 12 }}>
                <div className="pricing-card-head" style={{ marginBottom: 4 }}>
                  <div>
                    <h3>Saved Templates</h3>
                    <p>1-click load inside Order Price Calculator</p>
                  </div>
                  <button type="button" className="btn btn-primary btn-sm" onClick={addTemplate}>
                    + New
                  </button>
                </div>

                <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                  {templates.length === 0 ? (
                    <div style={{ fontSize: 12.5, color: '#7b6c5d', padding: 12, textAlign: 'center' }}>
                      No templates yet. Click &ldquo;+ New&rdquo; to create one.
                    </div>
                  ) : (
                    templates.map((tpl, idx) => {
                      const cft = summarizeTemplateCft(tpl, threshold);
                      const isSel = idx === currentTplIdx;
                      return (
                        <div
                          key={tpl.id || idx}
                          className={`cutlist-tpl-item ${isSel ? 'active' : ''}`}
                          onClick={() => setSelectedTplId(tpl.id)}
                        >
                          <div style={{ fontWeight: 700, fontSize: 13.5, color: '#261b12' }}>{tpl.name}</div>
                          <div style={{ fontSize: 11.5, color: '#6f6256', marginTop: 2 }}>
                            {(tpl.size_rows || []).length} pieces • <strong>{cft.total_cft.toFixed(2)} CFT</strong>
                            {tpl.compare_enabled ? ' • 2-Wood' : ''}
                          </div>
                          <div style={{ display: 'flex', gap: 6, marginTop: 8 }}>
                            <button
                              type="button"
                              className="quick-pill"
                              onClick={(e) => {
                                e.stopPropagation();
                                duplicateTemplate(idx);
                              }}
                            >
                              📋 Copy
                            </button>
                            <button
                              type="button"
                              className="quick-pill"
                              style={{ color: '#b83227' }}
                              onClick={(e) => {
                                e.stopPropagation();
                                deleteTemplate(idx);
                              }}
                            >
                              🗑 Delete
                            </button>
                          </div>
                        </div>
                      );
                    })
                  )}
                </div>
              </div>

              {/* Right Active Template Editor */}
              <div className="card" style={{ minWidth: 0 }}>
                {!currentTpl ? (
                  <div style={{ textAlign: 'center', color: '#6f6256', padding: 36 }}>
                    Select a template on the left or click &ldquo;+ New&rdquo; to create a Door Cut-List Template.
                  </div>
                ) : (
                  (() => {
                    const tplCft = summarizeTemplateCft(currentTpl, threshold);
                    return (
                      <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
                        <div className="pricing-card-head" style={{ marginBottom: 0 }}>
                          <div>
                            <h3>Edit Cut-List Template</h3>
                            <p>Configure timber pieces &amp; default charges — click &ldquo;💾 Save Changes&rdquo; above when done</p>
                          </div>
                          <span className="size-cft-pill" style={{ fontSize: 13 }}>
                            Total: {tplCft.total_cft.toFixed(2)} CFT
                          </span>
                        </div>

                        <div className="calc-wood-pickers" style={{ marginBottom: 0 }}>
                          <div className="form-field">
                            <label>Template Name</label>
                            <input
                              className="input"
                              value={currentTpl.name}
                              onChange={(e) => updateTemplate(currentTplIdx, { name: e.target.value })}
                            />
                          </div>
                          <div className="form-field">
                            <label>Short Description</label>
                            <input
                              className="input"
                              value={currentTpl.description || ''}
                              onChange={(e) => updateTemplate(currentTplIdx, { description: e.target.value })}
                              placeholder="e.g. Full mandapa frame + arch"
                            />
                          </div>
                        </div>

                        {/* Default Charges & Slab for this Template */}
                        <div className="tpl-defaults-box">
                          <div style={{ fontWeight: 800, fontSize: 12.5, color: '#3b210e', marginBottom: 10 }}>
                            Default Pricing Options Applied With This Template
                          </div>
                          <div className="pricing-four-grid" style={{ gap: 10 }}>
                            <div className="form-field">
                              <label>பலகை Slab</label>
                              <select
                                className="select"
                                value={currentTpl.plank_tier || 'plank_heavy_rate'}
                                onChange={(e) => updateTemplate(currentTplIdx, { plank_tier: e.target.value })}
                              >
                                {PLANK_TIERS.map((t) => (
                                  <option key={t.key} value={t.key}>{t.label}</option>
                                ))}
                              </select>
                            </div>
                            <div className="form-field">
                              <label>Regular ₹/CFT (Optional)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                placeholder="Auto Wood Rate"
                                value={currentTpl.regular_rate_override ?? ''}
                                onChange={(e) => updateTemplate(currentTplIdx, { regular_rate_override: e.target.value })}
                              />
                            </div>
                            <div className="form-field">
                              <label>Planing (₹/CFT, 0=OFF)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                value={currentTpl.planing_enabled ? currentTpl.planing_rate : 0}
                                onChange={(e) => {
                                  const v = Number(e.target.value) || 0;
                                  updateTemplate(currentTplIdx, { planing_enabled: v > 0, planing_rate: v });
                                }}
                              />
                            </div>
                            <div className="form-field">
                              <label>Seasoning (₹/CFT, 0=OFF)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                value={currentTpl.seasoning_enabled ? currentTpl.seasoning_rate : 0}
                                onChange={(e) => {
                                  const v = Number(e.target.value) || 0;
                                  updateTemplate(currentTplIdx, { seasoning_enabled: v > 0, seasoning_rate: v });
                                }}
                              />
                            </div>
                            <div className="form-field">
                              <label>Labour (₹)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                value={currentTpl.labour_amount}
                                onChange={(e) => updateTemplate(currentTplIdx, { labour_amount: e.target.value })}
                              />
                            </div>
                            <div className="form-field">
                              <label>Hand Carving (₹)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                value={currentTpl.carving_amount}
                                onChange={(e) => updateTemplate(currentTplIdx, { carving_amount: e.target.value })}
                              />
                            </div>
                            <div className="form-field">
                              <label>Polish (₹)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                value={currentTpl.polish_amount}
                                onChange={(e) => updateTemplate(currentTplIdx, { polish_amount: e.target.value })}
                              />
                            </div>
                            <div className="form-field">
                              <label>Paste + கிளாம்பு (₹)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                value={currentTpl.paste_amount}
                                onChange={(e) => updateTemplate(currentTplIdx, { paste_amount: e.target.value })}
                              />
                            </div>
                            <div className="form-field">
                              <label>CNC Door (₹)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                value={currentTpl.cnc_amount || 0}
                                onChange={(e) => updateTemplate(currentTplIdx, { cnc_amount: e.target.value })}
                              />
                            </div>
                            <div className="form-field">
                              <label>MS Grill (kg)</label>
                              <input
                                type="number"
                                min="0"
                                className="input dim-input"
                                value={currentTpl.grill_kg || 0}
                                onChange={(e) => updateTemplate(currentTplIdx, { grill_kg: e.target.value })}
                              />
                            </div>
                          </div>

                          <div style={{ display: 'flex', gap: 18, flexWrap: 'wrap', marginTop: 10, fontSize: 12.5 }}>
                            <label style={{ display: 'inline-flex', alignItems: 'center', gap: 6, cursor: 'pointer', fontWeight: 600 }}>
                              <input
                                type="checkbox"
                                checked={Boolean(currentTpl.round_up_cft)}
                                onChange={(e) => updateTemplate(currentTplIdx, { round_up_cft: e.target.checked })}
                              />
                              <span>Round-Up Processing CFT (Ceil)</span>
                            </label>
                            <label style={{ display: 'inline-flex', alignItems: 'center', gap: 6, cursor: 'pointer', fontWeight: 600 }}>
                              <input
                                type="checkbox"
                                checked={Boolean(currentTpl.compare_enabled)}
                                onChange={(e) => updateTemplate(currentTplIdx, { compare_enabled: e.target.checked })}
                              />
                              <span>Enable 2-Wood Comparison by default</span>
                            </label>
                          </div>
                        </div>

                        {/* Template Timber Cut-List Rows */}
                        <div>
                          <div className="pricing-card-head" style={{ marginBottom: 10 }}>
                            <div>
                              <h3 style={{ fontSize: 14.5 }}>Timber Pieces ({(currentTpl.size_rows || []).length} rows)</h3>
                              <p>Auto-loaded into Order Price Calculator when this template is applied</p>
                            </div>
                            <button
                              type="button"
                              className="btn btn-primary btn-sm"
                              onClick={() => addTemplateSizeRow(currentTplIdx)}
                            >
                              + Add Timber Piece
                            </button>
                          </div>

                          <div className="size-row-list">
                            {(currentTpl.size_rows || []).map((row, rIdx) => {
                              const rCft = calculateRowCft(row);
                              const plank = isPlankRow(row, threshold);
                              return (
                                <div key={row.id || rIdx} className="size-row-card">
                                  <div className="size-row-top">
                                    <input
                                      className="input calc-mini-input"
                                      style={{ flex: 1, minWidth: 160 }}
                                      value={row.label}
                                      onChange={(e) => updateTemplateSizeRow(currentTplIdx, rIdx, 'label', e.target.value)}
                                    />
                                    <div className="size-row-badges">
                                      <span className="size-cft-pill">{rCft.toFixed(2)} CFT</span>
                                      <span className={plank ? 'tier-badge-plank' : 'tier-badge-reg'}>
                                        {plank ? 'பலகை' : 'Regular'}
                                      </span>
                                      <button
                                        type="button"
                                        className="btn-icon-del"
                                        onClick={() => deleteTemplateSizeRow(currentTplIdx, rIdx)}
                                      >
                                        ✕
                                      </button>
                                    </div>
                                  </div>
                                  <div className="size-row-dims">
                                    <label className="dim-field">
                                      <span>Width (in)</span>
                                      <input
                                        type="number"
                                        step="0.25"
                                        min="0"
                                        className="input dim-input"
                                        value={row.width_in}
                                        onChange={(e) => updateTemplateSizeRow(currentTplIdx, rIdx, 'width_in', e.target.value)}
                                      />
                                    </label>
                                    <label className="dim-field">
                                      <span>Thick (in)</span>
                                      <input
                                        type="number"
                                        step="0.25"
                                        min="0"
                                        className="input dim-input"
                                        value={row.thick_in}
                                        onChange={(e) => updateTemplateSizeRow(currentTplIdx, rIdx, 'thick_in', e.target.value)}
                                      />
                                    </label>
                                    <label className="dim-field">
                                      <span>Length (ft)</span>
                                      <input
                                        type="number"
                                        step="0.25"
                                        min="0"
                                        className="input dim-input"
                                        value={row.length_ft}
                                        onChange={(e) => updateTemplateSizeRow(currentTplIdx, rIdx, 'length_ft', e.target.value)}
                                      />
                                    </label>
                                    <label className="dim-field">
                                      <span>Qty</span>
                                      <input
                                        type="number"
                                        step="1"
                                        min="1"
                                        className="input dim-input"
                                        value={row.qty}
                                        onChange={(e) => updateTemplateSizeRow(currentTplIdx, rIdx, 'qty', e.target.value)}
                                      />
                                    </label>
                                    <label className="dim-joint-check">
                                      <input
                                        type="checkbox"
                                        checked={Boolean(row.is_joint)}
                                        onChange={(e) => updateTemplateSizeRow(currentTplIdx, rIdx, 'is_joint', e.target.checked)}
                                      />
                                      <span>Joint</span>
                                    </label>
                                  </div>
                                </div>
                              );
                            })}
                          </div>

                          <div className="calc-cft-strip">
                            <span>Regular (≤{threshold}&quot;): <strong>{tplCft.regular_cft.toFixed(2)} CFT</strong></span>
                            <span>பலகை (&gt;{threshold}&quot; / Joint): <strong>{tplCft.plank_cft.toFixed(2)} CFT</strong></span>
                            <span>Template Total: <strong>{tplCft.total_cft.toFixed(2)} CFT</strong></span>
                          </div>
                        </div>

                        {/* Default Sculpted Extra Units (Pillars / Gajamugam / Yali) */}
                        <div className="tpl-defaults-box">
                          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
                            <strong style={{ fontSize: 12.5, color: '#3b210e' }}>
                              Default Sculpted Add-ons (Pillars / கஜமுகம் / Yali)
                            </strong>
                            <button
                              type="button"
                              className="quick-pill"
                              onClick={() => addTemplateExtra(currentTplIdx)}
                            >
                              + Add Sculpted Item
                            </button>
                          </div>
                          {(currentTpl.extra_items || []).length === 0 ? (
                            <div style={{ fontSize: 12, color: '#7b6c5d' }}>
                              No extra sculpted units in this template.
                            </div>
                          ) : (
                            <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                              {(currentTpl.extra_items || []).map((ex, exIdx) => (
                                <div key={ex.id || exIdx} className="calc-extra-line">
                                  <input
                                    className="input calc-mini-input"
                                    style={{ flex: '2 1 160px' }}
                                    value={ex.name}
                                    onChange={(e) => updateTemplateExtra(currentTplIdx, exIdx, 'name', e.target.value)}
                                  />
                                  <input
                                    type="number"
                                    min="0"
                                    className="input dim-input"
                                    style={{ width: 70 }}
                                    value={ex.qty}
                                    onChange={(e) => updateTemplateExtra(currentTplIdx, exIdx, 'qty', e.target.value)}
                                  />
                                  <div className="rupee-input-wrap" style={{ width: 125 }}>
                                    <span>₹</span>
                                    <input
                                      type="number"
                                      min="0"
                                      className="input pricing-num-input"
                                      value={ex.rate}
                                      onChange={(e) => updateTemplateExtra(currentTplIdx, exIdx, 'rate', e.target.value)}
                                    />
                                  </div>
                                  <button
                                    type="button"
                                    className="btn-icon-del"
                                    onClick={() => deleteTemplateExtra(currentTplIdx, exIdx)}
                                  >
                                    ✕
                                  </button>
                                </div>
                              ))}
                            </div>
                          )}
                        </div>
                      </div>
                    );
                  })()
                )}
              </div>
            </div>
          )}

          {/* TAB 4: QUOTATION TERMS */}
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
