<?php

/**
 * Pure-PHP OOXML (.xlsx) workbook builder with zero extension dependencies
 * (does not require ZipArchive or external Composer packages).
 */
function xmlEscapeXlsxPhp(string $val): string {
    $clean = preg_replace('/[\x00-\x08\x0B\x0C\x0E-\x1F]/u', '', $val);
    if ($clean === null) $clean = $val;
    return htmlspecialchars($clean, ENT_XML1 | ENT_QUOTES, 'UTF-8');
}

function xlsxColumnLettersPhp(int $colIndex): string {
    $colIndex++;
    $out = '';
    while ($colIndex > 0) {
        $mod = ($colIndex - 1) % 26;
        $out = chr(65 + $mod) . $out;
        $colIndex = intdiv($colIndex - $mod, 26);
    }
    return $out;
}

function buildZipArchiveStoredPhp(array $entries): string {
    $dataSection = '';
    $centralDir = '';
    $offset = 0;
    $count = 0;

    foreach ($entries as $name => $content) {
        $name = (string)$name;
        $content = (string)$content;
        $crc = crc32($content);
        if ($crc < 0) {
            $crc += 4294967296;
        }
        $size = strlen($content);
        $nameLen = strlen($name);

        // Local file header (PK\x03\x04)
        $localHeader = pack(
            'VvvvvvVVVvv',
            0x04034B50,
            20,      // version needed
            0x0800,  // UTF-8 flag
            0,       // compression method: 0 (store)
            0,       // mod time
            0x5421,  // mod date
            $crc,
            $size,
            $size,
            $nameLen,
            0        // extra len
        );

        $dataSection .= $localHeader . $name . $content;

        // Central directory header (PK\x01\x02)
        $centralHeader = pack(
            'VvvvvvvVVVvvvvvVV',
            0x02014B50,
            20,      // version made by
            20,      // version needed
            0x0800,  // UTF-8 flag
            0,       // compression method: 0 (store)
            0,       // mod time
            0x5421,  // mod date
            $crc,
            $size,
            $size,
            $nameLen,
            0,       // extra len
            0,       // comment len
            0,       // disk start
            0,       // internal attrs
            0,       // external attrs
            $offset
        );

        $centralDir .= $centralHeader . $name;
        $offset += strlen($localHeader) + $nameLen + $size;
        $count++;
    }

    $cdSize = strlen($centralDir);
    $cdOffset = strlen($dataSection);

    // End of central directory (PK\x05\x06)
    $eocd = pack(
        'VvvvvVVv',
        0x06054B50,
        0,
        0,
        $count,
        $count,
        $cdSize,
        $cdOffset,
        0
    );

    return $dataSection . $centralDir . $eocd;
}

function buildSimpleXlsxPhp(string $sheetName, array $headers, array $rows): string {
    $safeSheet = preg_replace('/[\\\\\/\?\*\[\]:]/', '', $sheetName);
    $safeSheet = trim(substr((string)$safeSheet, 0, 31)) ?: 'Report';

    // Compute reasonable column widths
    $colCount = count($headers);
    $widths = [];
    for ($c = 0; $c < $colCount; $c++) {
        $maxLen = mb_strlen((string)($headers[$c] ?? ''));
        foreach ($rows as $row) {
            $cellLen = mb_strlen((string)($row[$c] ?? ''));
            if ($cellLen > $maxLen) $maxLen = $cellLen;
        }
        $widths[$c] = min(48, max(12, $maxLen + 4));
    }

    $colsXml = '<cols>';
    foreach ($widths as $idx => $w) {
        $colNum = $idx + 1;
        $colsXml .= "<col min=\"$colNum\" max=\"$colNum\" width=\"$w\" customWidth=\"1\"/>";
    }
    $colsXml .= '</cols>';

    $sheetRowsXml = '';
    // Header row (row 1, style 1 = bold brown header)
    $sheetRowsXml .= '<row r="1" ht="22" customHeight="1">';
    foreach (array_values($headers) as $cIdx => $hVal) {
        $ref = xlsxColumnLettersPhp($cIdx) . '1';
        $sheetRowsXml .= '<c r="' . $ref . '" s="1" t="inlineStr"><is><t>' . xmlEscapeXlsxPhp((string)$hVal) . '</t></is></c>';
    }
    $sheetRowsXml .= '</row>';

    // Data rows
    $rNum = 2;
    foreach ($rows as $row) {
        $vals = array_values($row);
        $sheetRowsXml .= '<row r="' . $rNum . '">';
        for ($cIdx = 0; $cIdx < $colCount; $cIdx++) {
            $ref = xlsxColumnLettersPhp($cIdx) . $rNum;
            $rawVal = $vals[$cIdx] ?? '';
            if (is_int($rawVal) || is_float($rawVal)) {
                $sheetRowsXml .= '<c r="' . $ref . '" s="2" t="n"><v>' . $rawVal . '</v></c>';
            } else {
                $strVal = (string)$rawVal;
                $sheetRowsXml .= '<c r="' . $ref . '" s="2" t="inlineStr"><is><t>' . xmlEscapeXlsxPhp($strVal) . '</t></is></c>';
            }
        }
        $sheetRowsXml .= '</row>';
        $rNum++;
    }

    $contentTypes = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        . '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        . '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        . '<Default Extension="xml" ContentType="application/xml"/>'
        . '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        . '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        . '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        . '</Types>';

    $rels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        . '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        . '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        . '</Relationships>';

    $workbook = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        . '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
        . '<sheets><sheet name="' . xmlEscapeXlsxPhp($safeSheet) . '" sheetId="1" r:id="rId1"/></sheets>'
        . '</workbook>';

    $workbookRels = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        . '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        . '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        . '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        . '</Relationships>';

    $styles = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        . '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        . '<fonts count="2">'
        . '<font><sz val="11"/><name val="Calibri"/></font>'
        . '<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Calibri"/></font>'
        . '</fonts>'
        . '<fills count="3">'
        . '<fill><patternFill patternType="none"/></fill>'
        . '<fill><patternFill patternType="gray125"/></fill>'
        . '<fill><patternFill patternType="solid"><fgColor rgb="FF3B210E"/><bgColor indexed="64"/></patternFill></fill>'
        . '</fills>'
        . '<borders count="2">'
        . '<border><left/><right/><top/><bottom/><diagonal/></border>'
        . '<border><left style="thin"><color rgb="FFD9CFC4"/></left><right style="thin"><color rgb="FFD9CFC4"/></right><top style="thin"><color rgb="FFD9CFC4"/></top><bottom style="thin"><color rgb="FFD9CFC4"/></bottom><diagonal/></border>'
        . '</borders>'
        . '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
        . '<cellXfs count="3">'
        . '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
        . '<xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment vertical="center"/></xf>'
        . '<xf numFmtId="0" fontId="0" fillId="0" borderId="1" xfId="0" applyBorder="1" applyAlignment="1"><alignment vertical="center" wrapText="1"/></xf>'
        . '</cellXfs>'
        . '</styleSheet>';

    $sheetXml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        . '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
        . ($colCount > 0 ? $colsXml : '')
        . '<sheetData>' . $sheetRowsXml . '</sheetData>'
        . '</worksheet>';

    return buildZipArchiveStoredPhp([
        '[Content_Types].xml' => $contentTypes,
        '_rels/.rels' => $rels,
        'xl/workbook.xml' => $workbook,
        'xl/_rels/workbook.xml.rels' => $workbookRels,
        'xl/styles.xml' => $styles,
        'xl/worksheets/sheet1.xml' => $sheetXml,
    ]);
}
