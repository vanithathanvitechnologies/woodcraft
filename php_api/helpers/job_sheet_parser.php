<?php

require_once __DIR__ . '/../routes/master_settings.php';

function normalizeParsedDateToIsoPhp(string $raw): ?string {
    $s = trim($raw);
    if ($s === '') return null;
    if (preg_match('/(\d{4})-(\d{1,2})-(\d{1,2})/', $s, $m)) {
        $y = (int)$m[1];
        $mo = (int)$m[2];
        $d = (int)$m[3];
        if (checkdate($mo, $d, $y)) {
            return sprintf('%04d-%02d-%02d', $y, $mo, $d);
        }
    }
    if (preg_match('/(\d{1,2})[.\/-](\d{1,2})[.\/-](\d{2,4})/', $s, $m)) {
        $d = (int)$m[1];
        $mo = (int)$m[2];
        $y = (int)$m[3];
        if ($y < 100) $y += 2000;
        if (checkdate($mo, $d, $y)) {
            return sprintf('%04d-%02d-%02d', $y, $mo, $d);
        }
    }
    $ts = @strtotime($s);
    if ($ts !== false) {
        return date('Y-m-d', $ts);
    }
    return null;
}

function decodePdfLiteralStringPhp(string $raw): string {
    $out = '';
    $len = strlen($raw);
    for ($i = 0; $i < $len; $i++) {
        $ch = $raw[$i];
        if ($ch === '\\' && $i + 1 < $len) {
            $next = $raw[++$i];
            if ($next === 'n') {
                $out .= "\n";
            } elseif ($next === 'r') {
                $out .= "\r";
            } elseif ($next === 't') {
                $out .= "\t";
            } elseif ($next === 'b') {
                $out .= "\x08";
            } elseif ($next === 'f') {
                $out .= "\x0C";
            } elseif ($next === '(' || $next === ')' || $next === '\\') {
                $out .= $next;
            } elseif (ctype_digit($next) && $next >= '0' && $next <= '7') {
                $oct = $next;
                for ($k = 0; $k < 2 && $i + 1 < $len; $k++) {
                    $peek = $raw[$i + 1];
                    if ($peek >= '0' && $peek <= '7') {
                        $oct .= $peek;
                        $i++;
                    } else {
                        break;
                    }
                }
                $out .= chr(octdec($oct));
            } else {
                $out .= $next;
            }
        } else {
            $out .= $ch;
        }
    }
    if (substr($out, 0, 2) === "\xFE\xFF") {
        $conv = @mb_convert_encoding(substr($out, 2), 'UTF-8', 'UTF-16BE');
        if ($conv !== false) return $conv;
    }
    return $out;
}

function decodePdfHexStringPhp(string $hex): string {
    $clean = preg_replace('/[^0-9A-Fa-f]/', '', $hex);
    if ($clean === '') return '';
    if (strlen($clean) % 2 === 1) {
        $clean .= '0';
    }
    $bin = @hex2bin($clean);
    if ($bin === false) return '';
    if (substr($bin, 0, 2) === "\xFE\xFF") {
        $conv = @mb_convert_encoding(substr($bin, 2), 'UTF-8', 'UTF-16BE');
        if ($conv !== false) return $conv;
    }
    // Check if UTF-16BE without BOM (alternating null bytes on ASCII)
    if (strlen($bin) >= 4 && strlen($bin) % 2 === 0 && $bin[0] === "\x00" && $bin[2] === "\x00") {
        $conv = @mb_convert_encoding($bin, 'UTF-8', 'UTF-16BE');
        if ($conv !== false) return $conv;
    }
    return preg_replace('/[^\x09\x0A\x0D\x20-\x7E]/', ' ', $bin);
}

function extractTextFromPdfContentStreamPhp(string $stream): string {
    $lines = [];
    // Split on BT ... ET text blocks if present, otherwise inspect whole stream
    if (preg_match_all('/BT(.*?)ET/s', $stream, $blocks) && !empty($blocks[1])) {
        $chunks = $blocks[1];
    } else {
        $chunks = [$stream];
    }

    foreach ($chunks as $chunk) {
        $cur = '';
        // Match PDF literal (...) or hex <...> followed by Tj / TJ / ' / "
        if (preg_match_all('/(\((?:\\\\.|[^\\\\()])*\)|<([0-9A-Fa-f\s]+)>|\[(.*?)\])\s*(Tj|TJ|\'|")/s', $chunk, $ops, PREG_SET_ORDER)) {
            foreach ($ops as $op) {
                $token = $op[1];
                $operator = $op[4];
                if ($operator === 'TJ' && strlen($token) >= 2 && $token[0] === '[') {
                    $inner = substr($token, 1, -1);
                    if (preg_match_all('/(\((?:\\\\.|[^\\\\()])*\)|<[0-9A-Fa-f\s]+>|-?\d+(?:\.\d+)?)/s', $inner, $parts)) {
                        foreach ($parts[1] as $p) {
                            if ($p[0] === '(') {
                                $cur .= decodePdfLiteralStringPhp(substr($p, 1, -1));
                            } elseif ($p[0] === '<') {
                                $cur .= decodePdfHexStringPhp(substr($p, 1, -1));
                            } elseif (is_numeric($p) && (float)$p < -120) {
                                $cur .= ' ';
                            }
                        }
                    }
                    $cur .= "\n";
                } elseif ($token[0] === '(') {
                    $cur .= decodePdfLiteralStringPhp(substr($token, 1, -1)) . "\n";
                } elseif ($token[0] === '<') {
                    $cur .= decodePdfHexStringPhp(substr($token, 1, -1)) . "\n";
                }
            }
        }
        if (trim($cur) !== '') {
            $lines[] = trim($cur);
        }
    }
    return implode("\n", $lines);
}

function extractPdfTextPurePhp(string $binary): string {
    if ($binary === '') return '';
    $texts = [];

    if (preg_match_all('/<<(.*?)>>\s*stream\r?\n(.*?)\r?\n?endstream/s', $binary, $matches, PREG_SET_ORDER)) {
        foreach ($matches as $m) {
            $dict = $m[1];
            $streamData = $m[2];
            $decoded = $streamData;
            if (stripos($dict, '/FlateDecode') !== false && function_exists('gzuncompress')) {
                $try = @gzuncompress($streamData);
                if ($try === false && function_exists('gzinflate')) {
                    $try = @gzinflate($streamData);
                    if ($try === false && strlen($streamData) > 2) {
                        $try = @gzinflate(substr($streamData, 2));
                    }
                }
                if ($try !== false) {
                    $decoded = $try;
                }
            }
            if (strpos($decoded, 'Tj') !== false || strpos($decoded, 'TJ') !== false || strpos($decoded, 'BT') !== false) {
                $t = extractTextFromPdfContentStreamPhp($decoded);
                if (trim($t) !== '') {
                    $texts[] = $t;
                }
            }
        }
    }

    if (empty($texts) && strpos($binary, 'BT') !== false) {
        $t = extractTextFromPdfContentStreamPhp($binary);
        if (trim($t) !== '') {
            $texts[] = $t;
        }
    }

    return trim(implode("\n", $texts));
}

function tryCommandTextExtractPhp(string $cmd): string {
    if (!function_exists('shell_exec')) {
        return '';
    }
    $disabled = strtolower((string)ini_get('disable_functions'));
    if (strpos($disabled, 'shell_exec') !== false) {
        return '';
    }
    $out = @shell_exec($cmd);
    return is_string($out) ? trim($out) : '';
}

function extractTextWithSystemToolsPhp(string $filePath, string $ext): string {
    $safePath = escapeshellarg($filePath);
    if ($ext === 'pdf') {
        $which = PHP_OS_FAMILY === 'Windows' ? 'where pdftotext 2>nul' : 'command -v pdftotext 2>/dev/null';
        if (tryCommandTextExtractPhp($which) !== '') {
            $txt = tryCommandTextExtractPhp("pdftotext -layout $safePath - 2>/dev/null");
            if ($txt !== '') return $txt;
        }
        $bytes = @file_get_contents($filePath);
        if (is_string($bytes)) {
            return extractPdfTextPurePhp($bytes);
        }
        return '';
    }

    if (in_array($ext, ['jpg', 'jpeg', 'png', 'webp', 'bmp', 'tif', 'tiff'], true)) {
        $which = PHP_OS_FAMILY === 'Windows' ? 'where tesseract 2>nul' : 'command -v tesseract 2>/dev/null';
        if (tryCommandTextExtractPhp($which) !== '') {
            $errRedir = PHP_OS_FAMILY === 'Windows' ? '2>nul' : '2>/dev/null';
            $txt = tryCommandTextExtractPhp("tesseract $safePath stdout --psm 6 $errRedir");
            if ($txt !== '') return $txt;
        }
        return '';
    }

    if (in_array($ext, ['txt', 'csv', 'json', 'md'], true)) {
        $raw = @file_get_contents($filePath);
        return is_string($raw) ? trim($raw) : '';
    }

    return '';
}

function matchBestOptionPhp(string $candidate, array $options, string $fallback = ''): string {
    $c = trim($candidate);
    if ($c === '') return $fallback;
    $cLow = strtolower($c);
    foreach ($options as $opt) {
        $o = trim((string)$opt);
        if (strtolower($o) === $cLow) return $o;
    }
    foreach ($options as $opt) {
        $o = trim((string)$opt);
        $oLow = strtolower($o);
        if ($oLow !== '' && (strpos($cLow, $oLow) !== false || strpos($oLow, $cLow) !== false)) {
            return $o;
        }
    }
    // Token similarity for short specs like "5x3" -> "5 x 3 inch" or "Burma" -> "Burma Teak"
    $cNorm = preg_replace('/[^a-z0-9]/', '', $cLow);
    foreach ($options as $opt) {
        $o = trim((string)$opt);
        $oNorm = preg_replace('/[^a-z0-9]/', '', strtolower($o));
        if ($cNorm !== '' && $oNorm !== '' && (strpos($oNorm, $cNorm) !== false || strpos($cNorm, $oNorm) !== false)) {
            return $o;
        }
    }
    return $fallback !== '' ? $fallback : $c;
}

function parseJobBlockHeuristicPhp(string $block, array $masterSettings): array {
    $categories = $masterSettings['categories'] ?? ['Door', 'Window', 'Wood Frames', 'Hard Wood'];
    $selectMasters = $masterSettings['select_masters'] ?? [];
    $fields = $masterSettings['order_form_fields'] ?? [];

    $frameOpts = $selectMasters['frame_sections'] ?? DEFAULT_FRAME_SECTIONS;
    $thickOpts = $selectMasters['door_thicknesses'] ?? DEFAULT_DOOR_THICKNESSES;
    $leafOpts = $selectMasters['leaf_types'] ?? DEFAULT_LEAF_TYPES;
    $woodOpts = $selectMasters['wood_species'] ?? array_map(fn($w) => $w['name'], WOOD_SPECIES);
    $polishOpts = $selectMasters['polish_shades'] ?? array_map(fn($p) => $p['name'], POLISH_SHADES);

    $low = strtolower($block);

    // 1. Category
    $category = '';
    if (preg_match('/(?:woodwork\s*type|category|item\s*type|product)\s*[:\-]\s*([^\r\n]+)/i', $block, $m)) {
        $category = matchBestOptionPhp($m[1], $categories, '');
    }
    if ($category === '') {
        foreach ($categories as $cat) {
            if (preg_match('/\b' . preg_quote(strtolower((string)$cat), '/') . '\b/i', $low)) {
                $category = (string)$cat;
                break;
            }
        }
    }
    if ($category === '') {
        if (strpos($low, 'window') !== false || strpos($low, 'ventilator') !== false || strpos($low, 'shutter') !== false || mb_strpos($block, 'ஜன்னல்') !== false || mb_strpos($block, 'லூவர்') !== false) {
            $category = matchBestOptionPhp('Window', $categories, 'Window');
        } elseif (strpos($low, 'nilai') !== false || strpos($low, 'chowkhat') !== false || strpos($low, 'wood frame') !== false || mb_strpos($block, 'நிலை') !== false) {
            $category = matchBestOptionPhp('Wood Frames', $categories, 'Wood Frames');
        } elseif (strpos($low, 'hard wood') !== false || strpos($low, 'timber') !== false) {
            $category = matchBestOptionPhp('Hard Wood', $categories, 'Hard Wood');
        } elseif (mb_strpos($block, 'டோர்') !== false || mb_strpos($block, 'கதவு') !== false) {
            $category = matchBestOptionPhp('Door', $categories, 'Door');
        } else {
            $category = (string)($categories[0] ?? 'Door');
        }
    }

    // 2. Dimensions (Width x Height in inches or feet)
    $width = null;
    $height = null;
    if (preg_match('/(?:exact\s*)?width\s*[:\-]\s*(\d+(?:\.\d+)?)\s*(ft|feet|\'|in|inch|inches|")?/i', $block, $mw)) {
        $val = (float)$mw[1];
        $unit = strtolower((string)($mw[2] ?? ''));
        if ($unit === 'ft' || $unit === 'feet' || $unit === "'") $val *= 12.0;
        $width = round($val, 2);
    }
    if (preg_match('/(?:exact\s*)?height\s*[:\-]\s*(\d+(?:\.\d+)?)\s*(ft|feet|\'|in|inch|inches|")?/i', $block, $mh)) {
        $val = (float)$mh[1];
        $unit = strtolower((string)($mh[2] ?? ''));
        if ($unit === 'ft' || $unit === 'feet' || $unit === "'") $val *= 12.0;
        $height = round($val, 2);
    }
    if ($width === null || $height === null) {
        if (preg_match('/(\d+(?:\.\d+)?)\s*(?:"|in|inch|inches|\'|ft|feet)?\s*(?:w\b)?\s*[x×*]\s*(\d+(?:\.\d+)?)\s*(?:"|in|inch|inches|\'|ft|feet)?\s*(?:h\b)?/i', $block, $md)) {
            $fullDim = strtolower($md[0]);
            $wVal = (float)$md[1];
            $hVal = (float)$md[2];
            if (strpos($fullDim, 'ft') !== false || strpos($fullDim, 'feet') !== false || strpos($fullDim, "'") !== false) {
                $wVal *= 12.0;
                $hVal *= 12.0;
            }
            $width = $width ?? round($wVal, 2);
            $height = $height ?? round($hVal, 2);
        }
    }
    $width = $width ?? 42.0;
    $height = $height ?? ($category === 'Window' ? 48.0 : 84.0);

    // 3. Frame Section
    $frameSection = '';
    if (preg_match('/frame\s*(?:section|size)?\s*[:\-]\s*([^\r\n]+)/i', $block, $mf)) {
        $frameSection = matchBestOptionPhp($mf[1], $frameOpts, trim($mf[1]));
    }
    if ($frameSection === '') {
        foreach ($frameOpts as $opt) {
            $oNorm = preg_replace('/\s+/', '', strtolower((string)$opt));
            $bNorm = preg_replace('/\s+/', '', $low);
            $short = str_replace('inch', '', $oNorm);
            if ($short !== '' && strpos($bNorm, $short) !== false) {
                $frameSection = (string)$opt;
                break;
            }
        }
    }
    if ($frameSection === '') {
        $frameSection = (string)($frameOpts[0] ?? '5 x 3.5 inch');
    }

    // 4. Door Thickness
    $doorThickness = '';
    if (preg_match('/(?:door\s*)?thickness\s*[:\-]\s*([^\r\n]+)/i', $block, $mt)) {
        $doorThickness = matchBestOptionPhp($mt[1], $thickOpts, trim($mt[1]));
    }
    if ($doorThickness === '') {
        foreach ($thickOpts as $opt) {
            if (preg_match('/(\d+(?:\.\d+)?)\s*(?:inch|mm)/i', (string)$opt, $om)) {
                if (stripos($block, $om[1]) !== false && (stripos($block, 'mm') !== false || stripos($block, 'thick') !== false)) {
                    $doorThickness = (string)$opt;
                    break;
                }
            }
        }
    }
    if ($doorThickness === '') {
        $doorThickness = (string)($thickOpts[min(2, max(0, count($thickOpts) - 1))] ?? '1.75 inch (45mm)');
    }

    // 5. Leaf Type
    $leafType = '';
    if (preg_match('/leaf\s*type\s*[:\-]\s*([^\r\n]+)/i', $block, $ml)) {
        $leafType = matchBestOptionPhp($ml[1], $leafOpts, trim($ml[1]));
    }
    if ($leafType === '') {
        foreach ($leafOpts as $opt) {
            if (stripos($block, (string)$opt) !== false) {
                $leafType = (string)$opt;
                break;
            }
        }
    }
    if ($leafType === '') {
        $leafType = (strpos($low, 'double') !== false)
            ? matchBestOptionPhp('Double Leaf', $leafOpts, 'Double Leaf')
            : (string)($leafOpts[0] ?? 'Single Leaf');
    }

    // 6. Wood Species (supports Tamil: தேக்கு, பர்மா தேக்கு, நிலம்பூர் தேக்கு, வேங்கை)
    $woodSpecies = '';
    if (preg_match('/(?:wood\s*(?:species|type)?|மரம்)\s*[:\-]\s*([^\r\n]+)/iu', $block, $mw2)) {
        $woodSpecies = matchBestOptionPhp($mw2[1], $woodOpts, trim($mw2[1]));
    }
    if ($woodSpecies === '') {
        if (mb_strpos($block, 'நிலம்பூர்') !== false) {
            $woodSpecies = matchBestOptionPhp('Nilambur Teak', $woodOpts, 'Nilambur Teak');
        } elseif (mb_strpos($block, 'வேங்கை') !== false) {
            $woodSpecies = matchBestOptionPhp('Vengai Wood', $woodOpts, 'Vengai Wood');
        } elseif (mb_strpos($block, 'தேக்கு') !== false) {
            $woodSpecies = matchBestOptionPhp('Burma Teak', $woodOpts, 'Burma Teak');
        }
    }
    if ($woodSpecies === '') {
        foreach ($woodOpts as $opt) {
            if (stripos($block, (string)$opt) !== false) {
                $woodSpecies = (string)$opt;
                break;
            }
        }
    }
    if ($woodSpecies === '') {
        $woodSpecies = matchBestOptionPhp($block, $woodOpts, (string)($woodOpts[0] ?? 'Burma Teak'));
    }

    // 7. Polish Shade / Sealer (supports Tamil: சீலர் / பாலிஷ்)
    $polishShade = '';
    if (preg_match('/(?:(?:color\s*\/\s*)?polish(?:\s*shade)?|சீலர்\s*\/\s*பாலிஷ்|பாலிஷ்)\s*[:\-]\s*([^\r\n]+)/iu', $block, $mp)) {
        $rawPol = trim($mp[1]);
        $polishShade = (stripos($rawPol, 'sealer') !== false || mb_strpos($rawPol, 'சீலர்') !== false)
            ? 'Sealer'
            : matchBestOptionPhp($rawPol, $polishOpts, $rawPol);
    }
    if ($polishShade === '' && (stripos($block, 'sealer') !== false || mb_strpos($block, 'சீலர்') !== false)) {
        $polishShade = 'Sealer';
    }
    if ($polishShade === '') {
        foreach ($polishOpts as $opt) {
            if (stripos($block, (string)$opt) !== false) {
                $polishShade = (string)$opt;
                break;
            }
        }
    }
    if ($polishShade === '') {
        $polishShade = (string)($polishOpts[0] ?? 'Natural Teak Matte');
    }

    // 8. Carving, Hardware, Qty, Notes
    $carving = '';
    if (preg_match('/carving(?:\s*pattern)?\s*[:\-]\s*([^\r\n]+)/i', $block, $mc)) {
        $carving = trim($mc[1]);
    }
    $hardware = '';
    if (preg_match('/(?:hardware(?:\s*(?:&|and)\s*cutouts)?|grill(?:\s*model)?)\s*[:\-]\s*([^\r\n]+)/i', $block, $mhw)) {
        $hardware = trim($mhw[1]);
    }
    $qty = 1;
    if (preg_match('/(?:qty|quantity|எண்ணிக்கை)\s*[:\-]?\s*(\d+)/iu', $block, $mq)) {
        $qty = max(1, (int)$mq[1]);
    } elseif (preg_match('/(\d+)\s*(?:nos|units?|pcs|pieces?)\b/i', $block, $mq2)) {
        $qty = max(1, (int)$mq2[1]);
    } elseif (preg_match('/\(\s*(\d{1,2})\s*\)\s*(?:->|=>|→|$)/u', $block, $mq3)) {
        $qty = max(1, (int)$mq3[1]);
    }
    $notes = '';
    if (preg_match('/(?:workshop\s*notes|custom\s*notes|notes|remarks|குறிப்பு)\s*[:\-]\s*([^\r\n]+)/iu', $block, $mn)) {
        $notes = trim($mn[1]);
    }

    // 9. Match any custom Admin-configured labels (`Label: Value`)
    $customFields = [];
    foreach ($fields as $f) {
        if (empty($f['is_active']) || !empty($f['is_system']) || ($f['scope'] ?? 'job') !== 'job') {
            continue;
        }
        $lbl = trim((string)($f['label'] ?? ''));
        $fKey = (string)($f['field_key'] ?? '');
        if ($lbl === '' || $fKey === '') continue;

        if (preg_match('/' . preg_quote($lbl, '/') . '\s*[:\-]\s*([^\r\n]+)/i', $block, $mcf)) {
            $val = trim($mcf[1]);
            if (($f['field_type'] ?? '') === 'select' && !empty($f['options'])) {
                $val = matchBestOptionPhp($val, $f['options'], $val);
            }
            if ($val !== '') {
                $customFields[] = [
                    'field_key' => $fKey,
                    'label' => $lbl,
                    'value' => $val,
                    'show_in_workshop' => !isset($f['show_in_workshop']) || !empty($f['show_in_workshop']),
                ];
            }
        }
    }

    return [
        'woodwork_category' => $category,
        'width_inches' => $width,
        'height_inches' => $height,
        'frame_section' => $frameSection,
        'door_thickness' => $doorThickness,
        'leaf_type' => $leafType,
        'wood_species' => $woodSpecies,
        'polish_shade' => $polishShade,
        'carving_pattern' => $carving,
        'hardware' => $hardware,
        'quantity' => $qty,
        'custom_notes' => $notes,
        'custom_fields' => $customFields,
    ];
}

function parseJobSheetTextHeuristicPhp(string $rawText, array $masterSettings): array {
    $text = str_replace(["\r\n", "\r"], "\n", trim($rawText));
    $branches = $masterSettings['branches'] ?? [];
    $selectMasters = $masterSettings['select_masters'] ?? [];
    $fields = $masterSettings['order_form_fields'] ?? [];
    $priorities = $selectMasters['priorities'] ?? DEFAULT_PRIORITIES;

    // 1. Customer Name (English + Tamil பெயர்)
    $custName = '';
    if (preg_match('/(?:customer\s*name|client\s*name|party\s*name|customer|name|பெயர்)\s*[:\-]\s*([^\n]+)/iu', $text, $m)) {
        $cand = trim($m[1]);
        if ($cand !== '' && $cand !== '-' && stripos($cand, 'protected') === false) {
            $cand = preg_replace('/\s+(?:mobile|phone|ph|ஊர்|செல்)\s*[:\-].*$/iu', '', $cand);
            $cand = preg_replace('/\s*\+?91?[\s\-]*[6-9]\d{9}\b.*$/', '', (string)$cand);
            $custName = trim((string)$cand);
        }
    }

    // 2. Customer Mobile (10-digit Indian number, supports Tamil செல் நம்பர் & numbers starting with 91 like 9176259003)
    $custMobile = '';
    if (preg_match('/(?:mobile|phone|whatsapp|contact|ph|mob|செல்\s*நம்பர்)(?:\s*no\.?|\s*number)?\s*[:\-]?\s*(\+?[\d\s\-]{10,16})/iu', $text, $mm)) {
        $digits = preg_replace('/\D/', '', $mm[1]);
        if (strlen($digits) === 12 && strpos($digits, '91') === 0) {
            $custMobile = substr($digits, 2);
        } elseif (strlen($digits) >= 10) {
            $custMobile = substr($digits, 0, 10);
        }
    }
    if ($custMobile === '' && preg_match('/\b(?:\+91[\s\-]?)?([6-9]\d{9})\b/', $text, $mm2)) {
        $custMobile = $mm2[1];
    }

    // 3. Delivery Address (English + Tamil ஊர்)
    $custAddress = '';
    if (preg_match('/(?:delivery\s*address|site\s*address|address|ஊர்)\s*[:\-]\s*([^\n]+)/iu', $text, $ma)) {
        $addr = trim($ma[1]);
        if ($addr !== '-' && strtolower($addr) !== 'n/a') {
            $custAddress = $addr;
        }
    }

    // 3b. Paper Order No (e.g., ஆர்டர் எண்: CHR1-107)
    $paperOrderNo = '';
    if (preg_match('/(?:paper\s*order\s*no|order\s*no\.?|ஆர்டர்\s*எண்)\s*[:\-]\s*([A-Za-z0-9\-\/]+)/iu', $text, $mpo)) {
        $paperOrderNo = trim($mpo[1]);
    }

    // 4. Branch (also check prefix of Paper Order No like CHR1-107)
    $branchId = null;
    $branchName = '';
    if (preg_match('/branch\s*[:\-]\s*([^\n]+)/i', $text, $mb)) {
        $bHint = strtolower(trim($mb[1]));
        foreach ($branches as $b) {
            $bn = strtolower(trim((string)($b['name'] ?? '')));
            $bp = strtolower(trim((string)($b['order_prefix'] ?? '')));
            if (($bn !== '' && (strpos($bHint, $bn) !== false || strpos($bn, $bHint) !== false)) ||
                ($bp !== '' && strpos($bHint, $bp) !== false)) {
                $branchId = (int)$b['id'];
                $branchName = (string)$b['name'];
                break;
            }
        }
    }
    if ($branchId === null) {
        foreach ($branches as $b) {
            $bn = trim((string)($b['name'] ?? ''));
            $bp = trim((string)($b['order_prefix'] ?? ''));
            if (($bn !== '' && stripos($text, $bn) !== false) ||
                ($bp !== '' && ($paperOrderNo !== '' && stripos($paperOrderNo, $bp) === 0)) ||
                ($bp !== '' && preg_match('/\b' . preg_quote($bp, '/') . '-\d{2,4}/i', $text))) {
                $branchId = (int)$b['id'];
                $branchName = $bn;
                break;
            }
        }
    }

    // 5. Delivery Date (English + Tamil டெலிவரி தேதி)
    $deliveryDate = '';
    if (preg_match('/(?:expected\s*delivery(?:\s*date)?|target\s*delivery|delivery\s*date|delivery|டெலிவரி\s*தேதி)\s*[:\-]\s*([^\n(]+)/iu', $text, $md)) {
        $iso = normalizeParsedDateToIsoPhp($md[1]);
        if ($iso !== null) {
            $deliveryDate = $iso;
        }
    }

    // 6. Priority
    $priority = (string)($priorities[0] ?? 'Normal');
    if (preg_match('/priority\s*[:\-]\s*([^\n)]+)/i', $text, $mpr)) {
        $priority = matchBestOptionPhp($mpr[1], $priorities, $priority);
    } else {
        foreach ($priorities as $p) {
            if (preg_match('/\b' . preg_quote((string)$p, '/') . '\b/i', $text)) {
                $priority = (string)$p;
                break;
            }
        }
    }

    // 7. Production Place (English + Tamil தயாரிக்கும் இடம்)
    $productionPlace = '';
    if (preg_match('/(?:production\s*place|தயாரிக்கும்\s*இடம்)\s*[:\-]\s*([^\n]+)/iu', $text, $mpl)) {
        $productionPlace = trim($mpl[1]);
    }

    // 7b. Common Grill Model & Order Notes (குறிப்பு / Grill)
    $grillModel = '';
    if (preg_match('/(?:grill(?:\s*model)?|\d+\s*mm\s*grill[^\n]*)/iu', $text, $mgr)) {
        $grillModel = trim($mgr[0]);
    }
    $orderNotes = '';
    if (preg_match('/(?:order\s*notes|குறிப்பு)\s*[:\-]\s*([^\n]+)/iu', $text, $mon)) {
        $orderNotes = trim($mon[1]);
    }

    // 8. Order-level custom fields
    $orderCustomFields = [];
    foreach ($fields as $f) {
        if (empty($f['is_active']) || !empty($f['is_system']) || ($f['scope'] ?? 'job') !== 'order') {
            continue;
        }
        $lbl = trim((string)($f['label'] ?? ''));
        $fKey = (string)($f['field_key'] ?? '');
        if ($lbl === '' || $fKey === '') continue;
        if (preg_match('/' . preg_quote($lbl, '/') . '\s*[:\-]\s*([^\n]+)/i', $text, $mcf)) {
            $val = trim($mcf[1]);
            if (($f['field_type'] ?? '') === 'select' && !empty($f['options'])) {
                $val = matchBestOptionPhp($val, $f['options'], $val);
            }
            if ($val !== '') {
                $orderCustomFields[] = [
                    'field_key' => $fKey,
                    'label' => $lbl,
                    'value' => $val,
                    'show_in_workshop' => !isset($f['show_in_workshop']) || !empty($f['show_in_workshop']),
                ];
            }
        }
    }

    // 9. Split into Job blocks
    $jobBlocks = [];
    // Strategy A: Explicit Job #N / Item #N headers
    if (preg_match_all('/(?:^|\n)\s*(?:job|item)\s*#?\s*\d+[\s:.\-]*(.*?)(?=(?:\n\s*(?:job|item)\s*#?\s*\d+[\s:.\-])|\z)/is', $text, $jm) && count($jm[0]) >= 1) {
        foreach ($jm[0] as $jb) {
            if (trim($jb) !== '') $jobBlocks[] = trim($jb);
        }
    }
    // Strategy B: Multiple dimension lines (numbered or unnumbered, e.g. "72\"x60\" Window (1)" or "1. Door 42x84 Qty 2")
    if (count($jobBlocks) <= 1) {
        $dimLines = [];
        foreach (explode("\n", $text) as $line) {
            $tLine = trim($line);
            if ($tLine === '') continue;
            if (preg_match('/(?:\d{2,3}\s*(?:"|in|\')?\s*[x×*]\s*\d{2,3})|^(?:\d+[.)]|[\-\*•])\s+.*?(?:door|window|frame|teak|qty|ஜன்னல்|டோர்|நிலை)/iu', $tLine)) {
                $dimLines[] = $tLine;
            }
        }
        if (count($dimLines) >= 2) {
            $jobBlocks = $dimLines;
        }
    }
    // Strategy C: Multiple "Woodwork Type:" / "Category:" blocks
    if (count($jobBlocks) <= 1 && preg_match_all('/(?:woodwork\s*type|category)\s*[:\-].*?(?=(?:\n\s*(?:woodwork\s*type|category)\s*[:\-])|\z)/is', $text, $cm) && count($cm[0]) >= 2) {
        $jobBlocks = array_map('trim', $cm[0]);
    }
    if (empty($jobBlocks)) {
        $jobBlocks = [$text];
    }

    // Extract sheet-wide common defaults (wood, frame, sealer/polish, category) to propagate to every row
    $sheetCommon = parseJobBlockHeuristicPhp($text, $masterSettings);
    $jobs = [];
    $prevCat = $sheetCommon['woodwork_category'];
    foreach ($jobBlocks as $blk) {
        $parsedRow = parseJobBlockHeuristicPhp($blk, $masterSettings);
        // Carry forward common wood / frame / sealer / previous ditto category when omitted on an individual row
        if (stripos($blk, 'window') === false && stripos($blk, 'door') === false && stripos($blk, 'frame') === false && mb_strpos($blk, 'ஜன்னல்') === false && mb_strpos($blk, 'டோர்') === false) {
            $parsedRow['woodwork_category'] = $prevCat;
        } else {
            $prevCat = $parsedRow['woodwork_category'];
        }
        if (!preg_match('/\b[3-8]\s*[x×*]\s*[2-6](?:\.\d+)?\b/', $blk) && !empty($sheetCommon['frame_section'])) {
            $parsedRow['frame_section'] = $sheetCommon['frame_section'];
        }
        if ($sheetCommon['polish_shade'] === 'Sealer' && stripos($blk, 'polish') === false && stripos($blk, 'gloss') === false && stripos($blk, 'matte') === false) {
            $parsedRow['polish_shade'] = 'Sealer';
        }
        if ($grillModel !== '' && $parsedRow['hardware'] === '') {
            $parsedRow['hardware'] = $grillModel;
        }
        $jobs[] = $parsedRow;
    }

    return normalizeExtractedJobSheetPayloadPhp([
        'customer' => [
            'name' => $custName,
            'mobile' => $custMobile,
            'delivery_address' => $custAddress,
        ],
        'order' => [
            'branch_id' => $branchId,
            'branch_name' => $branchName,
            'paper_order_no' => $paperOrderNo,
            'grill_model' => $grillModel,
            'order_notes' => $orderNotes,
            'expected_delivery_date' => $deliveryDate,
            'priority' => $priority,
            'production_place' => $productionPlace,
            'custom_fields' => $orderCustomFields,
        ],
        'jobs' => $jobs,
        'raw_text' => $text,
    ], $masterSettings);
}

function tryParseJobSheetWithGeminiPhp(
    string $filePath,
    string $mimeType,
    string $apiKey,
    array $masterSettings,
    string $hintText = '',
    ?string &$errorOut = null
): ?array {
    if ($apiKey === '' || !function_exists('curl_init') || !is_file($filePath)) {
        $errorOut = $apiKey === '' ? 'Gemini API Key is not configured.' : 'Server cURL or file missing.';
        return null;
    }
    $bytes = @file_get_contents($filePath);
    if (!$bytes || strlen($bytes) > 18 * 1024 * 1024) {
        $errorOut = 'Uploaded image is empty or exceeds 18 MB limit.';
        return null;
    }

    $branchesList = array_map(fn($b) => ($b['name'] . ' (prefix ' . $b['order_prefix'] . ')'), $masterSettings['branches'] ?? []);
    $categoriesList = $masterSettings['categories'] ?? [];
    $selectMasters = $masterSettings['select_masters'] ?? [];
    $fieldsMeta = array_map(function ($f) {
        return [
            'field_key' => $f['field_key'] ?? '',
            'label' => $f['label'] ?? '',
            'field_type' => $f['field_type'] ?? 'text',
            'scope' => $f['scope'] ?? 'job',
            'options' => $f['options'] ?? [],
        ];
    }, array_values(array_filter($masterSettings['order_form_fields'] ?? [], fn($f) => !empty($f['is_active']))));

    $prompt = "You are extracting a woodwork / wooden door, frame & window order from an uploaded Suresh Timbers Job Sheet (handwritten or printed, Tamil and/or English, photo or PDF).\n"
        . "Return ONLY valid JSON matching this exact schema:\n"
        . "{\n"
        . "  \"customer\": { \"name\": \"\", \"mobile\": \"\", \"delivery_address\": \"\" },\n"
        . "  \"order\": { \"branch_name\": \"\", \"paper_order_no\": \"\", \"expected_delivery_date\": \"YYYY-MM-DD or empty\", \"priority\": \"Normal\", \"production_place\": \"\", \"grill_model\": \"\", \"order_notes\": \"\", \"custom_fields\": [{\"field_key\":\"\",\"label\":\"\",\"value\":\"\"}] },\n"
        . "  \"jobs\": [\n"
        . "    {\n"
        . "      \"woodwork_category\": \"\",\n"
        . "      \"width_inches\": 42,\n"
        . "      \"height_inches\": 84,\n"
        . "      \"frame_section\": \"\",\n"
        . "      \"door_thickness\": \"\",\n"
        . "      \"leaf_type\": \"\",\n"
        . "      \"wood_species\": \"\",\n"
        . "      \"polish_shade\": \"\",\n"
        . "      \"carving_pattern\": \"\",\n"
        . "      \"hardware\": \"\",\n"
        . "      \"quantity\": 1,\n"
        . "      \"custom_notes\": \"\",\n"
        . "      \"custom_fields\": [{\"field_key\":\"\",\"label\":\"\",\"value\":\"\"}]\n"
        . "    }\n"
        . "  ],\n"
        . "  \"raw_text\": \"brief plain text summary\"\n"
        . "}\n\n"
        . "CRITICAL RULES FOR TAMIL / SURESH TIMBERS HANDWRITTEN JOB SHEETS:\n"
        . "1. Tamil Header Mapping:\n"
        . "   - 'பெயர்' -> customer.name (preserve Tamil or transliterate clearly)\n"
        . "   - 'செல் நம்பர்' -> customer.mobile (10 digits only)\n"
        . "   - 'ஊர்' -> customer.delivery_address\n"
        . "   - 'ஆர்டர் எண்' -> order.paper_order_no (e.g. 'CHR1-107'; also match branch prefix if present)\n"
        . "   - 'தயாரிக்கும் இடம்' -> order.production_place (e.g. 'ஏழுமலை')\n"
        . "   - 'டெலிவரி தேதி' -> order.expected_delivery_date (convert DD.MM.YYYY or DD/MM/YYYY to YYYY-MM-DD)\n"
        . "   - IGNORE all price/amount/advance/balance columns ('விலை', 'தொகை', 'முன்பணம்', 'பாக்கி தொகை').\n"
        . "2. Multi-Row Table Extraction (DO NOT MERGE ROWS!):\n"
        . "   - Every individual dimension row in the table (e.g., 72\"x60\" (1), 72\"x66\" (1), 70\"x48\" (2), 48\"x60\" (1), 48\"x36\" (1), 72\"x60\" (2), 70\"x42\" (2), 70\"x24\" (1), 72\"x60\" (1), 74\"x54\" (1)) MUST be output as its own separate entry in jobs[].\n"
        . "   - A circled number before an arrow like '(1) ->' or '(2) ->' is that row's quantity.\n"
        . "   - Ditto marks like '(\")' or '\"' repeat the item type from the previous row (e.g., 'Window + Shutter' -> woodwork_category='Window', custom_notes='Window + Shutter').\n"
        . "   - Row sketches showing vertical bars (2-part, 3-part, 4-part window) can be noted in custom_notes (e.g., 'Window + Shutter (4-part)').\n"
        . "   - Tamil categories: 'ஜன்னல்' / 'ஜன்னல் தட்டி' / 'லூவர்' / 'Window + Shutter' -> 'Window'; 'மெயின் நிலை' / 'உள்நிலை' -> 'Wood Frames' (unless the handwritten row explicitly specifies Window+Shutter or Door); 'டோர்' -> 'Door'.\n"
        . "3. Sheet-Wide Common Specs (Propagate to ALL jobs unless overridden):\n"
        . "   - 'மரம்' column written once (e.g., 'தேக்கு' -> 'Burma Teak', '4x3' -> frame_section '4 x 3 inch') applies to ALL rows.\n"
        . "   - 'சீலர் / பாலிஷ்' written once (e.g., 'அனைத்திற்கும் சீலர்' -> polish_shade 'Sealer') applies to ALL rows.\n"
        . "   - Bottom/margin bullet notes ('*', 'குறிப்பு'): extract grill model (e.g., '12mm Grill ஏணிப்படி மாடல்') into order.grill_model & job hardware, knot/nail notes (e.g., 'அனைத்திற்கும் நாட் வேண்டும் (1 1/4 ஆணி)') into job hardware/custom_notes, and general notes ('ஜன்னல் முதலில் கொடுக்கவும்', site notes) into order.order_notes.\n"
        . "4. Dimensions: Convert feet to inches (1 ft = 12 in). Keep exact inch numbers.\n"
        . "5. Match configured options closely:\n"
        . "  Branches: " . json_encode($branchesList, JSON_UNESCAPED_UNICODE) . "\n"
        . "  Categories: " . json_encode($categoriesList, JSON_UNESCAPED_UNICODE) . "\n"
        . "  Select Masters: " . json_encode($selectMasters, JSON_UNESCAPED_UNICODE) . "\n"
        . "  Active Form Fields: " . json_encode($fieldsMeta, JSON_UNESCAPED_UNICODE) . "\n"
        . ($hintText !== '' ? "\nExtracted PDF text hint:\n" . substr($hintText, 0, 4000) : '');

    $parts = [
        [
            'inline_data' => [
                'mime_type' => $mimeType,
                'data' => base64_encode($bytes),
            ],
        ],
        ['text' => $prompt],
    ];

    $payload = json_encode([
        'contents' => [['parts' => $parts]],
        'generationConfig' => [
            'responseMimeType' => 'application/json',
            'temperature' => 0.1,
        ],
    ]);

    $resp = null;
    $httpCode = 0;
    $lastErr = '';
    foreach (['gemini-2.5-flash', 'gemini-2.0-flash'] as $modelName) {
        $url = 'https://generativelanguage.googleapis.com/v1beta/models/' . $modelName . ':generateContent?key=' . rawurlencode($apiKey);
        $ch = curl_init($url);
        curl_setopt_array($ch, [
            CURLOPT_POST => true,
            CURLOPT_POSTFIELDS => $payload,
            CURLOPT_HTTPHEADER => ['Content-Type: application/json'],
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT => 60,
            CURLOPT_CONNECTTIMEOUT => 12,
        ]);
        $resp = curl_exec($ch);
        $curlErr = curl_error($ch);
        $httpCode = (int)curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);
        if ($httpCode === 200 && $resp) {
            break;
        }
        $errJson = $resp ? json_decode((string)$resp, true) : null;
        $apiMsg = is_array($errJson) ? (string)($errJson['error']['message'] ?? '') : '';
        $lastErr = $apiMsg !== '' ? "Gemini HTTP $httpCode ($modelName): $apiMsg" : "Gemini HTTP $httpCode ($modelName) $curlErr";
    }

    if ($httpCode !== 200 || !$resp) {
        $errorOut = trim($lastErr) !== '' ? $lastErr : 'Gemini Vision request failed.';
        return null;
    }

    $json = json_decode($resp, true);
    $textOut = '';
    foreach (($json['candidates'][0]['content']['parts'] ?? []) as $p) {
        if (!empty($p['thought'])) continue;
        if (!empty($p['text'])) {
            $textOut .= $p['text'];
        }
    }
    $textOut = trim($textOut);
    if ($textOut === '') {
        $errorOut = 'Gemini Vision returned an empty response.';
        return null;
    }
    if (preg_match('/```(?:json)?\s*(\{.*\})\s*```/s', $textOut, $jm)) {
        $textOut = $jm[1];
    } elseif (strpos($textOut, '{') !== false && strrpos($textOut, '}') !== false) {
        $s = strpos($textOut, '{');
        $e = strrpos($textOut, '}');
        if ($e > $s) {
            $textOut = substr($textOut, $s, $e - $s + 1);
        }
    }
    $parsed = json_decode($textOut, true);
    if (!is_array($parsed) || empty($parsed['jobs']) || !is_array($parsed['jobs'])) {
        $errorOut = 'Gemini Vision could not parse jobs JSON from this image.';
        return null;
    }

    return normalizeExtractedJobSheetPayloadPhp($parsed, $masterSettings);
}

function normalizeExtractedJobSheetPayloadPhp(array $parsed, array $masterSettings): array {
    $branches = $masterSettings['branches'] ?? [];
    $categories = $masterSettings['categories'] ?? ['Door', 'Window', 'Wood Frames', 'Hard Wood'];
    if (!in_array('Window', $categories, true)) {
        $categories[] = 'Window';
    }
    $selectMasters = $masterSettings['select_masters'] ?? [];

    $cust = is_array($parsed['customer'] ?? null) ? $parsed['customer'] : [];
    $ord = is_array($parsed['order'] ?? null) ? $parsed['order'] : [];

    $mobileDigits = preg_replace('/\D/', '', (string)($cust['mobile'] ?? ''));
    if (strlen($mobileDigits) > 10) {
        $mobileDigits = substr($mobileDigits, -10);
    }

    $paperOrderNo = trim((string)($ord['paper_order_no'] ?? ''));
    $grillModel = trim((string)($ord['grill_model'] ?? ''));
    $orderNotes = trim((string)($ord['order_notes'] ?? ''));

    $branchId = !empty($ord['branch_id']) ? (int)$ord['branch_id'] : null;
    $branchName = trim((string)($ord['branch_name'] ?? ''));
    if ($branchId === null && ($branchName !== '' || $paperOrderNo !== '')) {
        foreach ($branches as $b) {
            $bPrefix = trim((string)($b['order_prefix'] ?? ''));
            $bNameStr = trim((string)($b['name'] ?? ''));
            if (($branchName !== '' && ($bNameStr !== '' && (stripos($bNameStr, $branchName) !== false || stripos($branchName, $bNameStr) !== false) || strcasecmp($bPrefix, $branchName) === 0)) ||
                ($paperOrderNo !== '' && $bPrefix !== '' && stripos($paperOrderNo, $bPrefix) === 0)) {
                $branchId = (int)$b['id'];
                $branchName = $bNameStr;
                break;
            }
        }
    }

    $delDate = normalizeParsedDateToIsoPhp((string)($ord['expected_delivery_date'] ?? '')) ?? '';
    $priority = matchBestOptionPhp(
        (string)($ord['priority'] ?? ''),
        $selectMasters['priorities'] ?? DEFAULT_PRIORITIES,
        (string)(($selectMasters['priorities'] ?? DEFAULT_PRIORITIES)[0] ?? 'Normal')
    );

    $orderCustomFields = is_array($ord['custom_fields'] ?? null) ? $ord['custom_fields'] : [];
    $existingKeys = [];
    foreach ($orderCustomFields as $cf) {
        if (is_array($cf) && !empty($cf['field_key'])) {
            $existingKeys[(string)$cf['field_key']] = true;
        }
    }
    foreach ([
        ['paper_order_no', 'Paper Order No', $paperOrderNo],
        ['grill_model', 'Grill Model', $grillModel],
        ['order_notes', 'Order Notes', $orderNotes],
    ] as [$cfKey, $cfLabel, $cfVal]) {
        if ($cfVal !== '' && empty($existingKeys[$cfKey])) {
            $orderCustomFields[] = [
                'field_key' => $cfKey,
                'label' => $cfLabel,
                'value' => $cfVal,
                'show_in_workshop' => true,
            ];
            $existingKeys[$cfKey] = true;
        }
    }

    $polishOptsNorm = $selectMasters['polish_shades'] ?? ['Natural Teak Matte', 'Sealer'];
    if (!in_array('Sealer', $polishOptsNorm, true)) {
        $polishOptsNorm[] = 'Sealer';
    }

    $normalizedJobs = [];
    foreach (($parsed['jobs'] ?? []) as $j) {
        if (!is_array($j)) continue;
        $cat = matchBestOptionPhp((string)($j['woodwork_category'] ?? ''), $categories, (string)($categories[0] ?? 'Door'));
        $rawPolish = trim((string)($j['polish_shade'] ?? ''));
        $resolvedPolish = (stripos($rawPolish, 'sealer') !== false || mb_strpos($rawPolish, 'சீலர்') !== false)
            ? 'Sealer'
            : matchBestOptionPhp($rawPolish, $polishOptsNorm, (string)($polishOptsNorm[0] ?? 'Natural Teak Matte'));
        $jobHardware = trim((string)($j['hardware'] ?? ''));
        if ($jobHardware === '' && $grillModel !== '') {
            $jobHardware = $grillModel;
        }
        $normalizedJobs[] = [
            'woodwork_category' => $cat,
            'width_inches' => max(1.0, (float)($j['width_inches'] ?? 42)),
            'height_inches' => max(1.0, (float)($j['height_inches'] ?? ($cat === 'Window' ? 48 : 84))),
            'frame_section' => matchBestOptionPhp(
                (string)($j['frame_section'] ?? ''),
                $selectMasters['frame_sections'] ?? DEFAULT_FRAME_SECTIONS,
                (string)(($selectMasters['frame_sections'] ?? DEFAULT_FRAME_SECTIONS)[0] ?? '5 x 3.5 inch')
            ),
            'door_thickness' => matchBestOptionPhp(
                (string)($j['door_thickness'] ?? ''),
                $selectMasters['door_thicknesses'] ?? DEFAULT_DOOR_THICKNESSES,
                (string)(($selectMasters['door_thicknesses'] ?? DEFAULT_DOOR_THICKNESSES)[0] ?? '1.75 inch (45mm)')
            ),
            'leaf_type' => matchBestOptionPhp(
                (string)($j['leaf_type'] ?? ''),
                $selectMasters['leaf_types'] ?? DEFAULT_LEAF_TYPES,
                (string)(($selectMasters['leaf_types'] ?? DEFAULT_LEAF_TYPES)[0] ?? 'Single Leaf')
            ),
            'wood_species' => matchBestOptionPhp(
                (string)($j['wood_species'] ?? ''),
                $selectMasters['wood_species'] ?? ['Burma Teak'],
                (string)(($selectMasters['wood_species'] ?? ['Burma Teak'])[0] ?? 'Burma Teak')
            ),
            'polish_shade' => $resolvedPolish,
            'carving_pattern' => trim((string)($j['carving_pattern'] ?? '')),
            'hardware' => $jobHardware,
            'quantity' => max(1, (int)($j['quantity'] ?? 1)),
            'custom_notes' => trim((string)($j['custom_notes'] ?? '')),
            'custom_fields' => is_array($j['custom_fields'] ?? null) ? $j['custom_fields'] : [],
        ];
    }

    return [
        'customer' => [
            'name' => trim((string)($cust['name'] ?? '')),
            'mobile' => $mobileDigits,
            'delivery_address' => trim((string)($cust['delivery_address'] ?? '')),
        ],
        'order' => [
            'branch_id' => $branchId,
            'branch_name' => $branchName,
            'paper_order_no' => $paperOrderNo,
            'grill_model' => $grillModel,
            'order_notes' => $orderNotes,
            'expected_delivery_date' => $delDate,
            'priority' => $priority,
            'production_place' => trim((string)($ord['production_place'] ?? '')),
            'custom_fields' => $orderCustomFields,
        ],
        'jobs' => $normalizedJobs,
        'raw_text' => trim((string)($parsed['raw_text'] ?? '')),
    ];
}
