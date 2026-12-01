import { useEffect, useMemo, useState } from 'react';
import { apiRequest } from '../api';
import {
  DEFAULT_CUTLIST_TEMPLATES,
  DEFAULT_PRICING_SETTINGS,
  PLANK_TIERS,
  applyCutlistTemplateToState,
  buildDefaultSizeRowsFromOrder,
  buildInitialOrderPricingState,
  computeOrderPricing,
  formatINR,
  matchWoodRate,
  openPrintableQuotationPdf,
  summarizeTemplateCft,
} from '../utils/pricingCalculator';

export default function OrderPriceCalculator({ order, onSaved }) {
  const [settings, setSettings] = useState(DEFAULT_PRICING_SETTINGS);
  const [state, setState] = useState(() => buildInitialOrderPricingState(order, DEFAULT_PRICING_SETTINGS, null));
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [savedEstimateAt, setSavedEstimateAt] = useState(null);
  const [error, setError] = useState('');
  const [successMsg, setSuccessMsg] = useState('');
  const [showExtras, setShowExtras] = useState(false);
  const [selectedTemplateId, setSelectedTemplateId] = useState('');

  useEffect(() => {
    let active = true;
    async function loadOrderPricing() {
      setLoading(true);
      setError('');
      setSuccessMsg('');
      try {
        const data = await apiRequest(`/orders/${order.id}/pricing`);
        if (!active) return;
        const loadedSettings = { ...DEFAULT_PRICING_SETTINGS, ...(data?.settings || {}) };
        const saved = data?.estimate || null;
        setSettings(loadedSettings);
        const initState = buildInitialOrderPricingState(order, loadedSettings, saved);
        setState(initState);
        setSavedEstimateAt(saved?.updated_at || null);
        if (
          (initState.extra_items && initState.extra_items.length > 0) ||
          Number(initState.cnc_amount) > 0 ||
          Number(initState.grill_kg) > 0
        ) {
          setShowExtras(true);
        }
      } catch (err) {
        if (!active) return;
        setError(err.message || 'Could not load saved order pricing. Using default rate card.');
        setState(buildInitialOrderPricingState(order, DEFAULT_PRICING_SETTINGS, null));
      } finally {
        if (active) setLoading(false);
      }
    }
    loadOrderPricing();
    return () => {
      active = false;
    };
  }, [order.id]);

  const calc = useMemo(() => computeOrderPricing(state, settings), [state, settings]);

  const woodOptions = settings.wood_rates?.length ? settings.wood_rates : DEFAULT_PRICING_SETTINGS.wood_rates;
  const cutlistTemplates =
    Array.isArray(settings.cutlist_templates) && settings.cutlist_templates.length > 0
      ? settings.cutlist_templates
      : DEFAULT_CUTLIST_TEMPLATES;
  const chargeItems = settings.charge_items || [];
  const carvingPresets = chargeItems.filter((c) => c.group === 'Carving' && !c.name.toLowerCase().includes('cnc'));
  const polishPresets = chargeItems.filter((c) => c.group === 'Polish');
  const labourPresets = chargeItems.filter((c) => c.group === 'Labour' && !c.name.toLowerCase().includes('paste'));
  const pastePresets = chargeItems.filter((c) => c.group === 'Labour' && c.name.toLowerCase().includes('paste'));
  const pillarPresets = chargeItems.filter((c) => c.group === 'Pillars');

  function patch(updates) {
    setState((prev) => ({ ...prev, ...updates }));
    setSuccessMsg('');
  }

  function handlePrimaryWoodChange(woodName) {
    const w = matchWoodRate(woodName, woodOptions);
    const tier = state.plank_tier || 'plank_heavy_rate';
    patch({
      wood_species: w.name,
      primary_regular_rate: Number(w.regular_rate) || 0,
      primary_plank_rate: Number(w[tier] ?? w.plank_heavy_rate) || 0,
    });
  }

  function handlePlankTierChange(newTier) {
    const w1 = matchWoodRate(state.wood_species, woodOptions);
    const w2 = matchWoodRate(state.compare_wood_species, woodOptions);
    patch({
      plank_tier: newTier,
      primary_plank_rate: Number(w1[newTier] ?? w1.plank_heavy_rate) || 0,
      compare_plank_rate: Number(w2[newTier] ?? w2.plank_heavy_rate) || 0,
    });
  }

  function handleCompareWoodChange(woodName) {
    const w = matchWoodRate(woodName, woodOptions);
    const tier = state.plank_tier || 'plank_heavy_rate';
    patch({
      compare_wood_species: w.name,
      compare_regular_rate: Number(w.regular_rate) || 0,
      compare_plank_rate: Number(w[tier] ?? w.plank_heavy_rate) || 0,
    });
  }

  function updateSizeRow(idx, key, val) {
    setState((prev) => {
      const next = [...prev.size_rows];
      const updated = { ...next[idx], [key]: val };
      if (['width_in', 'thick_in', 'length_ft', 'qty'].includes(key)) {
        delete updated.cft_override;
      }
      next[idx] = updated;
      return { ...prev, size_rows: next };
    });
    setSuccessMsg('');
  }

  function addSizeRow() {
    setState((prev) => ({
      ...prev,
      size_rows: [
        ...prev.size_rows,
        {
          id: `row_${Date.now()}`,
          label: 'Extra Timber / Arch Plank',
          width_in: 12,
          thick_in: 2.5,
          length_ft: 8,
          qty: 1,
          is_joint: false,
          is_auto: false,
        },
      ],
    }));
    setSuccessMsg('');
  }

  function removeSizeRow(idx) {
    setState((prev) => ({
      ...prev,
      size_rows: prev.size_rows.filter((_, i) => i !== idx),
    }));
    setSuccessMsg('');
  }

  function resetRowsFromOrder() {
    patch({ size_rows: buildDefaultSizeRowsFromOrder(order) });
  }

  function handleApplyTemplate() {
    const tpl = cutlistTemplates.find((t) => t.id === selectedTemplateId);
    if (!tpl) return;
    setState((prev) => applyCutlistTemplateToState(prev, tpl, settings));
    if ((tpl.extra_items && tpl.extra_items.length > 0) || Number(tpl.cnc_amount) > 0 || Number(tpl.grill_kg) > 0) {
      setShowExtras(true);
    }
    setSuccessMsg(`Applied Cut-List Template: "${tpl.name}" — edit any length/qty & click Save Price to Order.`);
  }

  function handlePresetSelect(fieldPrefix, selectedId, list) {
    if (selectedId === '__none__') {
      patch({
        [`${fieldPrefix}_id`]: '__none__',
        [`${fieldPrefix}_label`]: 'None',
        [`${fieldPrefix}_amount`]: 0,
      });
      return;
    }
    const found = list.find((c) => c.id === selectedId);
    if (found) {
      patch({
        [`${fieldPrefix}_id`]: found.id,
        [`${fieldPrefix}_label`]: found.name,
        [`${fieldPrefix}_amount`]: Number(found.price) || 0,
      });
    } else {
      patch({ [`${fieldPrefix}_id`]: '' });
    }
  }

  function addExtraItem(preset) {
    setShowExtras(true);
    setState((prev) => ({
      ...prev,
      extra_items: [
        ...(prev.extra_items || []),
        {
          id: `ex_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
          name: preset ? preset.name : 'Custom Add-on',
          qty: preset && preset.unit === 'Per Nos' ? 2 : 1,
          rate: preset ? Number(preset.price) || 0 : 10000,
        },
      ],
    }));
    setSuccessMsg('');
  }

  function updateExtraItem(idx, key, val) {
    setState((prev) => {
      const next = [...(prev.extra_items || [])];
      next[idx] = { ...next[idx], [key]: val };
      return { ...prev, extra_items: next };
    });
    setSuccessMsg('');
  }

  function removeExtraItem(idx) {
    setState((prev) => ({
      ...prev,
      extra_items: (prev.extra_items || []).filter((_, i) => i !== idx),
    }));
    setSuccessMsg('');
  }

  async function handleSavePricing() {
    setSaving(true);
    setError('');
    setSuccessMsg('');
    try {
      const payload = {
        wood_species: state.wood_species,
        plank_tier: state.plank_tier,
        compare_enabled: state.compare_enabled,
        compare_wood_species: state.compare_enabled ? state.compare_wood_species : '',
        size_rows: state.size_rows,
        addons: {
          primary_regular_rate: Number(state.primary_regular_rate) || 0,
          primary_plank_rate: Number(state.primary_plank_rate) || 0,
          compare_regular_rate: Number(state.compare_regular_rate) || 0,
          compare_plank_rate: Number(state.compare_plank_rate) || 0,
          carving_id: state.carving_id,
          carving_label: state.carving_label,
          carving_amount: Number(state.carving_amount) || 0,
          polish_id: state.polish_id,
          polish_label: state.polish_label,
          polish_amount: Number(state.polish_amount) || 0,
          labour_id: state.labour_id,
          labour_label: state.labour_label,
          labour_amount: Number(state.labour_amount) || 0,
          paste_id: state.paste_id,
          paste_label: state.paste_label,
          paste_amount: Number(state.paste_amount) || 0,
          planing_enabled: state.planing_enabled,
          planing_rate: Number(state.planing_rate) || 0,
          seasoning_enabled: state.seasoning_enabled,
          seasoning_rate: Number(state.seasoning_rate) || 0,
          round_up_cft: state.round_up_cft,
          gst_percent: Number(state.gst_percent) || 0,
          gst_wood_only: state.gst_wood_only,
          cnc_amount: Number(state.cnc_amount) || 0,
          grill_kg: Number(state.grill_kg) || 0,
          grill_rate: Number(state.grill_rate) || 0,
          extra_items: state.extra_items || [],
        },
        summary: {
          regular_cft: calc.regular_cft,
          plank_cft: calc.plank_cft,
          total_cft: calc.total_cft,
          processing_cft: calc.processing_cft,
          primary: calc.primary,
          compare: calc.compare,
          processing_total: calc.processing_total,
          work_addons_total: calc.work_addons_total,
        },
        estimated_total: calc.primary.estimated_total,
        final_agreed_price: calc.final_agreed_price,
        advance_amount: calc.advance_amount,
        notes: state.notes,
      };

      const data = await apiRequest(`/orders/${order.id}/pricing`, {
        method: 'PUT',
        body: JSON.stringify(payload),
      });
      setSavedEstimateAt(data?.estimate?.updated_at || new Date().toISOString());
      setSuccessMsg('Price & quotation saved to order! Order total, advance & balance updated.');
      if (onSaved) onSaved(data?.estimate);
    } catch (err) {
      setError(err.message || 'Failed to save order pricing');
    } finally {
      setSaving(false);
    }
  }

  if (loading) {
    return (
      <div className="card" style={{ padding: 32, textAlign: 'center', color: '#6f6256' }}>
        Loading order price calculation &amp; Admin rate card...
      </div>
    );
  }

  const compareDiff = calc.compare ? calc.primary.estimated_total - calc.compare.estimated_total : 0;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 14, minWidth: 0 }}>
      {error && <div className="alert-error" style={{ marginBottom: 0 }}>{error}</div>}
      {successMsg && <div className="alert-success" style={{ marginBottom: 0 }}>{successMsg}</div>}

      <div className="order-calc-split">
        {/* LEFT COLUMN: TIMBER SIZES + CARVINGS/POLISH/PROCESSING */}
        <div style={{ display: 'flex', flexDirection: 'column', gap: 16, minWidth: 0 }}>
          {/* PANEL 1: TIMBER SIZES (Responsive Card Rows — Zero Squished Inputs!) */}
          <div className="card" style={{ minWidth: 0 }}>
            <div className="pricing-card-head" style={{ marginBottom: 12 }}>
              <div>
                <h3>1. Timber Sizes (Auto-Loaded from Order + Add More)</h3>
                <p>Edit W&quot; × T&quot; × Len&apos; × Qty or add arch/window/pillar pieces — CFT &amp; tier update live</p>
              </div>
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                <button type="button" className="btn btn-outline btn-sm" onClick={resetRowsFromOrder}>
                  Reset Auto
                </button>
                <button type="button" className="btn btn-primary btn-sm" onClick={addSizeRow}>
                  + Add Extra Size Row
                </button>
              </div>
            </div>

            {/* 1-Click Apply Cut-List Template Bar */}
            <div className="calc-template-bar">
              <div style={{ display: 'flex', alignItems: 'center', gap: 8, flex: 1, minWidth: 200 }}>
                <span style={{ fontWeight: 800, fontSize: 12.5, color: '#3b210e', whiteSpace: 'nowrap' }}>
                  📐 Cut-List Template:
                </span>
                <select
                  className="select"
                  style={{ flex: 1, minWidth: 0, padding: '6px 10px', fontSize: 13 }}
                  value={selectedTemplateId}
                  onChange={(e) => setSelectedTemplateId(e.target.value)}
                >
                  <option value="">-- Select Template (Mandapa / Arch / 14&apos; Elev.) --</option>
                  {cutlistTemplates.map((tpl) => {
                    const c = summarizeTemplateCft(tpl, settings.plank_width_threshold);
                    return (
                      <option key={tpl.id} value={tpl.id}>
                        {tpl.name} ({(tpl.size_rows || []).length} pcs • {c.total_cft.toFixed(2)} CFT)
                      </option>
                    );
                  })}
                </select>
              </div>
              <button
                type="button"
                className="btn btn-primary btn-sm"
                disabled={!selectedTemplateId}
                onClick={handleApplyTemplate}
              >
                Apply Template
              </button>
            </div>

            {/* Wood Species, Plank Slab & Per-Order Rate Overrides */}
            <div className="calc-wood-pickers">
              <div className="form-field" style={{ minWidth: 0 }}>
                <label>Primary Wood Species</label>
                <select
                  className="select"
                  style={{ width: '100%' }}
                  value={state.wood_species}
                  onChange={(e) => handlePrimaryWoodChange(e.target.value)}
                >
                  {woodOptions.map((w) => (
                    <option key={w.id || w.name} value={w.name}>
                      {w.name}
                    </option>
                  ))}
                </select>
              </div>
              <div className="form-field" style={{ minWidth: 0 }}>
                <label>பலகை (Plank) Rate Slab</label>
                <select
                  className="select"
                  style={{ width: '100%' }}
                  value={state.plank_tier}
                  onChange={(e) => handlePlankTierChange(e.target.value)}
                >
                  {PLANK_TIERS.map((t) => (
                    <option key={t.key} value={t.key}>
                      {t.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="form-field" style={{ minWidth: 0 }}>
                <label>Regular Rate (₹ / CFT)</label>
                <div className="rupee-input-wrap">
                  <span>₹</span>
                  <input
                    type="number"
                    min="0"
                    className="input pricing-num-input"
                    value={state.primary_regular_rate}
                    onChange={(e) => patch({ primary_regular_rate: e.target.value })}
                  />
                </div>
              </div>
              <div className="form-field" style={{ minWidth: 0 }}>
                <label>பலகை Rate (₹ / CFT)</label>
                <div className="rupee-input-wrap">
                  <span>₹</span>
                  <input
                    type="number"
                    min="0"
                    className="input pricing-num-input"
                    value={state.primary_plank_rate}
                    onChange={(e) => patch({ primary_plank_rate: e.target.value })}
                  />
                </div>
              </div>
            </div>

            {/* Responsive Timber Row Cards (Every number clearly visible!) */}
            <div className="size-row-list">
              {calc.rows.map((row, idx) => (
                <div key={row.id || idx} className="size-row-card">
                  <div className="size-row-top">
                    <div style={{ display: 'flex', alignItems: 'center', gap: 8, flex: 1, minWidth: 160 }}>
                      {row.is_auto && <span className="badge-auto-mini">AUTO</span>}
                      <input
                        className="input calc-mini-input"
                        style={{ width: '100%' }}
                        value={row.label}
                        onChange={(e) => updateSizeRow(idx, 'label', e.target.value)}
                        placeholder="Timber part name"
                      />
                    </div>
                    <div className="size-row-badges">
                      <span className="size-cft-pill">{row.cft.toFixed(2)} CFT</span>
                      <span className={row.is_plank ? 'tier-badge-plank' : 'tier-badge-reg'}>
                        {row.is_plank ? 'பலகை' : 'Regular'}
                      </span>
                      <button
                        type="button"
                        className="btn-icon-del"
                        title="Remove size row"
                        onClick={() => removeSizeRow(idx)}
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
                        onChange={(e) => updateSizeRow(idx, 'width_in', e.target.value)}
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
                        onChange={(e) => updateSizeRow(idx, 'thick_in', e.target.value)}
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
                        onChange={(e) => updateSizeRow(idx, 'length_ft', e.target.value)}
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
                        onChange={(e) => updateSizeRow(idx, 'qty', e.target.value)}
                      />
                    </label>
                    <label className="dim-joint-check" title="Mark as Joint board (uses பலகை rate)">
                      <input
                        type="checkbox"
                        checked={Boolean(row.is_joint)}
                        onChange={(e) => updateSizeRow(idx, 'is_joint', e.target.checked)}
                      />
                      <span>Joint</span>
                    </label>
                  </div>
                </div>
              ))}
            </div>

            <div className="calc-cft-strip">
              <span>Regular (≤{settings.plank_width_threshold}&quot;): <strong>{calc.regular_cft.toFixed(2)} CFT</strong></span>
              <span>பலகை (&gt;{settings.plank_width_threshold}&quot; / Joint): <strong>{calc.plank_cft.toFixed(2)} CFT</strong></span>
              <span>Total Wood: <strong>{calc.total_cft.toFixed(2)} CFT</strong></span>
            </div>
          </div>

          {/* PANEL 2: CARVINGS, POLISH & PROCESSING */}
          <div className="card" style={{ minWidth: 0 }}>
            <div className="pricing-card-head" style={{ marginBottom: 12 }}>
              <div>
                <h3>2. Carvings, Polish &amp; Processing (From Admin Settings — Editable)</h3>
                <p>Select presets or type any custom rupee amount directly for this order</p>
              </div>
              <button
                type="button"
                className="btn btn-outline btn-sm"
                onClick={() => setShowExtras((v) => !v)}
              >
                {showExtras ? 'Hide Pillars / CNC / Grill' : '+ Pillars / கஜமுகம் / Yali / Grill'}
              </button>
            </div>

            <div className="calc-addons-grid">
              {/* Hand Carving */}
              <div className="calc-addon-field">
                <label>Hand Carving Preset</label>
                <div className="calc-addon-row">
                  <select
                    className="select"
                    value={state.carving_id}
                    onChange={(e) => handlePresetSelect('carving', e.target.value, carvingPresets)}
                  >
                    <option value="__none__">None (₹0)</option>
                    {carvingPresets.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.name}
                      </option>
                    ))}
                    <option value="">Custom</option>
                  </select>
                  <div className="rupee-input-wrap calc-amt-box">
                    <span>₹</span>
                    <input
                      type="number"
                      min="0"
                      className="input pricing-num-input"
                      value={state.carving_amount}
                      onChange={(e) => patch({ carving_amount: e.target.value })}
                    />
                  </div>
                </div>
              </div>

              {/* Polish */}
              <div className="calc-addon-field">
                <label>Polish Package</label>
                <div className="calc-addon-row">
                  <select
                    className="select"
                    value={state.polish_id}
                    onChange={(e) => handlePresetSelect('polish', e.target.value, polishPresets)}
                  >
                    <option value="__none__">None (₹0)</option>
                    {polishPresets.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.name}
                      </option>
                    ))}
                    <option value="">Custom</option>
                  </select>
                  <div className="rupee-input-wrap calc-amt-box">
                    <span>₹</span>
                    <input
                      type="number"
                      min="0"
                      className="input pricing-num-input"
                      value={state.polish_amount}
                      onChange={(e) => patch({ polish_amount: e.target.value })}
                    />
                  </div>
                </div>
              </div>

              {/* Labour */}
              <div className="calc-addon-field">
                <label>Labour Charge</label>
                <div className="calc-addon-row">
                  <select
                    className="select"
                    value={state.labour_id}
                    onChange={(e) => handlePresetSelect('labour', e.target.value, labourPresets)}
                  >
                    <option value="__none__">None (₹0)</option>
                    {labourPresets.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.name}
                      </option>
                    ))}
                    <option value="">Custom</option>
                  </select>
                  <div className="rupee-input-wrap calc-amt-box">
                    <span>₹</span>
                    <input
                      type="number"
                      min="0"
                      className="input pricing-num-input"
                      value={state.labour_amount}
                      onChange={(e) => patch({ labour_amount: e.target.value })}
                    />
                  </div>
                </div>
              </div>

              {/* Paste + Clamp */}
              <div className="calc-addon-field">
                <label>Paste + கிளாம்பு (Clamp)</label>
                <div className="calc-addon-row">
                  <select
                    className="select"
                    value={state.paste_id}
                    onChange={(e) => handlePresetSelect('paste', e.target.value, pastePresets)}
                  >
                    <option value="__none__">None (₹0)</option>
                    {pastePresets.map((c) => (
                      <option key={c.id} value={c.id}>
                        {c.name}
                      </option>
                    ))}
                    <option value="">Custom</option>
                  </select>
                  <div className="rupee-input-wrap calc-amt-box">
                    <span>₹</span>
                    <input
                      type="number"
                      min="0"
                      className="input pricing-num-input"
                      value={state.paste_amount}
                      onChange={(e) => patch({ paste_amount: e.target.value })}
                    />
                  </div>
                </div>
              </div>

              {/* Planing */}
              <div className="calc-addon-field">
                <label>Planing ({calc.processing_cft} CFT × ₹{state.planing_rate}/CFT)</label>
                <div className="calc-addon-row">
                  <select
                    className="select"
                    value={state.planing_enabled ? String(state.planing_rate) : 'OFF'}
                    onChange={(e) => {
                      if (e.target.value === 'OFF') patch({ planing_enabled: false });
                      else patch({ planing_enabled: true, planing_rate: Number(e.target.value) });
                    }}
                  >
                    <option value="OFF">OFF (₹0)</option>
                    <option value="200">ON • ₹200 / CFT</option>
                    <option value="300">ON • ₹300 / CFT</option>
                    <option value="350">ON • ₹350 / CFT</option>
                    {![200, 300, 350].includes(Number(state.planing_rate)) && (
                      <option value={String(state.planing_rate)}>ON • ₹{state.planing_rate} / CFT</option>
                    )}
                  </select>
                  <div className="calc-computed-box">{formatINR(calc.planing_amount)}</div>
                </div>
              </div>

              {/* Seasoning */}
              <div className="calc-addon-field">
                <label>Seasoning ({calc.processing_cft} CFT × ₹{state.seasoning_rate}/CFT)</label>
                <div className="calc-addon-row">
                  <select
                    className="select"
                    value={state.seasoning_enabled ? String(state.seasoning_rate) : 'OFF'}
                    onChange={(e) => {
                      if (e.target.value === 'OFF') patch({ seasoning_enabled: false });
                      else patch({ seasoning_enabled: true, seasoning_rate: Number(e.target.value) });
                    }}
                  >
                    <option value="OFF">OFF (Not Included)</option>
                    <option value="300">ON • ₹300 / CFT</option>
                    <option value="350">ON • ₹350 / CFT</option>
                    {![0, 300, 350].includes(Number(state.seasoning_rate)) && (
                      <option value={String(state.seasoning_rate)}>ON • ₹{state.seasoning_rate} / CFT</option>
                    )}
                  </select>
                  <div className="calc-computed-box">{formatINR(calc.seasoning_amount)}</div>
                </div>
              </div>
            </div>

            <div style={{ marginTop: 10, display: 'flex', flexWrap: 'wrap', gap: 14, fontSize: 12.5 }}>
              <label style={{ display: 'inline-flex', alignItems: 'center', gap: 7, cursor: 'pointer', fontWeight: 600, color: '#5c4b3b' }}>
                <input
                  type="checkbox"
                  checked={Boolean(state.round_up_cft)}
                  onChange={(e) => patch({ round_up_cft: e.target.checked })}
                />
                <span>Round-Up Processing CFT (e.g. 96.62 → 97 CFT)</span>
              </label>
            </div>

            {/* Optional Extra Section: Pillars, Gajamugam, Yali, CNC, MS Grill */}
            {showExtras && (
              <div className="calc-extras-panel">
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 8, marginBottom: 10 }}>
                  <strong style={{ fontSize: 12.5, color: '#3b210e' }}>
                    Sculpted Units (Pillars / கஜமுகம் / Yali), CNC &amp; MS Grill
                  </strong>
                  <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                    {pillarPresets.map((p) => (
                      <button
                        key={p.id}
                        type="button"
                        className="quick-pill"
                        onClick={() => addExtraItem(p)}
                      >
                        + {p.name}
                      </button>
                    ))}
                    <button type="button" className="quick-pill" onClick={() => addExtraItem(null)}>
                      + Custom Item
                    </button>
                  </div>
                </div>

                <div className="calc-addons-grid" style={{ marginBottom: 10 }}>
                  <div className="calc-addon-field">
                    <label>CNC Design Door (₹)</label>
                    <div className="rupee-input-wrap">
                      <span>₹</span>
                      <input
                        type="number"
                        min="0"
                        className="input pricing-num-input"
                        value={state.cnc_amount}
                        onChange={(e) => patch({ cnc_amount: e.target.value })}
                      />
                    </div>
                  </div>
                  <div className="calc-addon-field">
                    <label>MS 16mm Grill (kg × ₹{state.grill_rate}/kg = {formatINR(calc.grill_amount)})</label>
                    <div className="calc-addon-row">
                      <input
                        type="number"
                        min="0"
                        className="input"
                        style={{ flex: 1, minWidth: 70 }}
                        placeholder="Weight in kg"
                        value={state.grill_kg}
                        onChange={(e) => patch({ grill_kg: e.target.value })}
                      />
                      <div className="rupee-input-wrap calc-amt-box">
                        <span>₹/kg</span>
                        <input
                          type="number"
                          min="0"
                          className="input pricing-num-input"
                          value={state.grill_rate}
                          onChange={(e) => patch({ grill_rate: e.target.value })}
                        />
                      </div>
                    </div>
                  </div>
                </div>

                {(state.extra_items || []).length > 0 && (
                  <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                    {(state.extra_items || []).map((ex, idx) => (
                      <div key={ex.id || idx} className="calc-extra-line">
                        <input
                          className="input calc-mini-input"
                          style={{ flex: '2 1 160px' }}
                          value={ex.name}
                          onChange={(e) => updateExtraItem(idx, 'name', e.target.value)}
                          placeholder="Item name (e.g. Pillar 7', கஜமுகம்)"
                        />
                        <input
                          type="number"
                          min="0"
                          className="input dim-input"
                          style={{ width: 70 }}
                          value={ex.qty}
                          onChange={(e) => updateExtraItem(idx, 'qty', e.target.value)}
                          title="Quantity"
                        />
                        <div className="rupee-input-wrap" style={{ width: 120 }}>
                          <span>₹</span>
                          <input
                            type="number"
                            min="0"
                            className="input pricing-num-input"
                            value={ex.rate}
                            onChange={(e) => updateExtraItem(idx, 'rate', e.target.value)}
                          />
                        </div>
                        <span style={{ minWidth: 85, textAlign: 'right', fontFamily: 'Consolas, monospace', fontWeight: 700, fontSize: 12.5 }}>
                          {formatINR((Number(ex.qty) || 0) * (Number(ex.rate) || 0))}
                        </span>
                        <button type="button" className="btn-icon-del" onClick={() => removeExtraItem(idx)}>
                          ✕
                        </button>
                      </div>
                    ))}
                  </div>
                )}
              </div>
            )}

            {/* Compare 2nd Wood Option Strip */}
            <div className="calc-compare-strip">
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap', flex: 1, minWidth: 200 }}>
                <span>🪵 Compare 2nd Wood:</span>
                <select
                  className="select"
                  style={{ padding: '5px 10px', fontSize: 13, maxWidth: '100%' }}
                  disabled={!state.compare_enabled}
                  value={state.compare_wood_species}
                  onChange={(e) => handleCompareWoodChange(e.target.value)}
                >
                  {woodOptions.map((w) => (
                    <option key={w.id || w.name} value={w.name}>
                      {w.name}
                    </option>
                  ))}
                </select>
              </div>
              <label style={{ display: 'flex', alignItems: 'center', gap: 8, cursor: 'pointer', fontWeight: 700 }}>
                <input
                  type="checkbox"
                  checked={Boolean(state.compare_enabled)}
                  onChange={(e) => patch({ compare_enabled: e.target.checked })}
                />
                <span>{state.compare_enabled ? 'ON' : 'OFF'}</span>
              </label>
            </div>
          </div>
        </div>

        {/* RIGHT COLUMN: STICKY LIVE ORDER PRICE SUMMARY */}
        <div style={{ minWidth: 0 }}>
          <div className="order-quote-card">
            <div>
              <div className="pricing-card-head" style={{ borderBottom: '1.5px solid #ece4da', paddingBottom: 12, marginBottom: 10 }}>
                <div>
                  <h3 style={{ fontSize: 16 }}>Live Order Price Summary</h3>
                  <p>
                    Admin / Owner Only • {savedEstimateAt ? `Saved ${String(savedEstimateAt).slice(0, 16)}` : 'Auto-calculated from Order + Rate Card'}
                  </p>
                </div>
                <span className="badge-live-sync">● AUTO-SYNCED</span>
              </div>

              <div className="table-wrap">
                <table className="quote-summary-table">
                  <thead>
                    <tr>
                      <th>Particulars</th>
                      <th style={{ textAlign: 'right' }}>
                        {calc.primary.wood_name.split('(')[0].trim()}
                        <div style={{ fontSize: 10, fontWeight: 500, color: '#7b6c5d' }}>
                          {formatINR(calc.primary.regular_rate)} / {formatINR(calc.primary.plank_rate)}
                        </div>
                      </th>
                      {calc.compare && (
                        <th style={{ textAlign: 'right' }}>
                          {calc.compare.wood_name.split('(')[0].trim()}
                          <div style={{ fontSize: 10, fontWeight: 500, color: '#7b6c5d' }}>
                            {formatINR(calc.compare.regular_rate)} / {formatINR(calc.compare.plank_rate)}
                          </div>
                        </th>
                      )}
                    </tr>
                  </thead>
                  <tbody>
                    <tr>
                      <td>Regular Wood ({calc.regular_cft.toFixed(2)} CFT)</td>
                      <td className="num-cell">{formatINR(calc.primary.regular_amount)}</td>
                      {calc.compare && <td className="num-cell">{formatINR(calc.compare.regular_amount)}</td>}
                    </tr>
                    <tr>
                      <td>பலகை / Plank ({calc.plank_cft.toFixed(2)} CFT)</td>
                      <td className="num-cell">{formatINR(calc.primary.plank_amount)}</td>
                      {calc.compare && <td className="num-cell">{formatINR(calc.compare.plank_amount)}</td>}
                    </tr>
                    {calc.gst_wood_only && (
                      <tr>
                        <td>GST {calc.gst_percent}% (Wood Only)</td>
                        <td className="num-cell">{formatINR(calc.primary.gst_amount)}</td>
                        {calc.compare && <td className="num-cell">{formatINR(calc.compare.gst_amount)}</td>}
                      </tr>
                    )}
                    <tr className="quote-sub-row">
                      <td>Wood Subtotal {calc.gst_wood_only ? '(With GST)' : ''}</td>
                      <td className="num-cell">{formatINR(calc.primary.wood_subtotal)}</td>
                      {calc.compare && <td className="num-cell">{formatINR(calc.compare.wood_subtotal)}</td>}
                    </tr>
                    <tr>
                      <td>Planing + Seasoning ({calc.processing_cft} CFT)</td>
                      <td className="num-cell">{formatINR(calc.processing_total)}</td>
                      {calc.compare && <td className="num-cell">{formatINR(calc.processing_total)}</td>}
                    </tr>
                    <tr>
                      <td>Labour + Carving + Polish + Paste</td>
                      <td className="num-cell">
                        {formatINR(calc.labour_amount + calc.carving_amount + calc.polish_amount + calc.paste_amount)}
                      </td>
                      {calc.compare && (
                        <td className="num-cell">
                          {formatINR(calc.labour_amount + calc.carving_amount + calc.polish_amount + calc.paste_amount)}
                        </td>
                      )}
                    </tr>
                    {(calc.extra_items_total > 0 || calc.cnc_amount > 0 || calc.grill_amount > 0) && (
                      <tr>
                        <td>Pillars / CNC / Grill Add-ons</td>
                        <td className="num-cell">
                          {formatINR(calc.extra_items_total + calc.cnc_amount + calc.grill_amount)}
                        </td>
                        {calc.compare && (
                          <td className="num-cell">
                            {formatINR(calc.extra_items_total + calc.cnc_amount + calc.grill_amount)}
                          </td>
                        )}
                      </tr>
                    )}
                    {!calc.gst_wood_only && (
                      <tr>
                        <td>GST {calc.gst_percent}% (Full Bill)</td>
                        <td className="num-cell">{formatINR(calc.primary.gst_amount)}</td>
                        {calc.compare && <td className="num-cell">{formatINR(calc.compare.gst_amount)}</td>}
                      </tr>
                    )}
                    <tr className="quote-total-row">
                      <td>ESTIMATED TOTAL</td>
                      <td className="num-cell">{formatINR(calc.primary.estimated_total)}</td>
                      {calc.compare && (
                        <td className="num-cell" style={{ color: '#f6ce69' }}>
                          {formatINR(calc.compare.estimated_total)}
                        </td>
                      )}
                    </tr>
                  </tbody>
                </table>
              </div>

              {calc.compare && compareDiff !== 0 && (
                <div className="calc-savings-bar">
                  <span>
                    💡 {compareDiff > 0 ? calc.compare.wood_name.split('(')[0].trim() : calc.primary.wood_name.split('(')[0].trim()} saves
                  </span>
                  <strong>{formatINR(Math.abs(compareDiff))}</strong>
                </div>
              )}
            </div>

            <div>
              {/* Final Agreed / Advance / Balance */}
              <div className="calc-payment-grid">
                <div className="form-field" style={{ minWidth: 0 }}>
                  <label>Final Agreed Price (₹)</label>
                  <input
                    type="number"
                    min="0"
                    className="input calc-pay-input"
                    style={{ width: '100%' }}
                    placeholder={String(calc.primary.estimated_total)}
                    value={state.final_agreed_price}
                    onChange={(e) => patch({ final_agreed_price: e.target.value })}
                  />
                </div>
                <div className="form-field" style={{ minWidth: 0 }}>
                  <label>Advance Paid (₹)</label>
                  <input
                    type="number"
                    min="0"
                    className="input calc-pay-input"
                    style={{ width: '100%' }}
                    value={state.advance_amount}
                    onChange={(e) => patch({ advance_amount: e.target.value })}
                  />
                </div>
                <div className="form-field" style={{ minWidth: 0 }}>
                  <label>Balance Due</label>
                  <div className="calc-balance-display">{formatINR(calc.balance_amount)}</div>
                </div>
              </div>

              <div className="form-field" style={{ marginTop: 10 }}>
                <label>Quotation / Negotiation Note (Optional)</label>
                <input
                  className="input"
                  style={{ fontSize: 13, width: '100%' }}
                  placeholder="e.g. Customer negotiated ₹2,50,000, hardware & glass separate"
                  value={state.notes}
                  onChange={(e) => patch({ notes: e.target.value })}
                />
              </div>

              <div className="calc-action-buttons">
                <button
                  type="button"
                  className="btn btn-success"
                  disabled={saving}
                  onClick={handleSavePricing}
                >
                  {saving ? 'Saving...' : '💾 Save Price to Order'}
                </button>
                <button
                  type="button"
                  className="btn btn-primary"
                  onClick={() => openPrintableQuotationPdf({ order, state, calc, settings })}
                >
                  📄 Download Quotation PDF
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
