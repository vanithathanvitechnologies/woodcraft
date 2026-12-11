export const DEFAULT_CUTLIST_TEMPLATES = [
  {
    id: 'tpl_mandapa',
    name: 'மண்டப மெயின் வாசல் (Mandapa Main Entrance)',
    description: 'Full carved temple mandapa entrance frame + joint arch boards (52.57 CFT)',
    plank_tier: 'plank_heavy_rate',
    regular_rate_override: 6500,
    planing_enabled: true,
    planing_rate: 350,
    seasoning_enabled: true,
    seasoning_rate: 350,
    round_up_cft: false,
    compare_enabled: false,
    carving_id: 'carving_mandapa',
    carving_label: 'Hand Carving — Mandapa Full Frame',
    carving_amount: 375000,
    polish_id: 'polish_matt',
    polish_label: 'Sealer + Polish (Door + நிலை)',
    polish_amount: 150000,
    labour_id: 'labour_mandapa',
    labour_label: 'Mandapa Main Entrance Labour',
    labour_amount: 60000,
    paste_id: 'paste_mandapa',
    paste_label: 'Paste + கிளாம்பு (Mandapa)',
    paste_amount: 6500,
    cnc_amount: 0,
    grill_kg: 0,
    extra_items: [],
    size_rows: [
      { id: 'm1', label: 'Heavy Mandapa Beam (12×5)', width_in: 12, thick_in: 5, length_ft: 40, qty: 1, is_joint: false },
      { id: 'm2', label: 'Joint Arch Board (45×2.5)', width_in: 45, thick_in: 2.5, length_ft: 8, qty: 2, is_joint: true },
      { id: 'm3', label: 'Joint Shutter (36×2.5)', width_in: 36, thick_in: 2.5, length_ft: 12, qty: 1, is_joint: true },
      { id: 'm4', label: 'Side Board (8×2.5)', width_in: 8, thick_in: 2.5, length_ft: 42, qty: 1, is_joint: false },
      { id: 'm5', label: 'Border Plank (10×2.5)', width_in: 10, thick_in: 2.5, length_ft: 5, qty: 2, is_joint: false },
      { id: 'm6', label: 'Regular Frame (5×2.5)', width_in: 5, thick_in: 2.5, length_ft: 96, qty: 1, is_joint: false },
    ],
  },
  {
    id: 'tpl_karaikudi',
    name: 'Karaikudi Carved Main Arch Door',
    description: 'Traditional heavy carved nilai & crown arch frame (32.15 CFT)',
    plank_tier: 'plank_heavy_rate',
    regular_rate_override: 7000,
    planing_enabled: true,
    planing_rate: 200,
    seasoning_enabled: true,
    seasoning_rate: 350,
    round_up_cft: false,
    compare_enabled: false,
    carving_id: 'carving_karaikudi',
    carving_label: 'Hand Carving — Heavy Carved Arch',
    carving_amount: 170000,
    polish_id: 'polish_primer_sealer_lab',
    polish_label: 'Primer + Sealer + Polish + Labour',
    polish_amount: 50000,
    labour_id: 'labour_door',
    labour_label: 'Door / Arch Labour',
    labour_amount: 50400,
    paste_id: 'paste_small',
    paste_label: 'Paste + கிளாம்பு (Standard Door)',
    paste_amount: 3500,
    cnc_amount: 0,
    grill_kg: 0,
    extra_items: [],
    size_rows: [
      { id: 'k1', label: 'Heavy Nilai (9×6)', width_in: 9, thick_in: 6, length_ft: 22, qty: 1, is_joint: false },
      { id: 'k2', label: 'Arch Crown (18×4)', width_in: 18, thick_in: 4, length_ft: 8, qty: 1, is_joint: false },
      { id: 'k3', label: 'Joint Shutter (22×2.5)', width_in: 22, thick_in: 2.5, length_ft: 7, qty: 2, is_joint: true },
      { id: 'k4', label: 'Top Arch Plank (24×2.5)', width_in: 24, thick_in: 2.5, length_ft: 8.5, qty: 1, is_joint: false },
      { id: 'k5', label: 'Side Carved Plank (12×2.5)', width_in: 12, thick_in: 2.5, length_ft: 8.5, qty: 2, is_joint: false },
      { id: 'k6', label: 'Regular Frame A (5×2.5)', width_in: 5, thick_in: 2.5, length_ft: 45, qty: 1, is_joint: false },
      { id: 'k7', label: 'Regular Frame B (5×2.5)', width_in: 5, thick_in: 2.5, length_ft: 7, qty: 4, is_joint: false },
      { id: 'k8', label: 'Regular Frame C (6×2.5)', width_in: 6, thick_in: 2.5, length_ft: 2.5, qty: 4, is_joint: false },
    ],
  },
  {
    id: 'tpl_deity_pillars',
    name: 'Triple-Deity + Lion Pillars Door (2-Wood Compare)',
    description: 'Ganesha-Lakshmi-Murugan top panel + 2 Pillars + 2 கஜமுகம் (37.70 CFT)',
    plank_tier: 'plank_std_rate',
    regular_rate_override: 6500,
    planing_enabled: true,
    planing_rate: 200,
    seasoning_enabled: false,
    seasoning_rate: 0,
    round_up_cft: false,
    compare_enabled: true,
    carving_id: 'carving_arch',
    carving_label: 'Hand Carving — Full Arch / Deity',
    carving_amount: 150000,
    polish_id: 'polish_sealer_primer',
    polish_label: 'Sealer + Primer + Polish',
    polish_amount: 60000,
    labour_id: 'labour_heavy',
    labour_label: 'Heavy Carved Door Labour',
    labour_amount: 67200,
    paste_id: 'paste_small',
    paste_label: 'Paste + கிளாம்பு (Standard Door)',
    paste_amount: 3500,
    cnc_amount: 0,
    grill_kg: 0,
    extra_items: [
      { id: 'ex_p', name: 'Pillar Design (Standard)', qty: 2, rate: 50000 },
      { id: 'ex_g', name: 'கஜமுகம் (Gajamugam)', qty: 2, rate: 20000 },
    ],
    size_rows: [
      { id: 'c1', label: 'Main Frame (9×5)', width_in: 9, thick_in: 5, length_ft: 23, qty: 1, is_joint: false },
      { id: 'c2', label: 'Top Carving Panel (24×4)', width_in: 24, thick_in: 4, length_ft: 9, qty: 1, is_joint: false },
      { id: 'c3', label: 'Top Backing (24×2)', width_in: 24, thick_in: 2, length_ft: 9, qty: 1, is_joint: false },
      { id: 'c4', label: 'Side Planks (12×2)', width_in: 12, thick_in: 2, length_ft: 31, qty: 1, is_joint: false },
      { id: 'c5', label: 'Door Shutter (30×2.5)', width_in: 30, thick_in: 2.5, length_ft: 14, qty: 1, is_joint: false },
      { id: 'c6', label: 'Side Board (8×2.5)', width_in: 8, thick_in: 2.5, length_ft: 2.5, qty: 2, is_joint: false },
      { id: 'c7', label: 'Frame A (6×2.5)', width_in: 6, thick_in: 2.5, length_ft: 33, qty: 1, is_joint: false },
      { id: 'c8', label: 'Frame B (5×2)', width_in: 5, thick_in: 2, length_ft: 13, qty: 1, is_joint: false },
      { id: 'c9', label: 'Frame C (6×3)', width_in: 6, thick_in: 3, length_ft: 13, qty: 1, is_joint: false },
      { id: 'c10', label: 'Frame D (5×2.5)', width_in: 5, thick_in: 2.5, length_ft: 8, qty: 2, is_joint: false },
      { id: 'c11', label: 'Frame E (5×2)', width_in: 5, thick_in: 2, length_ft: 7, qty: 2, is_joint: false },
    ],
  },
  {
    id: 'tpl_elevation_14ft',
    name: "14' Full Gajalakshmi Elevation (With Side Windows)",
    description: 'Full 14ft elevation cladding, double door, 2 side windows, 7ft pillars, Yali & MS grill (96.62 CFT)',
    plank_tier: 'plank_jumbo_rate',
    regular_rate_override: 7000,
    planing_enabled: true,
    planing_rate: 300,
    seasoning_enabled: true,
    seasoning_rate: 300,
    round_up_cft: true,
    compare_enabled: false,
    carving_id: 'carving_lakshmi',
    carving_label: 'Hand Carving — Centre Lakshmi',
    carving_amount: 35000,
    polish_id: 'polish_matt',
    polish_label: 'Matt Polish',
    polish_amount: 150000,
    labour_id: 'labour_elevation',
    labour_label: "Full 14' Elevation Labour",
    labour_amount: 280000,
    paste_id: 'paste_elevation',
    paste_label: 'Paste + கிளாம்பு (Full Elevation)',
    paste_amount: 7500,
    cnc_amount: 6000,
    grill_kg: 110,
    extra_items: [
      { id: 'ex_y', name: "Yali Design (3½')", qty: 2, rate: 50000 },
      { id: 'ex_p7', name: "Pillar Design (7' Heavy)", qty: 2, rate: 65000 },
    ],
    size_rows: [
      { id: 'l1', label: 'Main Heavy Beam (12×5)', width_in: 12, thick_in: 5, length_ft: 78.5, qty: 1, is_joint: false },
      { id: 'l2', label: 'Side Strip (13×2)', width_in: 13, thick_in: 2, length_ft: 10, qty: 2, is_joint: false },
      { id: 'l3', label: 'Top Header (30×2)', width_in: 30, thick_in: 2, length_ft: 16, qty: 1, is_joint: false },
      { id: 'l4', label: 'Window Frame A (4×2.5)', width_in: 4, thick_in: 2.5, length_ft: 42, qty: 1, is_joint: false },
      { id: 'l5', label: 'Window Frame B (4×2.5)', width_in: 4, thick_in: 2.5, length_ft: 68, qty: 1, is_joint: false },
      { id: 'l6', label: 'Cornice Plank (12×1.5)', width_in: 12, thick_in: 1.5, length_ft: 14, qty: 1, is_joint: false },
      { id: 'l7', label: 'Joint Board 1 (33×2)', width_in: 33, thick_in: 2, length_ft: 2.5, qty: 1, is_joint: true },
      { id: 'l8', label: 'Joint Board 2 (63×2)', width_in: 63, thick_in: 2, length_ft: 4.5, qty: 1, is_joint: true },
      { id: 'l9', label: 'Heavy Shutter (38×4)', width_in: 38, thick_in: 4, length_ft: 16, qty: 1, is_joint: false },
      { id: 'l10', label: 'Side Frame (6×2.5)', width_in: 6, thick_in: 2.5, length_ft: 9, qty: 4, is_joint: false },
      { id: 'l11', label: 'Wide Plank (36×2)', width_in: 36, thick_in: 2, length_ft: 16, qty: 1, is_joint: false },
      { id: 'l12', label: 'Support Plank (8×2.5)', width_in: 8, thick_in: 2.5, length_ft: 3, qty: 4, is_joint: false },
      { id: 'l13', label: 'Cladding Plank (10×2.5)', width_in: 10, thick_in: 2.5, length_ft: 8.5, qty: 6, is_joint: false },
    ],
  },
  {
    id: 'tpl_std_door',
    name: 'Standard Main Door (Frame + Shutter)',
    description: 'Basic 2-row main entrance door template (Nilai Frame + Door Shutter)',
    plank_tier: 'plank_heavy_rate',
    regular_rate_override: null,
    planing_enabled: true,
    planing_rate: 300,
    seasoning_enabled: true,
    seasoning_rate: 350,
    round_up_cft: false,
    compare_enabled: false,
    carving_id: 'carving_lakshmi',
    carving_label: 'Hand Carving — Centre Lakshmi',
    carving_amount: 35000,
    polish_id: 'polish_sealer_primer',
    polish_label: 'Sealer + Primer + Polish',
    polish_amount: 60000,
    labour_id: 'labour_door',
    labour_label: 'Door / Arch Labour',
    labour_amount: 50400,
    paste_id: 'paste_small',
    paste_label: 'Paste + கிளாம்பு (Standard Door)',
    paste_amount: 3500,
    cnc_amount: 0,
    grill_kg: 0,
    extra_items: [],
    size_rows: [
      { id: 's1', label: 'Main Frame (5×3)', width_in: 5, thick_in: 3, length_ft: 17.5, qty: 1, is_joint: false },
      { id: 's2', label: 'Door Shutter (42×1.75)', width_in: 42, thick_in: 1.75, length_ft: 7, qty: 1, is_joint: false },
    ],
  },
];

export const DEFAULT_PRICING_SETTINGS = {
  wood_rates: [
    {
      id: 'nilambur_teak',
      name: 'நிலம்பூர் தேக்கு (Nilambur Teak)',
      regular_rate: 7000,
      plank_std_rate: 9000,
      plank_heavy_rate: 10000,
      plank_jumbo_rate: 12000,
    },
    {
      id: 'mini_burma_teak',
      name: 'மினி பர்மா தேக்கு (Mini Burma Teak)',
      regular_rate: 5000,
      plank_std_rate: 7500,
      plank_heavy_rate: 8500,
      plank_jumbo_rate: 9500,
    },
    {
      id: 'burma_teak',
      name: 'Burma Teak (A-Grade)',
      regular_rate: 9500,
      plank_std_rate: 13000,
      plank_heavy_rate: 14000,
      plank_jumbo_rate: 15000,
    },
    {
      id: 'ghana_teak',
      name: 'Ghana Teak',
      regular_rate: 5500,
      plank_std_rate: 8000,
      plank_heavy_rate: 9000,
      plank_jumbo_rate: 10500,
    },
  ],
  charge_items: [
    { id: 'carving_lakshmi', group: 'Carving', name: 'Hand Carving — Centre Lakshmi', unit: 'Fixed', price: 35000 },
    { id: 'carving_arch', group: 'Carving', name: 'Hand Carving — Full Arch / Deity', unit: 'Fixed', price: 150000 },
    { id: 'carving_karaikudi', group: 'Carving', name: 'Hand Carving — Heavy Carved Arch', unit: 'Fixed', price: 170000 },
    { id: 'carving_mandapa', group: 'Carving', name: 'Hand Carving — Mandapa Full Frame', unit: 'Fixed', price: 375000 },
    { id: 'carving_cnc', group: 'Carving', name: 'CNC Design Door', unit: 'Fixed', price: 6000 },
    { id: 'polish_primer_sealer_lab', group: 'Polish', name: 'Primer + Sealer + Polish + Labour', unit: 'Fixed', price: 50000 },
    { id: 'polish_sealer_primer', group: 'Polish', name: 'Sealer + Primer + Polish', unit: 'Fixed', price: 60000 },
    { id: 'polish_matt', group: 'Polish', name: 'Matt Polish / Sealer (Door + நிலை)', unit: 'Fixed', price: 150000 },
    { id: 'pillar_std', group: 'Pillars', name: 'Pillar Design (Standard)', unit: 'Per Nos', price: 50000 },
    { id: 'pillar_heavy', group: 'Pillars', name: "Pillar Design (7' Heavy)", unit: 'Per Nos', price: 65000 },
    { id: 'gajamugam', group: 'Pillars', name: 'கஜமுகம் (Gajamugam)', unit: 'Per Nos', price: 20000 },
    { id: 'yali_35', group: 'Pillars', name: "Yali Design (3½')", unit: 'Per Nos', price: 50000 },
    { id: 'labour_door', group: 'Labour', name: 'Door / Arch Labour', unit: 'Fixed', price: 50400 },
    { id: 'labour_mandapa', group: 'Labour', name: 'Mandapa Main Entrance Labour', unit: 'Fixed', price: 60000 },
    { id: 'labour_heavy', group: 'Labour', name: 'Heavy Carved Door Labour', unit: 'Fixed', price: 67200 },
    { id: 'labour_elevation', group: 'Labour', name: "Full 14' Elevation Labour", unit: 'Fixed', price: 280000 },
    { id: 'paste_small', group: 'Labour', name: 'Paste + கிளாம்பு (Standard Door)', unit: 'Fixed', price: 3500 },
    { id: 'paste_mandapa', group: 'Labour', name: 'Paste + கிளாம்பு (Mandapa)', unit: 'Fixed', price: 6500 },
    { id: 'paste_elevation', group: 'Labour', name: 'Paste + கிளாம்பு (Full Elevation)', unit: 'Fixed', price: 7500 },
  ],
  cutlist_templates: DEFAULT_CUTLIST_TEMPLATES,
  plank_width_threshold: 6,
  planing_rate_per_cft: 300,
  seasoning_rate_per_cft: 350,
  gst_percent: 18,
  gst_wood_only: true,
  round_up_cft: false,
  enable_wood_compare: true,
  ms_grill_rate_per_kg: 130,
  extra_charges_note: 'Extra: Delivery, Door Hardwares, Locks, Handles, Glass & Site Fitting charges separate.',
  terms_text: [
    '1. டெலிவரி கட்டணம் தனி (Delivery charges extra).',
    '2. டோர் ஹார்ட்வேர்ஸ், லாக் கைப்பிடி, க்ளாஸ் etc தனி.',
    '3. டோர் பிட்டிங் & சைட் ஒர்க் கட்டணம் தனி.',
    '4. ஸ்பெஷல் கிரில் மாடல் ஆக இருந்தால் தனி ரேட் வரும்.',
    '5. உங்களுக்கான பிரத்யேகமான அளவில் பொருட்களை டிசைன் செய்ய வேண்டி இருப்பதால் ரிட்டர்ன் கிடையாது.',
    '6. டோர் மாடல் & டிசைன் அளவு கன்பார்ம் செய்த தேதியில் இருந்து ஒரு வாரத்தில் டெலிவரி செய்யப்படும்.',
    '7. டோர் மாடல் & டிசைன் அளவு கன்பார்ம் செய்த பிறகு திரும்ப டிசைன் & மாடல் மாற்ற ஏற்றுக்கொள்ளப்பட மாட்டாது.',
    '8. பிட்டிங் கார்பென்டர் தேவைப்பட்டால் 6 நாட்களுக்கு முன் அவர்களை புக் செய்யவேண்டும்.',
    '9. அளவு எடுக்கும் இடத்தில் ஆர்டர் கொடுப்பவர் உடன் இருக்க வேண்டும்.',
  ].join('\n'),
};

export const PLANK_TIERS = [
  { key: 'plank_std_rate', label: 'பலகை Standard' },
  { key: 'plank_heavy_rate', label: 'பலகை Heavy / Mandapa' },
  { key: 'plank_jumbo_rate', label: 'பலகை Jumbo / Elevation' },
];

export function formatINR(value) {
  const num = Math.round(Number(value) || 0);
  return `₹${num.toLocaleString('en-IN')}`;
}

export function parseFrameSection(sectionStr) {
  const nums = String(sectionStr || '').match(/\d+(?:\.\d+)?/g);
  if (nums && nums.length >= 2) {
    return { width: Number(nums[0]) || 5, thick: Number(nums[1]) || 3 };
  }
  return { width: 5, thick: 3 };
}

export function parseDoorThickness(thickStr) {
  const match = String(thickStr || '').match(/\d+(?:\.\d+)?/);
  const val = match ? Number(match[0]) : 1.75;
  return val > 0 && val <= 10 ? val : 1.75;
}

export function matchWoodRate(woodName, woodRates = []) {
  const list = Array.isArray(woodRates) && woodRates.length > 0 ? woodRates : DEFAULT_PRICING_SETTINGS.wood_rates;
  const q = String(woodName || '').trim().toLowerCase();
  if (!q) return list[0];

  const exact = list.find((w) => String(w.name || '').trim().toLowerCase() === q);
  if (exact) return exact;

  if (q.includes('mini')) {
    const mini = list.find((w) => String(w.name || '').toLowerCase().includes('mini'));
    if (mini) return mini;
  }
  if (q.includes('nilambur')) {
    const nil = list.find((w) => String(w.name || '').toLowerCase().includes('nilambur'));
    if (nil) return nil;
  }
  if (q.includes('burma') && !q.includes('mini')) {
    const burma = list.find((w) => {
      const n = String(w.name || '').toLowerCase();
      return n.includes('burma') && !n.includes('mini');
    });
    if (burma) return burma;
  }

  const partial = list.find((w) => {
    const n = String(w.name || '').toLowerCase();
    return n.includes(q) || q.includes(n);
  });
  return partial || list[0];
}

export function buildDefaultSizeRowsFromOrder(order) {
  const jobs = Array.isArray(order?.jobs) && order.jobs.length > 0 ? order.jobs : [order];
  const rows = [];
  jobs.forEach((job, idx) => {
    const prefix = jobs.length > 1 ? `Job #${idx + 1} (${job?.woodwork_category || 'Item'}) ` : '';
    const wIn = Math.max(1, Number(job?.width_inches) || 42);
    const hIn = Math.max(1, Number(job?.height_inches) || 84);
    const qty = Math.max(1, Number(job?.quantity) || 1);
    const wFt = wIn / 12;
    const hFt = hIn / 12;
    const frame = parseFrameSection(job?.frame_section);
    const doorThick = parseDoorThickness(job?.door_thickness);
    const frameLenFt = Number(((2 * hFt) + wFt).toFixed(2));
    const shutterLenFt = Number(hFt.toFixed(2));

    rows.push({
      id: `auto_frame_${idx + 1}`,
      label: `${prefix}Frame (Nilai)`,
      width_in: frame.width,
      thick_in: frame.thick,
      length_ft: frameLenFt,
      qty,
      is_joint: false,
      is_auto: true,
    });
    rows.push({
      id: `auto_shutter_${idx + 1}`,
      label: `${prefix}Shutter (${wIn}"×${hIn}")`,
      width_in: wIn,
      thick_in: doorThick,
      length_ft: shutterLenFt,
      qty,
      is_joint: false,
      is_auto: true,
    });
  });
  return rows;
}

export function calculateRowCft(row) {
  if (row?.cft_override !== undefined && row?.cft_override !== '' && row?.cft_override !== null) {
    return Math.round(Math.max(0, Number(row.cft_override) || 0) * 100) / 100;
  }
  const w = Math.max(0, Number(row?.width_in) || 0);
  const t = Math.max(0, Number(row?.thick_in) || 0);
  const len = Math.max(0, Number(row?.length_ft) || 0);
  const qty = Math.max(1, Number(row?.qty) || 1);
  const cft = (w * t * len * qty) / 144;
  return Math.round(cft * 100) / 100;
}

export function isPlankRow(row, threshold = 6) {
  if (row?.is_joint) return true;
  return (Number(row?.width_in) || 0) > (Number(threshold) || 6);
}

export function summarizeTemplateCft(template, threshold = 6) {
  let reg = 0;
  let plank = 0;
  for (const r of template?.size_rows || []) {
    const cft = calculateRowCft(r);
    if (isPlankRow(r, threshold)) plank += cft;
    else reg += cft;
  }
  reg = Math.round(reg * 100) / 100;
  plank = Math.round(plank * 100) / 100;
  return {
    regular_cft: reg,
    plank_cft: plank,
    total_cft: Math.round((reg + plank) * 100) / 100,
  };
}

export function applyCutlistTemplateToState(prevState, template, settingsInput) {
  if (!template) return prevState;
  const settings = { ...DEFAULT_PRICING_SETTINGS, ...(settingsInput || {}) };
  const woods = settings.wood_rates?.length ? settings.wood_rates : DEFAULT_PRICING_SETTINGS.wood_rates;
  const tier = template.plank_tier || prevState.plank_tier || 'plank_heavy_rate';
  const w1 = matchWoodRate(prevState.wood_species, woods);
  const w2 = matchWoodRate(prevState.compare_wood_species, woods);

  const regRate =
    template.regular_rate_override !== undefined &&
    template.regular_rate_override !== null &&
    template.regular_rate_override !== ''
      ? Number(template.regular_rate_override)
      : Number(w1.regular_rate) || 0;

  return {
    ...prevState,
    plank_tier: tier,
    primary_regular_rate: regRate,
    primary_plank_rate: Number(w1[tier] ?? w1.plank_heavy_rate) || 0,
    compare_enabled: template.compare_enabled !== undefined ? Boolean(template.compare_enabled) : prevState.compare_enabled,
    compare_regular_rate: Number(w2.regular_rate) || 0,
    compare_plank_rate: Number(w2[tier] ?? w2.plank_heavy_rate) || 0,
    size_rows: (template.size_rows || []).map((r, i) => ({
      id: `tpl_${Date.now()}_${i}`,
      label: String(r.label || 'Timber Piece'),
      width_in: Number(r.width_in) || 0,
      thick_in: Number(r.thick_in) || 0,
      length_ft: Number(r.length_ft) || 0,
      qty: Math.max(1, Number(r.qty) || 1),
      is_joint: Boolean(r.is_joint),
      is_auto: false,
    })),
    carving_id: template.carving_id ?? '',
    carving_label: template.carving_label ?? 'Hand Carving',
    carving_amount: Number(template.carving_amount) || 0,
    polish_id: template.polish_id ?? '',
    polish_label: template.polish_label ?? 'Polish',
    polish_amount: Number(template.polish_amount) || 0,
    labour_id: template.labour_id ?? '',
    labour_label: template.labour_label ?? 'Labour Charge',
    labour_amount: Number(template.labour_amount) || 0,
    paste_id: template.paste_id ?? '',
    paste_label: template.paste_label ?? 'Paste + கிளாம்பு (Clamp)',
    paste_amount: Number(template.paste_amount) || 0,
    planing_enabled: template.planing_enabled !== undefined ? Boolean(template.planing_enabled) : true,
    planing_rate: Number(template.planing_rate ?? settings.planing_rate_per_cft) || 0,
    seasoning_enabled: template.seasoning_enabled !== undefined ? Boolean(template.seasoning_enabled) : true,
    seasoning_rate: Number(template.seasoning_rate ?? settings.seasoning_rate_per_cft) || 0,
    round_up_cft: Boolean(template.round_up_cft),
    cnc_amount: Number(template.cnc_amount) || 0,
    grill_kg: Number(template.grill_kg) || 0,
    extra_items: (template.extra_items || []).map((ex, i) => ({
      id: `tplex_${Date.now()}_${i}`,
      name: String(ex.name || 'Add-on'),
      qty: Number(ex.qty) || 1,
      rate: Number(ex.rate) || 0,
    })),
    final_agreed_price: '',
  };
}

export function buildInitialOrderPricingState(order, settingsInput, savedEstimate) {
  const settings = { ...DEFAULT_PRICING_SETTINGS, ...(settingsInput || {}) };
  const woods = settings.wood_rates?.length ? settings.wood_rates : DEFAULT_PRICING_SETTINGS.wood_rates;
  const charges = settings.charge_items || [];

  const carvingItems = charges.filter((c) => c.group === 'Carving' && !c.name.toLowerCase().includes('cnc'));
  const polishItems = charges.filter((c) => c.group === 'Polish');
  const labourItems = charges.filter((c) => c.group === 'Labour' && !c.name.toLowerCase().includes('paste'));
  const pasteItems = charges.filter((c) => c.group === 'Labour' && c.name.toLowerCase().includes('paste'));

  const primaryWoodObj = matchWoodRate(savedEstimate?.wood_species || order?.wood_species, woods);
  const fallbackCompareObj = woods.find((w) => w.name !== primaryWoodObj.name) || primaryWoodObj;

  if (savedEstimate && Array.isArray(savedEstimate.size_rows) && savedEstimate.size_rows.length > 0) {
    const a = savedEstimate.addons || {};
    const tier = savedEstimate.plank_tier || 'plank_heavy_rate';
    const cmpWoodObj = matchWoodRate(savedEstimate.compare_wood_species || fallbackCompareObj.name, woods);

    return {
      wood_species: primaryWoodObj.name,
      plank_tier: tier,
      primary_regular_rate:
        a.primary_regular_rate !== undefined && a.primary_regular_rate !== ''
          ? Number(a.primary_regular_rate)
          : Number(primaryWoodObj.regular_rate) || 0,
      primary_plank_rate:
        a.primary_plank_rate !== undefined && a.primary_plank_rate !== ''
          ? Number(a.primary_plank_rate)
          : Number(primaryWoodObj[tier] ?? primaryWoodObj.plank_heavy_rate) || 0,
      compare_enabled: Boolean(savedEstimate.compare_enabled),
      compare_wood_species: cmpWoodObj.name,
      compare_regular_rate:
        a.compare_regular_rate !== undefined && a.compare_regular_rate !== ''
          ? Number(a.compare_regular_rate)
          : Number(cmpWoodObj.regular_rate) || 0,
      compare_plank_rate:
        a.compare_plank_rate !== undefined && a.compare_plank_rate !== ''
          ? Number(a.compare_plank_rate)
          : Number(cmpWoodObj[tier] ?? cmpWoodObj.plank_heavy_rate) || 0,
      size_rows: savedEstimate.size_rows.map((r, idx) => ({
        id: r.id || `row_${idx + 1}`,
        label: String(r.label || 'Timber Piece'),
        width_in: Number(r.width_in) || 0,
        thick_in: Number(r.thick_in) || 0,
        length_ft: Number(r.length_ft) || 0,
        qty: Math.max(1, Number(r.qty) || 1),
        is_joint: Boolean(r.is_joint),
        is_auto: Boolean(r.is_auto),
        ...(r.cft_override !== undefined && r.cft_override !== null && r.cft_override !== ''
          ? { cft_override: Number(r.cft_override) }
          : {}),
      })),
      carving_id: a.carving_id ?? '',
      carving_label: a.carving_label ?? 'Hand Carving',
      carving_amount: Number(a.carving_amount) || 0,
      polish_id: a.polish_id ?? '',
      polish_label: a.polish_label ?? 'Polish',
      polish_amount: Number(a.polish_amount) || 0,
      labour_id: a.labour_id ?? '',
      labour_label: a.labour_label ?? 'Labour Charge',
      labour_amount: Number(a.labour_amount) || 0,
      paste_id: a.paste_id ?? '',
      paste_label: a.paste_label ?? 'Paste + கிளாம்பு (Clamp)',
      paste_amount: Number(a.paste_amount) || 0,
      planing_enabled: a.planing_enabled !== undefined ? Boolean(a.planing_enabled) : true,
      planing_rate: a.planing_rate !== undefined ? Number(a.planing_rate) : Number(settings.planing_rate_per_cft) || 300,
      seasoning_enabled: a.seasoning_enabled !== undefined ? Boolean(a.seasoning_enabled) : true,
      seasoning_rate: a.seasoning_rate !== undefined ? Number(a.seasoning_rate) : Number(settings.seasoning_rate_per_cft) || 350,
      round_up_cft: a.round_up_cft !== undefined ? Boolean(a.round_up_cft) : Boolean(settings.round_up_cft),
      gst_percent: a.gst_percent !== undefined ? Number(a.gst_percent) : Number(settings.gst_percent) || 18,
      gst_wood_only: a.gst_wood_only !== undefined ? Boolean(a.gst_wood_only) : Boolean(settings.gst_wood_only),
      cnc_amount: Number(a.cnc_amount) || 0,
      grill_kg: Number(a.grill_kg) || 0,
      grill_rate: a.grill_rate !== undefined ? Number(a.grill_rate) : Number(settings.ms_grill_rate_per_kg) || 130,
      extra_items: Array.isArray(a.extra_items) ? a.extra_items : [],
      final_agreed_price:
        savedEstimate.final_agreed_price !== undefined && savedEstimate.final_agreed_price !== null
          ? String(Math.round(Number(savedEstimate.final_agreed_price)))
          : '',
      advance_amount: String(Math.round(Number(savedEstimate.advance_amount ?? order?.advance_amount ?? 0))),
      notes: savedEstimate.notes || '',
    };
  }

  const defCarving = carvingItems[0] || { id: '', name: 'Hand Carving', price: 35000 };
  const polishHint = String(order?.polish_shade || '').toLowerCase();
  const defPolish =
    polishItems.find((p) => polishHint.includes('matte') && p.name.toLowerCase().includes('matt')) ||
    polishItems[1] ||
    polishItems[0] || { id: '', name: 'Sealer + Primer + Polish', price: 60000 };
  const defLabour = labourItems[0] || { id: '', name: 'Door / Arch Labour', price: 50400 };
  const defPaste = pasteItems[0] || { id: '', name: 'Paste + கிளாம்பு (Standard Door)', price: 3500 };

  return {
    wood_species: primaryWoodObj.name,
    plank_tier: 'plank_heavy_rate',
    primary_regular_rate: Number(primaryWoodObj.regular_rate) || 0,
    primary_plank_rate: Number(primaryWoodObj.plank_heavy_rate) || 0,
    compare_enabled: Boolean(settings.enable_wood_compare) && woods.length > 1,
    compare_wood_species: fallbackCompareObj.name,
    compare_regular_rate: Number(fallbackCompareObj.regular_rate) || 0,
    compare_plank_rate: Number(fallbackCompareObj.plank_heavy_rate) || 0,
    size_rows: buildDefaultSizeRowsFromOrder(order),
    carving_id: defCarving.id || '',
    carving_label: defCarving.name || 'Hand Carving',
    carving_amount: Number(defCarving.price) || 0,
    polish_id: defPolish.id || '',
    polish_label: defPolish.name || 'Polish',
    polish_amount: Number(defPolish.price) || 0,
    labour_id: defLabour.id || '',
    labour_label: defLabour.name || 'Labour Charge',
    labour_amount: Number(defLabour.price) || 0,
    paste_id: defPaste.id || '',
    paste_label: defPaste.name || 'Paste + கிளாம்பு (Clamp)',
    paste_amount: Number(defPaste.price) || 0,
    planing_enabled: true,
    planing_rate: Number(settings.planing_rate_per_cft) || 300,
    seasoning_enabled: true,
    seasoning_rate: Number(settings.seasoning_rate_per_cft) || 350,
    round_up_cft: Boolean(settings.round_up_cft),
    gst_percent: Number(settings.gst_percent) || 18,
    gst_wood_only: settings.gst_wood_only !== undefined ? Boolean(settings.gst_wood_only) : true,
    cnc_amount: 0,
    grill_kg: 0,
    grill_rate: Number(settings.ms_grill_rate_per_kg) || 130,
    extra_items: [],
    final_agreed_price: Number(order?.total_cost) > 0 ? String(Math.round(Number(order.total_cost))) : '',
    advance_amount: String(Math.round(Number(order?.advance_amount) || 0)),
    notes: '',
  };
}

export function computeOrderPricing(state, settingsInput) {
  const settings = { ...DEFAULT_PRICING_SETTINGS, ...(settingsInput || {}) };
  const threshold = Number(settings.plank_width_threshold) || 6;
  const woods = settings.wood_rates?.length ? settings.wood_rates : DEFAULT_PRICING_SETTINGS.wood_rates;

  let regularCft = 0;
  let plankCft = 0;
  const rowsWithCft = (state.size_rows || []).map((row) => {
    const cft = calculateRowCft(row);
    const isPlank = isPlankRow(row, threshold);
    if (isPlank) plankCft += cft;
    else regularCft += cft;
    return { ...row, cft, is_plank: isPlank };
  });

  regularCft = Math.round(regularCft * 100) / 100;
  plankCft = Math.round(plankCft * 100) / 100;
  const totalCft = Math.round((regularCft + plankCft) * 100) / 100;
  const procCft = state.round_up_cft ? Math.ceil(totalCft) : totalCft;

  const planingAmount = state.planing_enabled ? Math.round(procCft * (Number(state.planing_rate) || 0)) : 0;
  const seasoningAmount = state.seasoning_enabled ? Math.round(procCft * (Number(state.seasoning_rate) || 0)) : 0;
  const processingTotal = planingAmount + seasoningAmount;

  const carvingAmount = Math.max(0, Number(state.carving_amount) || 0);
  const polishAmount = Math.max(0, Number(state.polish_amount) || 0);
  const labourAmount = Math.max(0, Number(state.labour_amount) || 0);
  const pasteAmount = Math.max(0, Number(state.paste_amount) || 0);
  const cncAmount = Math.max(0, Number(state.cnc_amount) || 0);
  const grillAmount = Math.round(Math.max(0, Number(state.grill_kg) || 0) * Math.max(0, Number(state.grill_rate) || 0));

  const extraLines = (state.extra_items || [])
    .map((item) => {
      const qty = Math.max(0, Number(item.qty) || 0);
      const rate = Math.max(0, Number(item.rate) || 0);
      const amount = Math.round(qty * rate);
      return { ...item, qty, rate, amount };
    })
    .filter((item) => item.amount > 0);

  const extraItemsTotal = extraLines.reduce((acc, i) => acc + i.amount, 0);
  const workAndAddonsTotal =
    labourAmount + carvingAmount + polishAmount + pasteAmount + cncAmount + grillAmount + extraItemsTotal;
  const sharedNonWoodTotal = processingTotal + workAndAddonsTotal;

  const gstPct = Math.max(0, Number(state.gst_percent) || 0);
  const gstWoodOnly = Boolean(state.gst_wood_only);
  const tierKey = state.plank_tier || 'plank_heavy_rate';

  function computeForWood(woodName, regOverride, plankOverride) {
    const woodObj = matchWoodRate(woodName, woods);
    const regularRate =
      regOverride !== undefined && regOverride !== '' && regOverride !== null
        ? Math.max(0, Number(regOverride) || 0)
        : Number(woodObj.regular_rate) || 0;
    const plankRate =
      plankOverride !== undefined && plankOverride !== '' && plankOverride !== null
        ? Math.max(0, Number(plankOverride) || 0)
        : Number(woodObj[tierKey]) || Number(woodObj.plank_heavy_rate) || 0;

    const regularAmount = Math.round(regularCft * regularRate);
    const plankAmount = Math.round(plankCft * plankRate);
    const woodBase = regularAmount + plankAmount;
    const gstBase = gstWoodOnly ? woodBase : woodBase + sharedNonWoodTotal;
    const gstAmount = Math.round(gstBase * (gstPct / 100));
    const woodSubtotal = woodBase + (gstWoodOnly ? gstAmount : 0);
    const estimatedTotal = woodBase + sharedNonWoodTotal + gstAmount;
    return {
      wood_name: woodObj.name,
      regular_rate: regularRate,
      plank_rate: plankRate,
      regular_amount: regularAmount,
      plank_amount: plankAmount,
      wood_base: woodBase,
      gst_amount: gstAmount,
      wood_subtotal: woodSubtotal,
      estimated_total: estimatedTotal,
    };
  }

  const primary = computeForWood(state.wood_species, state.primary_regular_rate, state.primary_plank_rate);
  const compare = state.compare_enabled
    ? computeForWood(state.compare_wood_species, state.compare_regular_rate, state.compare_plank_rate)
    : null;

  const agreedNum =
    state.final_agreed_price !== '' && state.final_agreed_price !== null && state.final_agreed_price !== undefined
      ? Math.max(0, Number(state.final_agreed_price) || 0)
      : primary.estimated_total;
  const advanceNum = Math.max(0, Number(state.advance_amount) || 0);
  const balanceNum = Math.max(0, agreedNum - advanceNum);

  return {
    rows: rowsWithCft,
    regular_cft: regularCft,
    plank_cft: plankCft,
    total_cft: totalCft,
    processing_cft: procCft,
    planing_amount: planingAmount,
    seasoning_amount: seasoningAmount,
    processing_total: processingTotal,
    carving_amount: carvingAmount,
    polish_amount: polishAmount,
    labour_amount: labourAmount,
    paste_amount: pasteAmount,
    cnc_amount: cncAmount,
    grill_amount: grillAmount,
    extra_lines: extraLines,
    extra_items_total: extraItemsTotal,
    work_addons_total: workAndAddonsTotal,
    shared_non_wood_total: sharedNonWoodTotal,
    gst_percent: gstPct,
    gst_wood_only: gstWoodOnly,
    primary,
    compare,
    final_agreed_price: agreedNum,
    advance_amount: advanceNum,
    balance_amount: balanceNum,
  };
}

function escapeHtml(str) {
  return String(str ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

export function openPrintableQuotationPdf({ order, state, calc, settings }) {
  const win = window.open('', '_blank', 'width=960,height=820');
  if (!win) {
    alert('Please allow pop-ups in your browser to download/print the quotation PDF.');
    return;
  }

  const cmp = calc.compare;
  const todayStr = new Date().toLocaleDateString('en-IN', { day: '2-digit', month: '2-digit', year: 'numeric' });
  const termsHtml = String(settings?.terms_text || DEFAULT_PRICING_SETTINGS.terms_text)
    .split('\n')
    .map((l) => l.trim())
    .filter(Boolean)
    .map((l) => `<li>${escapeHtml(l)}</li>`)
    .join('');

  const sizeRowsHtml = calc.rows
    .map(
      (r) => `
      <tr>
        <td>${escapeHtml(r.label)}${r.is_joint ? ' <em>(Joint)</em>' : ''}</td>
        <td style="text-align:center">${r.width_in}&quot; × ${r.thick_in}&quot;</td>
        <td style="text-align:center">${r.length_ft}' × ${r.qty}</td>
        <td style="text-align:right;font-family:monospace;font-weight:700">${r.cft.toFixed(2)}</td>
        <td style="text-align:center">${r.is_plank ? 'பலகை (Plank)' : 'Regular'}</td>
      </tr>`
    )
    .join('');

  const workRows = [
    calc.labour_amount > 0 ? [state.labour_label || 'Labour Charge', calc.labour_amount] : null,
    calc.carving_amount > 0 ? [state.carving_label || 'Hand Carving', calc.carving_amount] : null,
    calc.polish_amount > 0 ? [state.polish_label || 'Polish', calc.polish_amount] : null,
    calc.cnc_amount > 0 ? ['CNC Design Door', calc.cnc_amount] : null,
    ...calc.extra_lines.map((ex) => [`${ex.name} (${ex.qty} × ${formatINR(ex.rate)})`, ex.amount]),
    calc.planing_amount > 0 ? [`Planing Charge (${calc.processing_cft} CFT × ${formatINR(state.planing_rate)})`, calc.planing_amount] : null,
    calc.seasoning_amount > 0 ? [`Seasoning Process (${calc.processing_cft} CFT × ${formatINR(state.seasoning_rate)})`, calc.seasoning_amount] : null,
    calc.paste_amount > 0 ? [state.paste_label || 'Paste + கிளாம்பு (Clamp)', calc.paste_amount] : null,
    calc.grill_amount > 0 ? [`MS 16mm Grill (${state.grill_kg} kg × ${formatINR(state.grill_rate)})`, calc.grill_amount] : null,
  ].filter(Boolean);

  const workRowsHtml = workRows
    .map(
      ([label, amt], idx) => `
      <tr>
        <td>${escapeHtml(label)}</td>
        <td class="num">${formatINR(amt)}</td>
        ${
          cmp
            ? idx === 0
              ? `<td class="num" rowspan="${workRows.length}" style="vertical-align:middle;border-left:1px solid #dfd5c8;background:#faf7f2;font-weight:800">${formatINR(calc.shared_non_wood_total)}<div style="font-size:10px;font-weight:500;color:#6f6256">(Shared Work)</div></td>`
              : ''
            : ''
        }
      </tr>`
    )
    .join('');

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<title>Estimate — ${escapeHtml(order?.job_id || 'Quotation')}</title>
<style>
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body { font-family: 'Segoe UI', 'Nirmala UI', sans-serif; color: #261b12; padding: 24px; background: #fff; font-size: 12.5px; }
  .header { display: flex; justify-content: space-between; align-items: flex-start; border-bottom: 2.5px solid #3b210e; padding-bottom: 12px; margin-bottom: 14px; }
  .header h1 { font-size: 20px; color: #3b210e; letter-spacing: 0.4px; }
  .header .sub { font-size: 11px; color: #5f5246; line-height: 1.45; margin-top: 3px; }
  .brand-right { text-align: right; }
  .brand-right h2 { font-size: 18px; color: #6b3e1d; }
  .meta-bar { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; background: #f8f5f0; border: 1px solid #e3d9cc; border-radius: 8px; padding: 10px 12px; margin-bottom: 14px; }
  .meta-bar div b { display: block; font-size: 10px; text-transform: uppercase; color: #7a6a5b; }
  h3 { font-size: 13.5px; color: #3b210e; margin: 12px 0 6px; border-left: 4px solid #c99a2e; padding-left: 8px; }
  table { width: 100%; border-collapse: collapse; margin-bottom: 10px; }
  th, td { border: 1px solid #e2d8cb; padding: 6px 8px; }
  th { background: #f5f0e8; color: #3b210e; font-size: 11px; text-transform: uppercase; text-align: left; }
  .num { text-align: right; font-family: 'Consolas', monospace; font-weight: 700; }
  .sub-row td { background: #faf5ec; font-weight: 800; }
  .tot-row td { background: #3b210e; color: #fff; font-weight: 800; font-size: 14px; padding: 9px 8px; }
  .pay-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 10px; margin: 12px 0; }
  .pay-card { border: 1px solid #d9cec0; border-radius: 8px; padding: 8px 12px; background: #fcfaf7; }
  .pay-card small { display: block; font-size: 10px; text-transform: uppercase; color: #7a6a5b; }
  .pay-card strong { font-size: 15px; font-family: 'Consolas', monospace; color: #3b210e; }
  .extra-note { background: #fef7e8; border: 1px solid #ebd29b; padding: 8px 10px; border-radius: 6px; font-weight: 600; color: #6e4506; margin-bottom: 10px; }
  .terms { border: 1px solid #e2d8cb; border-radius: 8px; padding: 10px 14px; font-size: 11px; color: #4e4135; }
  .terms ul { list-style: none; columns: 2; column-gap: 18px; }
  .terms li { margin-bottom: 4px; break-inside: avoid; }
  @media print { body { padding: 10px; } .no-print { display: none; } }
</style>
</head>
<body>
  <div class="no-print" style="margin-bottom:14px;display:flex;justify-content:flex-end;gap:8px;">
    <button onclick="window.print()" style="background:#3b210e;color:#fff;border:none;padding:8px 16px;border-radius:7px;font-weight:700;cursor:pointer;">🖨️ Print / Save PDF</button>
    <button onclick="window.close()" style="background:#eee;color:#333;border:none;padding:8px 14px;border-radius:7px;font-weight:600;cursor:pointer;">Close</button>
  </div>

  <div class="header">
    <div>
      <h1>VKGS TRADERS</h1>
      <div class="sub">
        Door No. 625/1, Aranthangi Main Road, Kondikulam, Pattukkottai – 614 602<br/>
        Phone: 95853 62526, 96266 32526
      </div>
    </div>
    <div class="brand-right">
      <h2>SURESH TIMBERS</h2>
      <div class="sub">(Since 1983) • ESTIMATE / QUOTATION<br/>Date: <b>${escapeHtml(todayStr)}</b></div>
    </div>
  </div>

  <div class="meta-bar">
    <div><b>Order / Job ID</b>${escapeHtml(order?.job_id || '—')}</div>
    <div><b>Customer</b>${escapeHtml(order?.customer_name || '—')} (${escapeHtml(order?.customer_mobile || '—')})</div>
    <div><b>Door Specs</b>${escapeHtml(order?.width_inches)}&quot; × ${escapeHtml(order?.height_inches)}&quot; • ${escapeHtml(order?.leaf_type || '')} (Qty ${escapeHtml(order?.quantity || 1)})</div>
    <div><b>Frame / Thick</b>${escapeHtml(order?.frame_section || '—')} / ${escapeHtml(order?.door_thickness || '—')}</div>
  </div>

  <h3>1. Timber Size & CFT Measurement Breakdown</h3>
  <table>
    <thead>
      <tr>
        <th>Timber Part / Section</th>
        <th style="text-align:center">Width × Thick</th>
        <th style="text-align:center">Length × Qty</th>
        <th style="text-align:right">CFT</th>
        <th style="text-align:center">Rate Tier</th>
      </tr>
    </thead>
    <tbody>
      ${sizeRowsHtml}
      <tr class="sub-row">
        <td colspan="3">Total Timber CFT — Regular: ${calc.regular_cft.toFixed(2)} CFT &nbsp;|&nbsp; பலகை (Plank): ${calc.plank_cft.toFixed(2)} CFT</td>
        <td class="num">${calc.total_cft.toFixed(2)}</td>
        <td style="text-align:center">Proc CFT: ${calc.processing_cft}</td>
      </tr>
    </tbody>
  </table>

  <h3>2. Price Estimate Breakdown</h3>
  <table>
    <thead>
      <tr>
        <th>Particulars</th>
        <th style="text-align:right">${escapeHtml(calc.primary.wood_name)}<br/><span style="font-size:10px;font-weight:500">Reg ${formatINR(calc.primary.regular_rate)} / பலகை ${formatINR(calc.primary.plank_rate)}</span></th>
        ${
          cmp
            ? `<th style="text-align:right">${escapeHtml(cmp.wood_name)}<br/><span style="font-size:10px;font-weight:500">Reg ${formatINR(cmp.regular_rate)} / பலகை ${formatINR(cmp.plank_rate)}</span></th>`
            : ''
        }
      </tr>
    </thead>
    <tbody>
      <tr>
        <td>Regular Wood (${calc.regular_cft.toFixed(2)} CFT)</td>
        <td class="num">${formatINR(calc.primary.regular_amount)}</td>
        ${cmp ? `<td class="num">${formatINR(cmp.regular_amount)}</td>` : ''}
      </tr>
      <tr>
        <td>பலகை / Plank (${calc.plank_cft.toFixed(2)} CFT)</td>
        <td class="num">${formatINR(calc.primary.plank_amount)}</td>
        ${cmp ? `<td class="num">${formatINR(cmp.plank_amount)}</td>` : ''}
      </tr>
      ${
        calc.gst_wood_only
          ? `<tr>
              <td>GST ${calc.gst_percent}% (Wood Only)</td>
              <td class="num">${formatINR(calc.primary.gst_amount)}</td>
              ${cmp ? `<td class="num">${formatINR(cmp.gst_amount)}</td>` : ''}
            </tr>`
          : ''
      }
      <tr class="sub-row">
        <td>Wood Subtotal ${calc.gst_wood_only ? '(With GST)' : ''}</td>
        <td class="num">${formatINR(calc.primary.wood_subtotal)}</td>
        ${cmp ? `<td class="num">${formatINR(cmp.wood_subtotal)}</td>` : ''}
      </tr>
      ${workRowsHtml}
      ${
        !calc.gst_wood_only
          ? `<tr>
              <td>GST ${calc.gst_percent}% (Full Total)</td>
              <td class="num">${formatINR(calc.primary.gst_amount)}</td>
              ${cmp ? `<td class="num">${formatINR(cmp.gst_amount)}</td>` : ''}
            </tr>`
          : ''
      }
      <tr class="tot-row">
        <td>ESTIMATED GRAND TOTAL</td>
        <td class="num">${formatINR(calc.primary.estimated_total)}</td>
        ${cmp ? `<td class="num">${formatINR(cmp.estimated_total)}</td>` : ''}
      </tr>
    </tbody>
  </table>

  <div class="pay-grid">
    <div class="pay-card"><small>Final Agreed Price</small><strong>${formatINR(calc.final_agreed_price)}</strong></div>
    <div class="pay-card"><small>Advance Paid</small><strong>${formatINR(calc.advance_amount)}</strong></div>
    <div class="pay-card" style="background:#eef8f2;border-color:#a5d6b8;"><small>Balance Due</small><strong style="color:#16623a">${formatINR(calc.balance_amount)}</strong></div>
  </div>

  ${state.notes ? `<div style="margin-bottom:8px;font-size:11.5px;"><b>Notes:</b> ${escapeHtml(state.notes)}</div>` : ''}
  <div class="extra-note">${escapeHtml(settings?.extra_charges_note || DEFAULT_PRICING_SETTINGS.extra_charges_note)}</div>
  <div class="terms">
    <div style="font-weight:700;margin-bottom:6px;color:#3b210e;">Terms & Conditions</div>
    <ul>${termsHtml}</ul>
  </div>
</body>
</html>`;

  win.document.open();
  win.document.write(html);
  win.document.close();
}
