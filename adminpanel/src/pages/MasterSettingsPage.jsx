import { useEffect, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { apiRequest } from '../api';

const MASTER_LIST_META = [
  { key: 'frame_sections', title: 'Frame Section', hint: 'e.g. 4 x 3 inch, 5 x 3.5 inch, 6 x 4 inch' },
  { key: 'door_thicknesses', title: 'Door Thickness', hint: 'e.g. 1.25 inch (32mm), 1.75 inch (45mm)' },
  { key: 'leaf_types', title: 'Leaf Type', hint: 'e.g. Single Leaf, Double Leaf' },
  { key: 'wood_species', title: 'Wood Species', hint: 'e.g. Burma Teak, Nilambur Teak, Ghana Teak' },
  { key: 'polish_shades', title: 'Color / Polish Shade', hint: 'e.g. Natural Teak Matte, Honey Gold Gloss' },
  { key: 'priorities', title: 'Order Priority', hint: 'e.g. Normal, High, Urgent' },
  { key: 'production_places', title: 'Production Place Options (Optional)', hint: 'Leave empty for free-text, or add bays/units and set Production Place field to Select Box' },
];

const FIELD_TYPES = [
  { value: 'text', label: 'Text Input' },
  { value: 'number', label: 'Number Input' },
  { value: 'textarea', label: 'Multi-line Text' },
  { value: 'select', label: 'Select Box (Dropdown)' },
  { value: 'date', label: 'Date Picker' },
];

const EMPTY_BRANCH_FORM = {
  name: '',
  branch_code: '',
  order_prefix: '',
  city: '',
  address: '',
  phone: '',
  manager_name: '',
  email: '',
  sort_order: '',
  is_active: true,
};

const EMPTY_CUSTOM_FIELD = {
  label: '',
  field_type: 'text',
  scope: 'job',
  optionsText: '',
  default_value: '',
  placeholder: '',
  is_required: false,
  is_active: true,
  show_in_workshop: true,
};

const FALLBACK_SELECT_MASTERS = {
  frame_sections: ['4 x 3 inch', '5 x 3 inch', '5 x 3.5 inch', '6 x 3.5 inch', '6 x 4 inch'],
  door_thicknesses: ['1.25 inch (32mm)', '1.5 inch (38mm)', '1.75 inch (45mm)', '2 inch (50mm)'],
  leaf_types: ['Single Leaf', 'Double Leaf'],
  wood_species: ['Burma Teak', 'Ghana Teak', 'Nilambur Teak', 'Indian Rosewood', 'Mahogany', 'Sal Wood', 'Vengai Wood'],
  polish_shades: ['Natural Teak Matte', 'Honey Gold Gloss', 'Dark Walnut Satin', 'Royal Rosewood Gloss', 'Antique Teak PU'],
  priorities: ['Normal', 'High', 'Urgent'],
  production_places: ['Main Workshop', 'Carving Bay', 'Polish Unit'],
};

const FALLBACK_ORDER_FIELDS = [
  { field_key: 'woodwork_category', label: 'Woodwork Type', field_type: 'select', options_key: 'woodwork_categories', options: ['Door', 'Window', 'Wood Frames', 'Hard Wood'], default_value: 'Door', is_required: true, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 1 },
  { field_key: 'width_inches', label: 'Width (inches)', field_type: 'number', options_key: '', options: [], default_value: '42', is_required: true, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 2 },
  { field_key: 'height_inches', label: 'Height (inches)', field_type: 'number', options_key: '', options: [], default_value: '84', is_required: true, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 3 },
  { field_key: 'frame_section', label: 'Frame Section', field_type: 'select', options_key: 'frame_sections', options: FALLBACK_SELECT_MASTERS.frame_sections, default_value: '5 x 3.5 inch', is_required: false, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 4 },
  { field_key: 'door_thickness', label: 'Door Thickness', field_type: 'select', options_key: 'door_thicknesses', options: FALLBACK_SELECT_MASTERS.door_thicknesses, default_value: '1.75 inch (45mm)', is_required: false, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 5 },
  { field_key: 'leaf_type', label: 'Leaf Type', field_type: 'select', options_key: 'leaf_types', options: FALLBACK_SELECT_MASTERS.leaf_types, default_value: 'Double Leaf', is_required: false, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 6 },
  { field_key: 'wood_species', label: 'Wood Species', field_type: 'select', options_key: 'wood_species', options: FALLBACK_SELECT_MASTERS.wood_species, default_value: 'Burma Teak', is_required: false, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 7 },
  { field_key: 'polish_shade', label: 'Color / Polish Shade', field_type: 'select', options_key: 'polish_shades', options: FALLBACK_SELECT_MASTERS.polish_shades, default_value: 'Natural Teak Matte', is_required: false, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 8 },
  { field_key: 'carving_pattern', label: 'Carving Pattern', field_type: 'text', options_key: '', options: [], default_value: '', is_required: false, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 9 },
  { field_key: 'hardware', label: 'Hardware & Cutouts', field_type: 'text', options_key: '', options: [], default_value: '', is_required: false, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 10 },
  { field_key: 'quantity', label: 'Qty', field_type: 'number', options_key: '', options: [], default_value: '1', is_required: true, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 11 },
  { field_key: 'custom_notes', label: 'Custom / Workshop Notes', field_type: 'textarea', options_key: '', options: [], default_value: '', is_required: false, is_active: true, is_system: true, scope: 'job', show_in_workshop: true, sort_order: 12 },
  { field_key: 'priority', label: 'Priority', field_type: 'select', options_key: 'priorities', options: FALLBACK_SELECT_MASTERS.priorities, default_value: 'Normal', is_required: true, is_active: true, is_system: true, scope: 'order', show_in_workshop: true, sort_order: 13 },
  { field_key: 'production_place', label: 'Production Place (Optional)', field_type: 'text', options_key: 'production_places', options: FALLBACK_SELECT_MASTERS.production_places, default_value: '', is_required: false, is_active: true, is_system: true, scope: 'order', show_in_workshop: true, sort_order: 14 },
  { field_key: 'branch_id', label: 'Branch & Order ID Prefix', field_type: 'select', options_key: 'branches', options: ['Main Branch'], default_value: 'Main Branch', is_required: true, is_active: true, is_system: true, scope: 'order', show_in_workshop: true, sort_order: 15 },
];

export default function MasterSettingsPage({ initialTab = 'branches' }) {
  const navigate = useNavigate();
  const [activeTab, setActiveTab] = useState(initialTab); // branches | labels | selects | ocr
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const [fallbackNotice, setFallbackNotice] = useState('');
  const [successMsg, setSuccessMsg] = useState('');

  // Branches state
  const [branches, setBranches] = useState([]);
  const [showBranchModal, setShowBranchModal] = useState(false);
  const [editingBranch, setEditingBranch] = useState(null);
  const [branchForm, setBranchForm] = useState(EMPTY_BRANCH_FORM);
  const [branchSaving, setBranchSaving] = useState(false);

  // Order Form Fields & Select Masters state
  const [formFields, setFormFields] = useState([]);
  const [selectMasters, setSelectMasters] = useState({});
  const [newOptionInputs, setNewOptionInputs] = useState({});

  // Custom field modal
  const [showFieldModal, setShowFieldModal] = useState(false);
  const [customFieldForm, setCustomFieldForm] = useState(EMPTY_CUSTOM_FIELD);
  const [editingOptionsFieldKey, setEditingOptionsFieldKey] = useState(null);
  const [optionsModalText, setOptionsModalText] = useState('');

  // Gemini AI OCR, Price Unlock Code & Firebase FCM v1 state
  const [hasGeminiKey, setHasGeminiKey] = useState(false);
  const [geminiKeySource, setGeminiKeySource] = useState('none');
  const [geminiKeyMasked, setGeminiKeyMasked] = useState('');
  const [geminiApiKeyInput, setGeminiApiKeyInput] = useState('');
  const [isPriceCodeDefault, setIsPriceCodeDefault] = useState(true);
  const [priceUnlockCodeInput, setPriceUnlockCodeInput] = useState('');
  const [firebaseConfigured, setFirebaseConfigured] = useState(false);
  const [firebaseSource, setFirebaseSource] = useState('none');
  const [firebaseProjectId, setFirebaseProjectId] = useState('');
  const [firebaseClientEmail, setFirebaseClientEmail] = useState('');
  const [fcmEnabled, setFcmEnabled] = useState(true);
  const [fcmDevices, setFcmDevices] = useState({ staff_devices: 0, customer_devices: 0, total_devices: 0 });
  const [firebaseJsonInput, setFirebaseJsonInput] = useState('');
  const [fcmTesting, setFcmTesting] = useState(false);

  async function requestMasterApi(path, options = {}) {
    try {
      return await apiRequest(path, options);
    } catch (err) {
      if (String(err?.message || '').toLowerCase().includes('route not found')) {
        return await apiRequest(`/orders${path}`, options);
      }
      throw err;
    }
  }

  async function loadAll() {
    setLoading(true);
    setError('');
    setFallbackNotice('');
    try {
      const data = await requestMasterApi('/master-settings?include_inactive=true');
      const s = data?.settings || {};
      setBranches(s.branches || []);
      setFormFields(s.order_form_fields || []);
      setSelectMasters(s.select_masters || {});
      setHasGeminiKey(Boolean(s.has_gemini_api_key));
      setGeminiKeySource(s.gemini_key_source || 'none');
      setGeminiKeyMasked(s.gemini_api_key_masked || '');
      setIsPriceCodeDefault(s.is_price_code_default !== false);
      setFirebaseConfigured(Boolean(s.firebase_configured));
      setFirebaseSource(s.firebase_source || 'none');
      setFirebaseProjectId(s.firebase_project_id || '');
      setFirebaseClientEmail(s.firebase_client_email || '');
      setFcmEnabled(s.fcm_enabled !== false);
      setFcmDevices(s.fcm_devices || { staff_devices: 0, customer_devices: 0, total_devices: 0 });
    } catch (err) {
      // Live server might not yet have updated php_api uploaded — load existing live categories & meta as fallback
      try {
        const [metaRes, catRes, pricingRes] = await Promise.all([
          apiRequest('/meta').catch(() => null),
          apiRequest('/categories?include_inactive=true').catch(() => null),
          apiRequest('/pricing/settings').catch(() => null),
        ]);
        const liveCats = (catRes?.categories || metaRes?.categories || [])
          .filter((c) => (typeof c === 'string' ? c : Number(c.is_active ?? 1) === 1))
          .map((c) => (typeof c === 'string' ? c : c.name))
          .filter(Boolean);
        const liveWoods = (metaRes?.wood_species || [])
          .map((w) => (typeof w === 'string' ? w : w.name))
          .filter(Boolean);
        const rateWoods = (pricingRes?.settings?.wood_rates || [])
          .map((w) => w.name)
          .filter(Boolean);
        const livePolishes = (metaRes?.polish_shades || [])
          .map((p) => (typeof p === 'string' ? p : p.name))
          .filter(Boolean);

        const mergedWoods = Array.from(new Set([...liveWoods, ...FALLBACK_SELECT_MASTERS.wood_species, ...rateWoods]));
        const mergedPolishes = livePolishes.length ? livePolishes : FALLBACK_SELECT_MASTERS.polish_shades;
        const mergedCats = liveCats.length ? liveCats : ['Door', 'Window', 'Wood Frames', 'Hard Wood'];

        const mergedMasters = {
          ...FALLBACK_SELECT_MASTERS,
          wood_species: mergedWoods,
          polish_shades: mergedPolishes,
        };
        const mergedFields = FALLBACK_ORDER_FIELDS.map((f) => {
          if (f.field_key === 'woodwork_category') return { ...f, options: mergedCats };
          if (f.options_key && mergedMasters[f.options_key]) return { ...f, options: mergedMasters[f.options_key] };
          return { ...f };
        });

        setBranches([
          {
            id: 1,
            name: 'Main Branch',
            branch_code: 'MAIN',
            order_prefix: 'SUW',
            city: '',
            address: '',
            phone: '',
            manager_name: '',
            email: '',
            is_active: 1,
            sort_order: 1,
            order_count: 0,
          },
        ]);
        setSelectMasters(mergedMasters);
        setFormFields(mergedFields);
        setFallbackNotice(
          `Preview mode (${err.message || 'Route not found'} on live API): Existing WoodCraft defaults & live server categories/woods are loaded below. Upload updated php_api/ files to ttbilling.in/woodcraft/api and run migrate_updates.sql in phpMyAdmin to enable saving to database.`
        );
      } catch {
        setError(err.message || 'Failed to load master settings');
      }
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    if (initialTab) setActiveTab(initialTab);
  }, [initialTab]);

  useEffect(() => {
    loadAll();
  }, []);

  // --- Branch CRUD ---
  function openCreateBranch() {
    setEditingBranch(null);
    setBranchForm({
      ...EMPTY_BRANCH_FORM,
      sort_order: String((branches.length || 0) + 1),
    });
    setError('');
    setShowBranchModal(true);
  }

  function openEditBranch(b) {
    setEditingBranch(b);
    setBranchForm({
      name: b.name || '',
      branch_code: b.branch_code || '',
      order_prefix: b.order_prefix || '',
      city: b.city || '',
      address: b.address || '',
      phone: b.phone || '',
      manager_name: b.manager_name || '',
      email: b.email || '',
      sort_order: String(b.sort_order ?? 1),
      is_active: Boolean(Number(b.is_active)),
    });
    setError('');
    setShowBranchModal(true);
  }

  async function saveBranch(e) {
    e.preventDefault();
    setBranchSaving(true);
    setError('');
    setSuccessMsg('');
    try {
      const payload = {
        name: branchForm.name.trim(),
        branch_code: branchForm.branch_code.trim().toUpperCase(),
        order_prefix: branchForm.order_prefix.trim().toUpperCase(),
        city: branchForm.city.trim(),
        address: branchForm.address.trim(),
        phone: branchForm.phone.trim(),
        manager_name: branchForm.manager_name.trim(),
        email: branchForm.email.trim(),
        sort_order: branchForm.sort_order === '' ? undefined : Number(branchForm.sort_order) || 1,
        is_active: branchForm.is_active,
      };
      if (editingBranch) {
        await requestMasterApi(`/branches/${editingBranch.id}`, {
          method: 'PUT',
          body: JSON.stringify(payload),
        });
        setSuccessMsg(`Updated branch "${payload.name}" (Prefix: ${payload.order_prefix}).`);
      } else {
        await requestMasterApi('/branches', {
          method: 'POST',
          body: JSON.stringify(payload),
        });
        setSuccessMsg(`Created branch "${payload.name}" with Order ID prefix "${payload.order_prefix}".`);
      }
      setShowBranchModal(false);
      await loadAll();
    } catch (err) {
      const msg = String(err.message || '');
      if (msg.toLowerCase().includes('route not found')) {
        setError('Live server has not been updated yet (/branches route not found). Upload updated php_api/ files to ttbilling.in/woodcraft/api to save unlimited branches to database.');
      } else {
        setError(msg);
      }
    } finally {
      setBranchSaving(false);
    }
  }

  async function toggleBranchActive(b) {
    setError('');
    setSuccessMsg('');
    try {
      const next = !Boolean(Number(b.is_active));
      await requestMasterApi(`/branches/${b.id}`, {
        method: 'PUT',
        body: JSON.stringify({ is_active: next }),
      });
      setSuccessMsg(`Branch "${b.name}" is now ${next ? 'Active' : 'Hidden'}.`);
      await loadAll();
    } catch (err) {
      setError(err.message);
    }
  }

  async function deleteBranch(b) {
    if (!window.confirm(`Delete branch "${b.name}"?`)) return;
    setError('');
    setSuccessMsg('');
    try {
      await requestMasterApi(`/branches/${b.id}`, { method: 'DELETE' });
      setSuccessMsg(`Deleted branch "${b.name}".`);
      await loadAll();
    } catch (err) {
      setError(err.message);
    }
  }

  // --- Form Fields & Labels ---
  function updateFormField(idx, updates) {
    setFormFields((prev) => {
      const next = [...prev];
      next[idx] = { ...next[idx], ...updates };
      return next;
    });
    setSuccessMsg('');
  }

  function moveFormField(idx, delta) {
    const target = idx + delta;
    if (target < 0 || target >= formFields.length) return;
    setFormFields((prev) => {
      const next = [...prev];
      const [moved] = next.splice(idx, 1);
      next.splice(target, 0, moved);
      return next.map((f, i) => ({ ...f, sort_order: i + 1 }));
    });
    setSuccessMsg('');
  }

  function deleteCustomField(idx) {
    const f = formFields[idx];
    if (!f || f.is_system) return;
    if (!window.confirm(`Delete custom form field "${f.label}"?`)) return;
    setFormFields((prev) => prev.filter((_, i) => i !== idx).map((x, i) => ({ ...x, sort_order: i + 1 })));
    setSuccessMsg('');
  }

  function addCustomField(e) {
    e.preventDefault();
    const label = customFieldForm.label.trim();
    if (!label) {
      setError('Field label is required.');
      return;
    }
    const slug = label
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '_')
      .replace(/^_+|_+$/g, '')
      .slice(0, 28);
    const fieldKey = `custom_${slug || 'field'}_${Date.now().toString().slice(-4)}`;
    const options =
      customFieldForm.field_type === 'select'
        ? customFieldForm.optionsText
            .split(/[\n,]/)
            .map((s) => s.trim())
            .filter(Boolean)
        : [];

    setFormFields((prev) => [
      ...prev,
      {
        field_key: fieldKey,
        label,
        field_type: customFieldForm.field_type,
        options_key: '',
        options,
        default_value: customFieldForm.default_value.trim() || (options[0] || ''),
        placeholder: customFieldForm.placeholder.trim(),
        is_required: Boolean(customFieldForm.is_required),
        is_active: Boolean(customFieldForm.is_active),
        is_system: false,
        scope: customFieldForm.scope,
        show_in_workshop: Boolean(customFieldForm.show_in_workshop),
        sort_order: prev.length + 1,
      },
    ]);
    setShowFieldModal(false);
    setCustomFieldForm(EMPTY_CUSTOM_FIELD);
    setSuccessMsg(`Added field "${label}". Click "Save Master Settings" to publish to Sales App.`);
  }

  function openFieldOptionsEditor(field) {
    setEditingOptionsFieldKey(field.field_key);
    setOptionsModalText((field.options || []).join('\n'));
  }

  function saveFieldOptionsModal() {
    if (!editingOptionsFieldKey) return;
    const opts = optionsModalText
      .split(/[\n,]/)
      .map((s) => s.trim())
      .filter((v, i, arr) => v && arr.indexOf(v) === i);
    const targetField = formFields.find((f) => f.field_key === editingOptionsFieldKey);
    if (targetField?.options_key && targetField.options_key !== 'categories') {
      setSelectMasters((prev) => ({ ...prev, [targetField.options_key]: opts }));
    }
    setFormFields((prev) =>
      prev.map((f) =>
        f.field_key === editingOptionsFieldKey
          ? { ...f, options: opts, default_value: opts.includes(f.default_value) ? f.default_value : opts[0] || '' }
          : f
      )
    );
    setEditingOptionsFieldKey(null);
    setSuccessMsg('Updated dropdown values. Click "Save Master Settings" to persist.');
  }

  // --- Select Box Masters ---
  function addSelectMasterOption(masterKey) {
    const val = (newOptionInputs[masterKey] || '').trim();
    if (!val) return;
    setSelectMasters((prev) => {
      const existing = prev[masterKey] || [];
      if (existing.some((x) => x.toLowerCase() === val.toLowerCase())) {
        return prev;
      }
      return { ...prev, [masterKey]: [...existing, val] };
    });
    setNewOptionInputs((prev) => ({ ...prev, [masterKey]: '' }));
    setSuccessMsg('');
  }

  function updateSelectMasterOption(masterKey, idx, newVal) {
    setSelectMasters((prev) => {
      const next = [...(prev[masterKey] || [])];
      next[idx] = newVal;
      return { ...prev, [masterKey]: next };
    });
    setSuccessMsg('');
  }

  function moveSelectMasterOption(masterKey, idx, delta) {
    const list = selectMasters[masterKey] || [];
    const target = idx + delta;
    if (target < 0 || target >= list.length) return;
    setSelectMasters((prev) => {
      const next = [...(prev[masterKey] || [])];
      const [moved] = next.splice(idx, 1);
      next.splice(target, 0, moved);
      return { ...prev, [masterKey]: next };
    });
    setSuccessMsg('');
  }

  function removeSelectMasterOption(masterKey, idx) {
    setSelectMasters((prev) => ({
      ...prev,
      [masterKey]: (prev[masterKey] || []).filter((_, i) => i !== idx),
    }));
    setSuccessMsg('');
  }

  async function saveMasterSettings(includeGeminiKey = false) {
    setSaving(true);
    setError('');
    setSuccessMsg('');
    try {
      const cleanedMasters = {};
      for (const [k, arr] of Object.entries(selectMasters)) {
        cleanedMasters[k] = (arr || []).map((v) => String(v || '').trim()).filter(Boolean);
      }

      const payload = {
        order_form_fields: formFields.map((f, idx) => ({
          ...f,
          sort_order: idx + 1,
        })),
        select_masters: cleanedMasters,
      };
      if (includeGeminiKey) {
        payload.gemini_api_key = geminiApiKeyInput.trim();
      }
      if (priceUnlockCodeInput.trim()) {
        payload.price_unlock_code = priceUnlockCodeInput.trim();
      }

      const res = await requestMasterApi('/master-settings', {
        method: 'POST',
        body: JSON.stringify(payload),
      });
      const s = res?.settings || {};
      setBranches(s.branches || branches);
      setFormFields(s.order_form_fields || []);
      setSelectMasters(s.select_masters || {});
      setHasGeminiKey(Boolean(s.has_gemini_api_key));
      setGeminiKeySource(s.gemini_key_source || 'none');
      setGeminiKeyMasked(s.gemini_api_key_masked || '');
      setIsPriceCodeDefault(s.is_price_code_default !== false);
      setFirebaseConfigured(Boolean(s.firebase_configured));
      setFirebaseSource(s.firebase_source || 'none');
      setFirebaseProjectId(s.firebase_project_id || '');
      setFirebaseClientEmail(s.firebase_client_email || '');
      setFcmEnabled(s.fcm_enabled !== false);
      setFcmDevices(s.fcm_devices || { staff_devices: 0, customer_devices: 0, total_devices: 0 });
      if (includeGeminiKey) setGeminiApiKeyInput('');
      if (priceUnlockCodeInput.trim()) setPriceUnlockCodeInput('');
      setFallbackNotice('');
      setSuccessMsg('Master Settings saved! Sales App Order Form labels, select box values & security code updated.');
    } catch (err) {
      const msg = String(err?.message || 'Failed to save master settings');
      if (msg.toLowerCase().includes('route not found')) {
        setError(
          'Live server php_api/index.php is outdated (missing /master-settings route). Upload updated php_api/index.php and php_api/routes/ files to ttbilling.in/woodcraft/api/ (keep existing config.php) and try Save again.'
        );
      } else {
        setError(msg);
      }
    } finally {
      setSaving(false);
    }
  }

  async function saveFirebaseSettings({ clear = false, nextEnabled = fcmEnabled } = {}) {
    setSaving(true);
    setError('');
    setSuccessMsg('');
    try {
      const payload = { fcm_enabled: Boolean(nextEnabled) };
      if (clear) {
        payload.clear_firebase_config = true;
      } else if (firebaseJsonInput.trim()) {
        payload.firebase_service_account_json = firebaseJsonInput.trim();
      }
      const res = await requestMasterApi('/master-settings', {
        method: 'POST',
        body: JSON.stringify(payload),
      });
      const s = res?.settings || {};
      setFirebaseConfigured(Boolean(s.firebase_configured));
      setFirebaseSource(s.firebase_source || 'none');
      setFirebaseProjectId(s.firebase_project_id || '');
      setFirebaseClientEmail(s.firebase_client_email || '');
      setFcmEnabled(s.fcm_enabled !== false);
      setFcmDevices(s.fcm_devices || { staff_devices: 0, customer_devices: 0, total_devices: 0 });
      setFirebaseJsonInput('');
      setFallbackNotice('');
      setSuccessMsg(
        clear
          ? 'Saved Firebase service account cleared from database.'
          : 'Firebase Cloud Messaging (FCM v1) settings saved! All notifications now deliver as Firebase Push.'
      );
    } catch (err) {
      const msg = String(err?.message || 'Failed to save Firebase settings');
      if (msg.toLowerCase().includes('route not found')) {
        setError(
          'Live server php_api/index.php is outdated (missing /master-settings route). Upload updated php_api/index.php and php_api/routes/ files to ttbilling.in/woodcraft/api/ (keep existing config.php) and try Save again.'
        );
      } else {
        setError(msg);
      }
    } finally {
      setSaving(false);
    }
  }

  function handleFirebaseJsonFile(e) {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      setFirebaseJsonInput(String(reader.result || ''));
      setError('');
    };
    reader.readAsText(file);
  }

  async function sendTestFirebasePush() {
    setFcmTesting(true);
    setError('');
    setSuccessMsg('');
    try {
      const res = await apiRequest('/notifications/test-push', {
        method: 'POST',
        body: JSON.stringify({
          title: 'WoodCraft Firebase Test',
          message: 'Firebase Cloud Messaging is connected and delivering live WoodCraft alerts!',
        }),
      });
      if (res?.devices) setFcmDevices(res.devices);
      setSuccessMsg(res?.message || 'Test Firebase notification sent!');
    } catch (err) {
      setError(err.message || 'Test Firebase push failed');
    } finally {
      setFcmTesting(false);
    }
  }

  async function handleResetDefaults() {
    if (!window.confirm('Reset Order Form labels and Select Box master values to WoodCraft defaults? (Branches will not be deleted.)')) {
      return;
    }
    setSaving(true);
    setError('');
    setSuccessMsg('');
    try {
      const res = await requestMasterApi('/master-settings/reset', { method: 'POST', body: '{}' });
      const s = res?.settings || {};
      setFormFields(s.order_form_fields || []);
      setSelectMasters(s.select_masters || {});
      setFallbackNotice('');
      setSuccessMsg('Order Form labels and Select Box values reset to defaults.');
    } catch (err) {
      if (String(err?.message || '').toLowerCase().includes('route not found')) {
        setFormFields(FALLBACK_ORDER_FIELDS);
        setSelectMasters(FALLBACK_SELECT_MASTERS);
        setSuccessMsg('Reset to default Order Form labels and Select Box values in preview. Upload updated php_api/ to ttbilling.in/woodcraft/api to persist.');
      } else {
        setError(err.message || 'Failed to reset master settings');
      }
    } finally {
      setSaving(false);
    }
  }

  const customSelectFields = formFields.filter((f) => f.field_type === 'select' && !f.options_key);
  const yearNow = new Date().getFullYear();

  return (
    <div>
      <div className="page-header">
        <div>
          <h2>Master Settings &amp; Order Form Setup</h2>
          <p>Configure Branches &amp; Order ID Prefixes, Order Form Labels, Select Box Values, and Job Sheet OCR</p>
        </div>
        <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
          <button className="btn btn-outline" onClick={handleResetDefaults} disabled={loading || saving}>
            Reset Form Defaults
          </button>
          <button className="btn btn-success" onClick={() => saveMasterSettings(false)} disabled={loading || saving}>
            {saving ? 'Saving...' : '💾 Save Master Settings'}
          </button>
        </div>
      </div>

      {error && <div className="alert-error">{error}</div>}
      {fallbackNotice && (
        <div
          style={{
            marginBottom: 14,
            padding: '11px 14px',
            borderRadius: 10,
            background: '#fff8e6',
            border: '1px solid #ebd29b',
            color: '#6b4200',
            fontSize: 13.5,
          }}
        >
          <strong>ℹ️ Backend Upload Pending:</strong> {fallbackNotice}
        </div>
      )}
      {successMsg && <div className="alert-success">{successMsg}</div>}

      <div className="pricing-tabs">
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'branches' ? 'active' : ''}`}
          onClick={() => setActiveTab('branches')}
        >
          1. 🏢 Branches &amp; Order ID Prefix ({branches.length})
        </button>
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'labels' ? 'active' : ''}`}
          onClick={() => setActiveTab('labels')}
        >
          2. 📝 Order Form Labels &amp; Fields ({formFields.length})
        </button>
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'selects' ? 'active' : ''}`}
          onClick={() => setActiveTab('selects')}
        >
          3. 📋 Select Box Values (Masters)
        </button>
        <button
          type="button"
          className={`pricing-tab ${activeTab === 'ocr' ? 'active' : ''}`}
          onClick={() => setActiveTab('ocr')}
        >
          4. 🔥 Firebase Push, Price Code &amp; AI OCR
        </button>
      </div>

      {loading ? (
        <div className="card" style={{ padding: 32, textAlign: 'center', color: 'var(--muted)' }}>
          Loading master settings...
        </div>
      ) : (
        <>
          {/* TAB 1: BRANCHES & ORDER ID PREFIX */}
          {activeTab === 'branches' && (
            <div className="card">
              <div className="pricing-card-head">
                <div>
                  <h3>Branch Master &amp; Per-Branch Order ID Prefix</h3>
                  <p>Add any number of branches with branch details below. Active branches automatically populate the Branch Select Box on the Sales App Order Form and generate Order IDs using each branch&apos;s prefix.</p>
                </div>
                <button type="button" className="btn btn-primary" onClick={openCreateBranch}>
                  + Add Branch
                </button>
              </div>

              <div className="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th style={{ width: 64 }}>Order</th>
                      <th>Branch Name &amp; Code</th>
                      <th style={{ width: 130 }}>Order ID Prefix</th>
                      <th style={{ width: 165 }}>Sample Order ID</th>
                      <th>City / Address</th>
                      <th>Manager / Contact</th>
                      <th style={{ width: 80 }}>Orders</th>
                      <th style={{ width: 90 }}>Status</th>
                      <th style={{ width: 210 }}>Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    {branches.length === 0 ? (
                      <tr>
                        <td colSpan={9} style={{ textAlign: 'center', padding: 24, color: 'var(--muted)' }}>
                          No branches configured yet. Click &ldquo;+ Add Branch&rdquo; to create one.
                        </td>
                      </tr>
                    ) : (
                      branches.map((b) => {
                        const isActive = Boolean(Number(b.is_active));
                        return (
                          <tr key={b.id}>
                            <td style={{ fontWeight: 700, color: 'var(--wood-primary)' }}>#{b.sort_order}</td>
                            <td>
                              <div style={{ fontWeight: 700 }}>{b.name}</div>
                              {b.branch_code && (
                                <div style={{ fontSize: 11.5, color: 'var(--muted)', fontFamily: 'Consolas, monospace' }}>
                                  Code: {b.branch_code}
                                </div>
                              )}
                            </td>
                            <td>
                              <span
                                style={{
                                  display: 'inline-block',
                                  padding: '4px 10px',
                                  borderRadius: 8,
                                  background: '#3b210e',
                                  color: '#d4af37',
                                  fontWeight: 800,
                                  fontFamily: 'Consolas, monospace',
                                  fontSize: 13,
                                }}
                              >
                                {b.order_prefix}
                              </span>
                            </td>
                            <td style={{ fontFamily: 'Consolas, monospace', fontWeight: 700, color: 'var(--wood-dark)' }}>
                              {b.order_prefix}-{yearNow}-0001
                            </td>
                            <td style={{ fontSize: 12.5, color: 'var(--muted)' }}>
                              {b.city && <div style={{ fontWeight: 600, color: 'var(--text)' }}>{b.city}</div>}
                              <div>{b.address || (b.city ? '' : '—')}</div>
                            </td>
                            <td style={{ fontSize: 12.5, color: 'var(--muted)' }}>
                              {b.manager_name && <div style={{ fontWeight: 600, color: 'var(--text)' }}>{b.manager_name}</div>}
                              {b.phone && <div>{b.phone}</div>}
                              {b.email && <div>{b.email}</div>}
                              {!b.manager_name && !b.phone && !b.email && '—'}
                            </td>
                            <td style={{ fontWeight: 700 }}>{b.order_count || 0}</td>
                            <td>
                              <span className={`badge ${isActive ? 'badge-active' : 'badge-inactive'}`}>
                                {isActive ? 'Active' : 'Hidden'}
                              </span>
                            </td>
                            <td>
                              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                                <button type="button" className="btn btn-outline btn-sm" onClick={() => openEditBranch(b)}>
                                  Edit
                                </button>
                                <button type="button" className="btn btn-outline btn-sm" onClick={() => toggleBranchActive(b)}>
                                  {isActive ? 'Hide' : 'Activate'}
                                </button>
                                <button
                                  type="button"
                                  className="btn btn-danger btn-sm"
                                  disabled={Number(b.order_count || 0) > 0 || branches.length <= 1}
                                  style={Number(b.order_count || 0) > 0 || branches.length <= 1 ? { opacity: 0.45, cursor: 'not-allowed' } : undefined}
                                  onClick={() => deleteBranch(b)}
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
          )}

          {/* TAB 2: ORDER FORM LABELS & CUSTOM FIELDS */}
          {activeTab === 'labels' && (
            <div className="card">
              <div className="pricing-card-head">
                <div>
                  <h3>Order Form Labels &amp; Custom Fields</h3>
                  <p>
                    Customize the exact Labels shown in the Sales App Order Form, toggle visibility/required, or add new custom fields.
                    Click <strong>&ldquo;Save Master Settings&rdquo;</strong> above when done.
                  </p>
                </div>
                <button
                  type="button"
                  className="btn btn-primary"
                  onClick={() => {
                    setCustomFieldForm(EMPTY_CUSTOM_FIELD);
                    setError('');
                    setShowFieldModal(true);
                  }}
                >
                  + Add New Label / Field
                </button>
              </div>

              <div className="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th style={{ width: 90 }}>Order</th>
                      <th style={{ minWidth: 210 }}>Display Label (in Order Form)</th>
                      <th style={{ width: 150 }}>Field Type</th>
                      <th style={{ width: 110 }}>Section</th>
                      <th style={{ minWidth: 160 }}>Default / Options</th>
                      <th style={{ width: 95, textAlign: 'center' }}>Required</th>
                      <th style={{ width: 85, textAlign: 'center' }}>Show</th>
                      <th style={{ width: 95, textAlign: 'center' }}>Workshop</th>
                      <th style={{ width: 95, textAlign: 'center' }}>Action</th>
                    </tr>
                  </thead>
                  <tbody>
                    {formFields.map((f, idx) => {
                      const canEditType = !f.is_system || f.field_key === 'production_place';
                      return (
                        <tr key={f.field_key} style={!f.is_active ? { opacity: 0.55 } : undefined}>
                          <td>
                            <div style={{ display: 'flex', alignItems: 'center', gap: 4 }}>
                              <span style={{ fontWeight: 700, minWidth: 22 }}>#{idx + 1}</span>
                              <button
                                type="button"
                                className="btn btn-outline btn-sm"
                                style={{ padding: '2px 6px' }}
                                disabled={idx === 0}
                                onClick={() => moveFormField(idx, -1)}
                              >
                                ↑
                              </button>
                              <button
                                type="button"
                                className="btn btn-outline btn-sm"
                                style={{ padding: '2px 6px' }}
                                disabled={idx === formFields.length - 1}
                                onClick={() => moveFormField(idx, 1)}
                              >
                                ↓
                              </button>
                            </div>
                          </td>
                          <td>
                            <input
                              className="input"
                              style={{ width: '100%', padding: '6px 9px', fontWeight: 600 }}
                              value={f.label}
                              onChange={(e) => updateFormField(idx, { label: e.target.value })}
                            />
                            <div style={{ fontSize: 11, color: 'var(--muted)', marginTop: 2 }}>
                              Key: <code>{f.field_key}</code> {f.is_system ? '• System' : '• Custom'}
                            </div>
                          </td>
                          <td>
                            {canEditType ? (
                              <select
                                className="select"
                                style={{ width: '100%', padding: '6px 8px' }}
                                value={f.field_type}
                                onChange={(e) => updateFormField(idx, { field_type: e.target.value })}
                              >
                                {FIELD_TYPES.map((t) => (
                                  <option key={t.value} value={t.value}>
                                    {t.label}
                                  </option>
                                ))}
                              </select>
                            ) : (
                              <span className="badge badge-stage">{f.field_type}</span>
                            )}
                          </td>
                          <td>
                            <span className="badge" style={{ background: f.scope === 'order' ? '#e8f1fd' : '#f5efe6', color: '#3b210e' }}>
                              {f.scope === 'order' ? 'Order Info' : 'Job Spec'}
                            </span>
                          </td>
                          <td>
                            {f.field_type === 'select' ? (
                              <div style={{ display: 'flex', flexDirection: 'column', gap: 4 }}>
                                {f.options_key === 'categories' ? (
                                  <button type="button" className="btn btn-outline btn-sm" onClick={() => navigate('/categories')}>
                                    Manage Categories ({(f.options || []).length})
                                  </button>
                                ) : f.options_key ? (
                                  <button type="button" className="btn btn-outline btn-sm" onClick={() => setActiveTab('selects')}>
                                    Edit Values ({(selectMasters[f.options_key] || []).length})
                                  </button>
                                ) : (
                                  <button type="button" className="btn btn-outline btn-sm" onClick={() => openFieldOptionsEditor(f)}>
                                    Edit Values ({(f.options || []).length})
                                  </button>
                                )}
                              </div>
                            ) : (
                              <input
                                className="input"
                                style={{ width: '100%', padding: '6px 8px', fontSize: 12.5 }}
                                placeholder="Default value..."
                                value={f.default_value || ''}
                                onChange={(e) => updateFormField(idx, { default_value: e.target.value })}
                              />
                            )}
                          </td>
                          <td style={{ textAlign: 'center' }}>
                            <input
                              type="checkbox"
                              checked={Boolean(f.is_required)}
                              onChange={(e) => updateFormField(idx, { is_required: e.target.checked })}
                            />
                          </td>
                          <td style={{ textAlign: 'center' }}>
                            <input
                              type="checkbox"
                              checked={Boolean(f.is_active)}
                              onChange={(e) => updateFormField(idx, { is_active: e.target.checked })}
                            />
                          </td>
                          <td style={{ textAlign: 'center' }}>
                            <input
                              type="checkbox"
                              checked={Boolean(f.show_in_workshop)}
                              onChange={(e) => updateFormField(idx, { show_in_workshop: e.target.checked })}
                            />
                          </td>
                          <td style={{ textAlign: 'center' }}>
                            {!f.is_system ? (
                              <button type="button" className="btn btn-danger btn-sm" onClick={() => deleteCustomField(idx)}>
                                Delete
                              </button>
                            ) : (
                              <span style={{ fontSize: 11.5, color: 'var(--muted)' }}>Built-in</span>
                            )}
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            </div>
          )}

          {/* TAB 3: SELECT BOX VALUES (MASTERS) */}
          {activeTab === 'selects' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              <div className="card" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 12 }}>
                <div>
                  <h3 style={{ margin: 0, color: 'var(--wood-dark)' }}>Branch Master (Order Form Branch Select Box — {branches.length} configured)</h3>
                  <p style={{ margin: 0, fontSize: 13, color: 'var(--muted)' }}>
                    Active branches ({branches.filter((b) => Boolean(Number(b.is_active))).length}) populate the Branch Select Box on the Order Form along with each branch&apos;s prefix and details. Add as many branches as needed.
                  </p>
                </div>
                <button type="button" className="btn btn-primary" onClick={() => setActiveTab('branches')}>
                  🏢 Manage / Add Branches ({branches.length})
                </button>
              </div>

              <div className="card" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 12 }}>
                <div>
                  <h3 style={{ margin: 0, color: 'var(--wood-dark)' }}>Woodwork Categories (Woodwork Type Select Box)</h3>
                  <p style={{ margin: 0, fontSize: 13, color: 'var(--muted)' }}>
                    Door, Window, Wood Frames, Hard Wood and any custom categories are managed in Wooden Categories.
                  </p>
                </div>
                <button type="button" className="btn btn-outline" onClick={() => navigate('/categories')}>
                  🪵 Manage Wooden Categories
                </button>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(360px, 1fr))', gap: 16 }}>
                {MASTER_LIST_META.map((meta) => {
                  const list = selectMasters[meta.key] || [];
                  return (
                    <div className="card" key={meta.key} style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                      <div>
                        <h3 style={{ margin: 0, fontSize: 16, color: 'var(--wood-dark)' }}>
                          {meta.title} ({list.length})
                        </h3>
                        <p style={{ margin: 0, fontSize: 12, color: 'var(--muted)' }}>{meta.hint}</p>
                      </div>

                      <div style={{ display: 'flex', gap: 6 }}>
                        <input
                          className="input"
                          style={{ flex: 1 }}
                          placeholder={`Add new ${meta.title}...`}
                          value={newOptionInputs[meta.key] || ''}
                          onChange={(e) => setNewOptionInputs((prev) => ({ ...prev, [meta.key]: e.target.value }))}
                          onKeyDown={(e) => {
                            if (e.key === 'Enter') {
                              e.preventDefault();
                              addSelectMasterOption(meta.key);
                            }
                          }}
                        />
                        <button type="button" className="btn btn-primary btn-sm" onClick={() => addSelectMasterOption(meta.key)}>
                          + Add
                        </button>
                      </div>

                      <div style={{ display: 'flex', flexDirection: 'column', gap: 6, maxHeight: 290, overflowY: 'auto' }}>
                        {list.length === 0 ? (
                          <div style={{ fontSize: 12.5, color: 'var(--muted)', padding: '8px 0' }}>No values added yet.</div>
                        ) : (
                          list.map((val, idx) => (
                            <div key={`${meta.key}_${idx}`} style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
                              <input
                                className="input"
                                style={{ flex: 1, padding: '6px 9px', fontSize: 13 }}
                                value={val}
                                onChange={(e) => updateSelectMasterOption(meta.key, idx, e.target.value)}
                              />
                              <button
                                type="button"
                                className="btn btn-outline btn-sm"
                                style={{ padding: '4px 7px' }}
                                disabled={idx === 0}
                                onClick={() => moveSelectMasterOption(meta.key, idx, -1)}
                              >
                                ↑
                              </button>
                              <button
                                type="button"
                                className="btn btn-outline btn-sm"
                                style={{ padding: '4px 7px' }}
                                disabled={idx === list.length - 1}
                                onClick={() => moveSelectMasterOption(meta.key, idx, 1)}
                              >
                                ↓
                              </button>
                              <button
                                type="button"
                                className="btn btn-danger btn-sm"
                                style={{ padding: '4px 8px' }}
                                onClick={() => removeSelectMasterOption(meta.key, idx)}
                              >
                                ✕
                              </button>
                            </div>
                          ))
                        )}
                      </div>
                    </div>
                  );
                })}

                {customSelectFields.map((cf) => (
                  <div className="card" key={cf.field_key} style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                      <div>
                        <h3 style={{ margin: 0, fontSize: 16, color: 'var(--wood-dark)' }}>
                          {cf.label} ({(cf.options || []).length})
                        </h3>
                        <p style={{ margin: 0, fontSize: 12, color: 'var(--muted)' }}>Custom Select Box Field</p>
                      </div>
                      <button type="button" className="btn btn-outline btn-sm" onClick={() => openFieldOptionsEditor(cf)}>
                        Edit Values
                      </button>
                    </div>
                    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6 }}>
                      {(cf.options || []).map((opt, i) => (
                        <span key={i} className="badge badge-stage">
                          {opt}
                        </span>
                      ))}
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}

          {/* TAB 4: FIREBASE PUSH, PRICE UNLOCK CODE & JOB SHEET UPLOAD / AI OCR */}
          {activeTab === 'ocr' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              <div className="card" style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12, flexWrap: 'wrap' }}>
                  <div>
                    <h3 style={{ margin: 0, color: 'var(--wood-dark)' }}>🔥 Firebase Push Notifications (FCM HTTP v1)</h3>
                    <p style={{ marginTop: 4, fontSize: 13.5, color: 'var(--muted)' }}>
                      Sends real-time Firebase Push Notifications to Owner, Sales, Production &amp; Customer apps for new orders,
                      assigned jobs, stage updates, 9:00 PM Red Alerts, 2-day pre-delivery reminders, blockers &amp; delivery updates.
                    </p>
                  </div>
                  <label style={{ display: 'flex', alignItems: 'center', gap: 8, cursor: 'pointer', fontWeight: 700, fontSize: 13.5 }}>
                    <input
                      type="checkbox"
                      checked={fcmEnabled}
                      onChange={(e) => {
                        const nextVal = e.target.checked;
                        setFcmEnabled(nextVal);
                        saveFirebaseSettings({ nextEnabled: nextVal });
                      }}
                    />
                    Firebase Push Enabled
                  </label>
                </div>

                <div
                  style={{
                    padding: 12,
                    borderRadius: 10,
                    background: firebaseConfigured ? '#eaf7ef' : '#fff8e6',
                    border: `1px solid ${firebaseConfigured ? '#a5d6b8' : '#ebd29b'}`,
                    fontSize: 13.2,
                    display: 'flex',
                    flexDirection: 'column',
                    gap: 4,
                  }}
                >
                  <div>
                    <strong>FCM Status:</strong>{' '}
                    {firebaseConfigured
                      ? `Connected • Project "${firebaseProjectId}" (source: ${firebaseSource})`
                      : 'Not configured yet — upload or paste your Firebase Service Account JSON below (from Firebase Console → Project Settings → Service Accounts → Generate new private key).'}
                  </div>
                  {firebaseClientEmail && (
                    <div style={{ fontSize: 12, color: '#475569' }}>
                      Service Account: <code>{firebaseClientEmail}</code>
                    </div>
                  )}
                  <div style={{ fontSize: 12.2, color: '#334155', marginTop: 2 }}>
                    Registered Mobile Devices: <strong>{fcmDevices.staff_devices || 0}</strong> Staff App •{' '}
                    <strong>{fcmDevices.customer_devices || 0}</strong> Customer App
                  </div>
                </div>

                <div style={{ display: 'flex', gap: 10, alignItems: 'center', flexWrap: 'wrap' }}>
                  <label className="btn btn-outline btn-sm" style={{ cursor: 'pointer', margin: 0 }}>
                    📂 Load Service Account .json File
                    <input type="file" accept=".json,application/json" style={{ display: 'none' }} onChange={handleFirebaseJsonFile} />
                  </label>
                  <span style={{ fontSize: 12, color: 'var(--muted)' }}>
                    Or paste the full JSON content below (stored securely on server; private key is never sent back to browsers).
                  </span>
                </div>

                <div className="form-field">
                  <label>Firebase Admin Service Account JSON</label>
                  <textarea
                    className="textarea"
                    rows={4}
                    placeholder={'{\n  "type": "service_account",\n  "project_id": "your-firebase-project",\n  "client_email": "firebase-adminsdk-...@your-firebase-project.iam.gserviceaccount.com",\n  "private_key": "-----BEGIN PRIVATE KEY-----\\n...\\n-----END PRIVATE KEY-----\\n"\n}'}
                    value={firebaseJsonInput}
                    onChange={(e) => setFirebaseJsonInput(e.target.value)}
                    style={{ fontFamily: 'Consolas, monospace', fontSize: 12 }}
                  />
                </div>

                <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
                  <button
                    type="button"
                    className="btn btn-primary"
                    disabled={saving || (!firebaseJsonInput.trim() && !firebaseConfigured)}
                    onClick={() => saveFirebaseSettings({ clear: false })}
                  >
                    {saving ? 'Saving...' : '🔥 Save Firebase Config'}
                  </button>
                  <button
                    type="button"
                    className="btn btn-success"
                    disabled={fcmTesting || !firebaseConfigured}
                    onClick={sendTestFirebasePush}
                  >
                    {fcmTesting ? 'Sending Test Push...' : '🔔 Send Test Firebase Push'}
                  </button>
                  {firebaseConfigured && firebaseSource === 'database' && (
                    <button
                      type="button"
                      className="btn btn-outline"
                      disabled={saving}
                      onClick={() => saveFirebaseSettings({ clear: true })}
                    >
                      Clear Saved Firebase JSON
                    </button>
                  )}
                </div>
              </div>

              <div className="card" style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
                <div>
                  <h3 style={{ margin: 0, color: 'var(--wood-dark)' }}>🔒 Order Price Visibility Lock Code</h3>
                  <p style={{ marginTop: 4, fontSize: 13.5, color: 'var(--muted)' }}>
                    Order prices (Total Cost, Advance, Balance &amp; Payment amounts) remain hidden in normal Order &amp; Report views
                    until the user enters this Price Unlock Code.
                  </p>
                </div>
                <div
                  style={{
                    padding: 10,
                    borderRadius: 10,
                    background: isPriceCodeDefault ? '#fff8e6' : '#eaf7ef',
                    border: `1px solid ${isPriceCodeDefault ? '#ebd29b' : '#a5d6b8'}`,
                    fontSize: 13,
                  }}
                >
                  <strong>Current Code Status:</strong>{' '}
                  {isPriceCodeDefault
                    ? 'Default Code active (ST2026) — recommended to set your own secret code below.'
                    : 'Custom Secret Code configured & active.'}
                </div>
                <div style={{ display: 'flex', gap: 10, alignItems: 'end', flexWrap: 'wrap' }}>
                  <div className="form-field" style={{ minWidth: 260, flex: '0 1 320px' }}>
                    <label>Set New Price Unlock Code (min 3 characters)</label>
                    <input
                      type="password"
                      className="input"
                      placeholder="Enter new secret code (e.g. WC2026)"
                      value={priceUnlockCodeInput}
                      onChange={(e) => setPriceUnlockCodeInput(e.target.value)}
                    />
                  </div>
                  <button
                    type="button"
                    className="btn btn-primary"
                    disabled={saving || priceUnlockCodeInput.trim().length < 3}
                    onClick={() => saveMasterSettings(false)}
                  >
                    {saving ? 'Saving...' : 'Update Price Unlock Code'}
                  </button>
                </div>
              </div>

              <div className="card" style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              <div>
                <h3 style={{ margin: 0, color: 'var(--wood-dark)' }}>Job Sheet Upload &amp; Auto-Extraction Settings</h3>
                <p style={{ marginTop: 4, fontSize: 13.5, color: 'var(--muted)' }}>
                  Sales Team can upload PDF or Photo Job Sheets inside the Order Form to automatically extract customer details,
                  branch, and multiple jobs. Digital PDFs &amp; text sheets work immediately with the built-in parser.
                  Adding a Google Gemini API Key enables AI Vision OCR for photographed paper or handwritten Tamil/English job sheets.
                </p>
              </div>

              <div
                style={{
                  padding: 12,
                  borderRadius: 10,
                  background: hasGeminiKey ? '#eaf7ef' : '#fff8e6',
                  border: `1px solid ${hasGeminiKey ? '#a5d6b8' : '#ebd29b'}`,
                  fontSize: 13.5,
                }}
              >
                <strong>AI OCR Status:</strong>{' '}
                {hasGeminiKey
                  ? `Active (${geminiKeySource === 'config' ? 'from config.php' : `saved in database: ${geminiKeyMasked}`})`
                  : 'Not configured (Digital PDF & text parser active; photo OCR needs Gemini API Key or server Tesseract)'}
              </div>

              <div className="form-field" style={{ maxWidth: 520 }}>
                <label>Google Gemini API Key (Optional — for Photo/Handwritten Job Sheet OCR)</label>
                <input
                  type="password"
                  className="input"
                  placeholder={hasGeminiKey ? 'Enter new key to replace, or leave blank to clear on Save AI Key' : 'AIza...'}
                  value={geminiApiKeyInput}
                  onChange={(e) => setGeminiApiKeyInput(e.target.value)}
                />
              </div>

              <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
                <button
                  type="button"
                  className="btn btn-primary"
                  disabled={saving}
                  onClick={() => saveMasterSettings(true)}
                >
                  {saving ? 'Saving...' : 'Save AI OCR Key & Master Settings'}
                </button>
                {hasGeminiKey && geminiKeySource === 'database' && (
                  <button
                    type="button"
                    className="btn btn-outline"
                    disabled={saving}
                    onClick={() => {
                      setGeminiApiKeyInput('');
                      saveMasterSettings(true);
                    }}
                  >
                    Clear Saved DB Key
                  </button>
                )}
              </div>
            </div>
            </div>
          )}
        </>
      )}

      {/* BRANCH MODAL */}
      {showBranchModal && (
        <div className="modal-backdrop" onClick={() => setShowBranchModal(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>{editingBranch ? 'Edit Branch & Order Prefix' : 'Add Branch'}</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setShowBranchModal(false)}>
                Close
              </button>
            </div>
            <form onSubmit={saveBranch} className="form-grid">
              <div className="form-field">
                <label>Branch Name *</label>
                <input
                  className="input"
                  required
                  value={branchForm.name}
                  onChange={(e) => setBranchForm({ ...branchForm, name: e.target.value })}
                  placeholder="e.g. Chennai Main Branch"
                />
              </div>
              <div className="form-field">
                <label>Order ID Prefix *</label>
                <input
                  className="input"
                  required
                  maxLength={20}
                  style={{ textTransform: 'uppercase', fontFamily: 'Consolas, monospace', fontWeight: 700 }}
                  value={branchForm.order_prefix}
                  onChange={(e) =>
                    setBranchForm({
                      ...branchForm,
                      order_prefix: e.target.value.toUpperCase().replace(/[^A-Z0-9_-]/g, ''),
                    })
                  }
                  placeholder="e.g. CHN, MDU, SUW"
                />
                <span style={{ fontSize: 11.5, color: 'var(--muted)' }}>
                  Sample ID: <strong>{branchForm.order_prefix || 'PREFIX'}-{yearNow}-0001</strong>
                </span>
              </div>
              <div className="form-field">
                <label>Branch Code (Optional)</label>
                <input
                  className="input"
                  maxLength={40}
                  style={{ textTransform: 'uppercase', fontFamily: 'Consolas, monospace' }}
                  value={branchForm.branch_code}
                  onChange={(e) =>
                    setBranchForm({
                      ...branchForm,
                      branch_code: e.target.value.toUpperCase().replace(/[^A-Z0-9_-]/g, ''),
                    })
                  }
                  placeholder="e.g. BR-01, CHN-NORTH"
                />
              </div>
              <div className="form-field">
                <label>City / Area</label>
                <input
                  className="input"
                  value={branchForm.city}
                  onChange={(e) => setBranchForm({ ...branchForm, city: e.target.value })}
                  placeholder="e.g. Chennai, Madurai, Coimbatore"
                />
              </div>
              <div className="form-field">
                <label>Branch Manager / In-Charge</label>
                <input
                  className="input"
                  value={branchForm.manager_name}
                  onChange={(e) => setBranchForm({ ...branchForm, manager_name: e.target.value })}
                  placeholder="Manager or contact person name"
                />
              </div>
              <div className="form-field">
                <label>Phone</label>
                <input
                  className="input"
                  value={branchForm.phone}
                  onChange={(e) => setBranchForm({ ...branchForm, phone: e.target.value })}
                  placeholder="Branch contact number"
                />
              </div>
              <div className="form-field">
                <label>Email (Optional)</label>
                <input
                  className="input"
                  type="email"
                  value={branchForm.email}
                  onChange={(e) => setBranchForm({ ...branchForm, email: e.target.value })}
                  placeholder="branch@woodcraft.in"
                />
              </div>
              <div className="form-field">
                <label>Sort Order</label>
                <input
                  className="input"
                  type="number"
                  min={0}
                  value={branchForm.sort_order}
                  onChange={(e) => setBranchForm({ ...branchForm, sort_order: e.target.value })}
                />
              </div>
              <div className="form-field full">
                <label>Address</label>
                <input
                  className="input"
                  value={branchForm.address}
                  onChange={(e) => setBranchForm({ ...branchForm, address: e.target.value })}
                  placeholder="Full branch street address"
                />
              </div>
              <div className="form-field full">
                <label style={{ display: 'flex', alignItems: 'center', gap: 8, cursor: 'pointer', color: 'var(--text)' }}>
                  <input
                    type="checkbox"
                    checked={branchForm.is_active}
                    onChange={(e) => setBranchForm({ ...branchForm, is_active: e.target.checked })}
                  />
                  Active (selectable in Sales App Order Form)
                </label>
              </div>
              <div className="form-field full" style={{ flexDirection: 'row', justifyContent: 'flex-end', gap: 10 }}>
                <button type="button" className="btn btn-outline" onClick={() => setShowBranchModal(false)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary" disabled={branchSaving}>
                  {branchSaving ? 'Saving...' : editingBranch ? 'Update Branch' : 'Create Branch'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* ADD CUSTOM FIELD MODAL */}
      {showFieldModal && (
        <div className="modal-backdrop" onClick={() => setShowFieldModal(false)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>Add Order Form Label / Field</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setShowFieldModal(false)}>
                Close
              </button>
            </div>
            <form onSubmit={addCustomField} className="form-grid">
              <div className="form-field full">
                <label>Field Label (shown on Sales Order Form) *</label>
                <input
                  className="input"
                  required
                  value={customFieldForm.label}
                  onChange={(e) => setCustomFieldForm({ ...customFieldForm, label: e.target.value })}
                  placeholder="e.g. Glass Type, Lock Model, Opening Side, Site Floor"
                />
              </div>
              <div className="form-field">
                <label>Input Type</label>
                <select
                  className="select"
                  value={customFieldForm.field_type}
                  onChange={(e) => setCustomFieldForm({ ...customFieldForm, field_type: e.target.value })}
                >
                  {FIELD_TYPES.map((t) => (
                    <option key={t.value} value={t.value}>
                      {t.label}
                    </option>
                  ))}
                </select>
              </div>
              <div className="form-field">
                <label>Form Section</label>
                <select
                  className="select"
                  value={customFieldForm.scope}
                  onChange={(e) => setCustomFieldForm({ ...customFieldForm, scope: e.target.value })}
                >
                  <option value="job">Job Spec (Per Door / Window / Job)</option>
                  <option value="order">Order Info (Shared for Entire Order)</option>
                </select>
              </div>
              {customFieldForm.field_type === 'select' && (
                <div className="form-field full">
                  <label>Select Box Values (one per line or comma separated)</label>
                  <textarea
                    className="textarea"
                    rows={4}
                    value={customFieldForm.optionsText}
                    onChange={(e) => setCustomFieldForm({ ...customFieldForm, optionsText: e.target.value })}
                    placeholder={'Clear Glass\nFrosted Glass\nToughened Etched Glass'}
                  />
                </div>
              )}
              <div className="form-field">
                <label>Default Value (Optional)</label>
                <input
                  className="input"
                  value={customFieldForm.default_value}
                  onChange={(e) => setCustomFieldForm({ ...customFieldForm, default_value: e.target.value })}
                />
              </div>
              <div className="form-field">
                <label>Placeholder (Optional)</label>
                <input
                  className="input"
                  value={customFieldForm.placeholder}
                  onChange={(e) => setCustomFieldForm({ ...customFieldForm, placeholder: e.target.value })}
                />
              </div>
              <div className="form-field full" style={{ display: 'flex', flexDirection: 'row', gap: 18, flexWrap: 'wrap' }}>
                <label style={{ display: 'flex', alignItems: 'center', gap: 6, cursor: 'pointer', color: 'var(--text)' }}>
                  <input
                    type="checkbox"
                    checked={customFieldForm.is_required}
                    onChange={(e) => setCustomFieldForm({ ...customFieldForm, is_required: e.target.checked })}
                  />
                  Required
                </label>
                <label style={{ display: 'flex', alignItems: 'center', gap: 6, cursor: 'pointer', color: 'var(--text)' }}>
                  <input
                    type="checkbox"
                    checked={customFieldForm.is_active}
                    onChange={(e) => setCustomFieldForm({ ...customFieldForm, is_active: e.target.checked })}
                  />
                  Active in Order Form
                </label>
                <label style={{ display: 'flex', alignItems: 'center', gap: 6, cursor: 'pointer', color: 'var(--text)' }}>
                  <input
                    type="checkbox"
                    checked={customFieldForm.show_in_workshop}
                    onChange={(e) => setCustomFieldForm({ ...customFieldForm, show_in_workshop: e.target.checked })}
                  />
                  Show in Workshop Sheet
                </label>
              </div>
              <div className="form-field full" style={{ flexDirection: 'row', justifyContent: 'flex-end', gap: 10 }}>
                <button type="button" className="btn btn-outline" onClick={() => setShowFieldModal(false)}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-primary">
                  Add Field
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* INLINE OPTIONS EDITOR MODAL */}
      {editingOptionsFieldKey && (
        <div className="modal-backdrop" onClick={() => setEditingOptionsFieldKey(null)}>
          <div className="modal" onClick={(e) => e.stopPropagation()}>
            <div className="modal-header">
              <h3>Edit Select Box Values</h3>
              <button className="btn btn-outline btn-sm" onClick={() => setEditingOptionsFieldKey(null)}>
                Close
              </button>
            </div>
            <div className="form-grid">
              <div className="form-field full">
                <label>Values (one per line or comma separated)</label>
                <textarea
                  className="textarea"
                  rows={6}
                  value={optionsModalText}
                  onChange={(e) => setOptionsModalText(e.target.value)}
                />
              </div>
              <div className="form-field full" style={{ flexDirection: 'row', justifyContent: 'flex-end', gap: 10 }}>
                <button type="button" className="btn btn-outline" onClick={() => setEditingOptionsFieldKey(null)}>
                  Cancel
                </button>
                <button type="button" className="btn btn-primary" onClick={saveFieldOptionsModal}>
                  Apply Options
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
