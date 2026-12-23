//! Native high-speed exporters:
//! - RFC 4180 CSV with UTF-8 BOM & Excel formula-injection neutralization
//! - Paginated PDF 1.4 financial statements
//! - Real compressed 6-sheet OpenXML `.xlsx` binary workbook via pure-Rust `zip`

#![forbid(unsafe_code)]

use crate::common::{
    format_display_date, group_indian_digits, pad_end_utf16, pad_start_utf16, take_utf16,
};
use crate::ledger::{JournalEntry, LedgerFinancialSummary, kind_display_name};
use crate::splitwise::SettlementTransfer;
use serde::Deserialize;
use std::collections::BTreeMap;
use std::io::{Cursor, Write};
use zip::write::SimpleFileOptions;

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ExportInvestmentRow {
    pub name: String,
    #[serde(rename = "type")]
    pub asset_type: String,
    pub quantity: f64,
    pub cost_total_paise: i64,
    pub current_total_paise: i64,
}

#[derive(Debug, Clone, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct WorkbookRequest {
    pub workspace_name: String,
    pub period_label: String,
    pub summary: LedgerFinancialSummary,
    pub entries: Vec<JournalEntry>,
    #[serde(default)]
    pub member_names: BTreeMap<String, String>,
    #[serde(default)]
    pub investments: Vec<ExportInvestmentRow>,
    #[serde(default)]
    pub settlements: Vec<SettlementTransfer>,
    #[serde(default)]
    pub net_balance_by_member: BTreeMap<String, i64>,
    #[serde(default)]
    pub health_score: Option<i64>,
}

fn paise_plain(paise: i64) -> String {
    let neg = paise < 0;
    let abs = paise.wrapping_abs();
    let r = abs / 100;
    let p = abs % 100;
    if neg {
        format!("-{r}.{p:02}")
    } else {
        format!("{r}.{p:02}")
    }
}

fn inr_ascii(paise: i64) -> String {
    let neg = paise < 0;
    let abs = paise.wrapping_abs();
    let sign = if neg { "-" } else { "" };
    format!(
        "{sign}Rs.{}.{:02}",
        group_indian_digits(&(abs / 100).to_string()),
        abs % 100
    )
}

fn escape_csv(value: &str) -> String {
    let neutralized = if value.starts_with(['=', '+', '@']) {
        format!("'{value}")
    } else {
        value.to_string()
    };
    if neutralized.contains([',', '"', '\n', '\r']) {
        format!("\"{}\"", neutralized.replace('"', "\"\""))
    } else {
        neutralized
    }
}

fn escape_xml(s: &str) -> String {
    s.replace('&', "&amp;")
        .replace('<', "&lt;")
        .replace('>', "&gt;")
        .replace('"', "&quot;")
        .replace('\'', "&apos;")
}

fn escape_pdf(s: &str) -> String {
    let mut out = String::new();
    for ch in s.chars() {
        if (32..=126).contains(&(ch as u32)) {
            match ch {
                '\\' => out.push_str("\\\\"),
                '(' => out.push_str("\\("),
                ')' => out.push_str("\\)"),
                _ => out.push(ch),
            }
        }
    }
    out
}

fn col_letter(index: usize) -> String {
    let mut n = index as i64;
    let mut chars = Vec::new();
    while n >= 0 {
        chars.push((b'A' + (n % 26) as u8) as char);
        n = (n / 26) - 1;
    }
    chars.into_iter().rev().collect()
}

pub fn export_csv(entries: &[JournalEntry], member_names: &BTreeMap<String, String>) -> String {
    let mut active: Vec<&JournalEntry> = entries.iter().filter(|e| !e.is_deleted).collect();
    active.sort_by_key(|a| std::cmp::Reverse(a.timestamp_millis));

    let mut out = String::from(
        "\u{FEFF}Date,Type,Title,Merchant,Category,Payment Method,Amount (INR),Reference/UTR,Member,Status,Tags,Notes\n",
    );
    for e in active {
        let d = format_display_date(e.timestamp_millis);
        let member = e
            .member_id
            .as_deref()
            .map(|id| member_names.get(id).map(String::as_str).unwrap_or(id))
            .unwrap_or("Self");
        let amt = paise_plain(e.amount_paise());
        let tags = e.tags.join("; ");
        let cat = e.primary_category();
        let cols = [
            d.as_str(),
            kind_display_name(&e.kind),
            e.title.as_str(),
            e.merchant.as_str(),
            cat.as_str(),
            e.payment_method.as_str(),
            amt.as_str(),
            e.reference_id.as_str(),
            member,
            e.reconciliation_status.as_str(),
            tags.as_str(),
            e.notes.as_str(),
        ];
        for (i, c) in cols.iter().enumerate() {
            if i > 0 {
                out.push(',');
            }
            out.push_str(&escape_csv(c));
        }
        out.push('\n');
    }
    out
}

pub fn export_pdf_bytes(req: &WorkbookRequest) -> Vec<u8> {
    let mut lines = vec![
        "ALPHA FINANCE - FINANCIAL REPORT".to_string(),
        format!(
            "Workspace: {}   |   Period: {}",
            req.workspace_name, req.period_label
        ),
        "==========================================================================".to_string(),
        "SUMMARY (INR)".to_string(),
        format!("  Net Worth:         {}", inr_ascii(req.summary.net_worth)),
        format!(
            "  Total Assets:      {}",
            inr_ascii(req.summary.total_assets)
        ),
        format!(
            "  Total Liabilities: {}",
            inr_ascii(req.summary.total_liabilities)
        ),
        format!(
            "  Cash in Hand:      {}",
            inr_ascii(req.summary.cash_in_hand)
        ),
        format!(
            "  Bank & UPI:        {}",
            inr_ascii(req.summary.bank_and_upi_balance)
        ),
        format!(
            "  Credit Card Dues:  {}",
            inr_ascii(req.summary.credit_card_outstanding)
        ),
        format!(
            "  Income (Period):   {}",
            inr_ascii(req.summary.period_income)
        ),
        format!(
            "  Expenses (Period): {}",
            inr_ascii(req.summary.period_expense)
        ),
        format!(
            "  Net Savings:       {} ({}%)",
            inr_ascii(req.summary.net_savings),
            req.summary.savings_rate_percent as i64
        ),
        "--------------------------------------------------------------------------".to_string(),
        "TOP EXPENSE CATEGORIES".to_string(),
    ];
    if req.summary.expense_by_category.is_empty() {
        lines.push("  (No expenses recorded in this period)".to_string());
    } else {
        for (cat, v) in req.summary.expense_by_category.iter().take(10) {
            lines.push(format!(
                "  {} {}",
                pad_end_utf16(cat, 28),
                pad_start_utf16(&inr_ascii(v.as_i64().unwrap_or(0)), 16)
            ));
        }
    }
    lines.push(
        "--------------------------------------------------------------------------".to_string(),
    );
    lines.push("DATE        | TYPE       | MERCHANT / TITLE           | AMOUNT (INR)".to_string());
    lines.push(
        "--------------------------------------------------------------------------".to_string(),
    );

    let mut active: Vec<&JournalEntry> = req.entries.iter().filter(|e| !e.is_deleted).collect();
    active.sort_by_key(|a| std::cmp::Reverse(a.timestamp_millis));
    for e in active {
        let d = format_display_date(e.timestamp_millis);
        let t = pad_end_utf16(&take_utf16(kind_display_name(&e.kind), 10), 10);
        let title_src = if e.merchant.trim().is_empty() {
            &e.title
        } else {
            &e.merchant
        };
        let title = pad_end_utf16(&take_utf16(title_src, 26), 26);
        let amt = pad_start_utf16(&inr_ascii(e.amount_paise()), 14);
        lines.push(format!("{d} | {t} | {title} | {amt}"));
    }

    let pages: Vec<Vec<String>> = if lines.is_empty() {
        vec![vec!["Empty Report".to_string()]]
    } else {
        lines.chunks(48).map(|c| c.to_vec()).collect()
    };

    let mut objects = vec![
        String::new(),
        String::new(),
        "<< /Type /Font /Subtype /Type1 /BaseFont /Courier >>".to_string(),
    ];
    let mut page_ids = Vec::new();
    for page_lines in &pages {
        let mut content = String::from("BT\n/F1 9 Tf\n40 780 Td\n14 TL\n");
        for l in page_lines {
            content.push('(');
            content.push_str(&escape_pdf(l));
            content.push_str(") Tj T*\n");
        }
        content.push_str("ET");
        let cid = objects.len() + 1;
        objects.push(format!(
            "<< /Length {} >>\nstream\n{content}\nendstream",
            content.len()
        ));
        let pid = objects.len() + 1;
        page_ids.push(pid);
        objects.push(format!(
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R >> >> /Contents {cid} 0 R >>"
        ));
    }
    objects[0] = "<< /Type /Catalog /Pages 2 0 R >>".to_string();
    let kids = page_ids
        .iter()
        .map(|i| format!("{i} 0 R"))
        .collect::<Vec<_>>()
        .join(" ");
    objects[1] = format!(
        "<< /Type /Pages /Kids [{kids}] /Count {} >>",
        page_ids.len()
    );

    let mut out = Vec::new();
    out.extend_from_slice(b"%PDF-1.4\n");
    let mut offsets = vec![0usize; objects.len() + 1];
    for (idx, obj) in objects.iter().enumerate() {
        let id = idx + 1;
        offsets[id] = out.len();
        out.extend_from_slice(format!("{id} 0 obj\n{obj}\nendobj\n").as_bytes());
    }
    let xref_pos = out.len();
    out.extend_from_slice(
        format!("xref\n0 {}\n0000000000 65535 f \n", objects.len() + 1).as_bytes(),
    );
    for off in &offsets[1..] {
        out.extend_from_slice(format!("{off:010} 00000 n \n").as_bytes());
    }
    out.extend_from_slice(
        format!(
            "trailer\n<< /Size {} /Root 1 0 R >>\nstartxref\n{xref_pos}\n%%EOF\n",
            objects.len() + 1
        )
        .as_bytes(),
    );
    out
}

fn build_sheet_xml(rows: &[Vec<String>]) -> String {
    let mut sb = String::from(
        r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?><worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>"#,
    );
    for (r_idx, row) in rows.iter().enumerate() {
        let r_num = r_idx + 1;
        sb.push_str(&format!(r#"<row r="{r_num}">"#));
        for (c_idx, raw) in row.iter().enumerate() {
            let cell_ref = format!("{}{r_num}", col_letter(c_idx));
            let safe = if raw.starts_with(['=', '+', '@']) {
                format!("'{raw}")
            } else {
                raw.clone()
            };
            if safe.parse::<f64>().ok().is_some_and(f64::is_finite)
                && (!safe.starts_with('0') || safe == "0" || safe == "0.00")
            {
                sb.push_str(&format!(r#"<c r="{cell_ref}"><v>{safe}</v></c>"#));
            } else {
                sb.push_str(&format!(
                    r#"<c r="{cell_ref}" t="inlineStr"><is><t>{}</t></is></c>"#,
                    escape_xml(&safe)
                ));
            }
        }
        sb.push_str("</row>");
    }
    sb.push_str("</sheetData></worksheet>");
    sb
}

/// Generates a real compressed 6-sheet OpenXML `.xlsx` binary workbook in pure Rust.
pub fn export_xlsx_bytes(req: &WorkbookRequest) -> Result<Vec<u8>, String> {
    let mut summary_rows = vec![
        vec![
            "Alpha Finance Multi-Sheet Workbook".to_string(),
            req.workspace_name.clone(),
        ],
        vec!["Reporting Period".to_string(), req.period_label.clone()],
        vec![String::new(), String::new()],
        vec!["Metric".to_string(), "Amount (INR)".to_string()],
        vec![
            "Net Worth (INR)".to_string(),
            paise_plain(req.summary.net_worth),
        ],
        vec![
            "Total Assets (INR)".to_string(),
            paise_plain(req.summary.total_assets),
        ],
        vec![
            "Total Liabilities (INR)".to_string(),
            paise_plain(req.summary.total_liabilities),
        ],
        vec![
            "Cash in Hand (INR)".to_string(),
            paise_plain(req.summary.cash_in_hand),
        ],
        vec![
            "Bank & UPI (INR)".to_string(),
            paise_plain(req.summary.bank_and_upi_balance),
        ],
        vec![
            "Credit Card Dues (INR)".to_string(),
            paise_plain(req.summary.credit_card_outstanding),
        ],
        vec![
            "Loans Due (INR)".to_string(),
            paise_plain(req.summary.loans_outstanding),
        ],
        vec![
            "Period Income (INR)".to_string(),
            paise_plain(req.summary.period_income),
        ],
        vec![
            "Period Expenses (INR)".to_string(),
            paise_plain(req.summary.period_expense),
        ],
        vec![
            "Net Savings (INR)".to_string(),
            paise_plain(req.summary.net_savings),
        ],
        vec![
            "Savings Rate (%)".to_string(),
            format!("{:.1}", req.summary.savings_rate_percent),
        ],
    ];
    if let Some(score) = req.health_score {
        summary_rows.push(vec![
            "Financial Health Score (/100)".to_string(),
            score.to_string(),
        ]);
    }

    let mut active: Vec<&JournalEntry> = req.entries.iter().filter(|e| !e.is_deleted).collect();
    active.sort_by_key(|a| std::cmp::Reverse(a.timestamp_millis));
    let mut tx_rows = vec![
        vec![
            "Date",
            "Type",
            "Merchant",
            "Category",
            "Method",
            "Amount (INR)",
            "Reference",
            "Member",
            "Status",
        ]
        .into_iter()
        .map(str::to_string)
        .collect::<Vec<_>>(),
    ];
    for e in active {
        let member = e
            .member_id
            .as_deref()
            .map(|id| req.member_names.get(id).map(String::as_str).unwrap_or(id))
            .unwrap_or("Self");
        tx_rows.push(vec![
            format_display_date(e.timestamp_millis),
            kind_display_name(&e.kind).to_string(),
            if e.merchant.trim().is_empty() {
                e.title.clone()
            } else {
                e.merchant.clone()
            },
            e.primary_category(),
            e.payment_method.clone(),
            paise_plain(e.amount_paise()),
            e.reference_id.clone(),
            member.to_string(),
            e.reconciliation_status.clone(),
        ]);
    }

    let mut cat_rows = vec![
        vec!["Category", "Spent (INR)", "Share (%)"]
            .into_iter()
            .map(str::to_string)
            .collect::<Vec<_>>(),
    ];
    for (cat, val) in &req.summary.expense_by_category {
        let p = val.as_i64().unwrap_or(0);
        let pct = if req.summary.period_expense > 0 {
            (p as f64 / req.summary.period_expense as f64) * 100.0
        } else {
            0.0
        };
        cat_rows.push(vec![cat.clone(), paise_plain(p), format!("{pct:.1}")]);
    }

    let mut mem_rows = vec![
        vec!["Member", "Spent (INR)", "Net Splitwise Balance (INR)"]
            .into_iter()
            .map(str::to_string)
            .collect::<Vec<_>>(),
    ];
    for (mem, val) in &req.summary.expense_by_member {
        let p = val.as_i64().unwrap_or(0);
        let net = req.net_balance_by_member.get(mem).copied().unwrap_or(0);
        let name = req
            .member_names
            .get(mem)
            .cloned()
            .unwrap_or_else(|| mem.clone());
        mem_rows.push(vec![name, paise_plain(p), paise_plain(net)]);
    }

    let mut inv_rows = vec![
        vec![
            "Asset",
            "Type",
            "Quantity",
            "Cost (INR)",
            "Current Value (INR)",
            "P&L (INR)",
        ]
        .into_iter()
        .map(str::to_string)
        .collect::<Vec<_>>(),
    ];
    for inv in &req.investments {
        inv_rows.push(vec![
            inv.name.clone(),
            inv.asset_type.clone(),
            format!("{}", inv.quantity),
            paise_plain(inv.cost_total_paise),
            paise_plain(inv.current_total_paise),
            paise_plain(inv.current_total_paise - inv.cost_total_paise),
        ]);
    }

    let mut set_rows = vec![
        vec!["From (Owes)", "To (Owed)", "Amount (INR)"]
            .into_iter()
            .map(str::to_string)
            .collect::<Vec<_>>(),
    ];
    for s in &req.settlements {
        let from = req
            .member_names
            .get(&s.from_member_id)
            .cloned()
            .unwrap_or_else(|| s.from_member_id.clone());
        let to = req
            .member_names
            .get(&s.to_member_id)
            .cloned()
            .unwrap_or_else(|| s.to_member_id.clone());
        set_rows.push(vec![from, to, paise_plain(s.amount_paise)]);
    }

    let content_types = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet3.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet4.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet5.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/worksheets/sheet6.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
</Types>"#;

    let root_rels = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>
</Relationships>"#;

    let workbook = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Summary" sheetId="1" r:id="rId1"/>
    <sheet name="Transactions" sheetId="2" r:id="rId2"/>
    <sheet name="Categories" sheetId="3" r:id="rId3"/>
    <sheet name="Members" sheetId="4" r:id="rId4"/>
    <sheet name="Investments" sheetId="5" r:id="rId5"/>
    <sheet name="Settlements" sheetId="6" r:id="rId6"/>
  </sheets>
</workbook>"#;

    let wb_rels = r#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet3.xml"/>
  <Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet4.xml"/>
  <Relationship Id="rId5" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet5.xml"/>
  <Relationship Id="rId6" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet6.xml"/>
</Relationships>"#;

    let mut cursor = Cursor::new(Vec::new());
    {
        let mut zip = zip::ZipWriter::new(&mut cursor);
        let opts =
            SimpleFileOptions::default().compression_method(zip::CompressionMethod::Deflated);
        let files: Vec<(&str, String)> = vec![
            ("[Content_Types].xml", content_types.to_string()),
            ("_rels/.rels", root_rels.to_string()),
            ("xl/workbook.xml", workbook.to_string()),
            ("xl/_rels/workbook.xml.rels", wb_rels.to_string()),
            ("xl/worksheets/sheet1.xml", build_sheet_xml(&summary_rows)),
            ("xl/worksheets/sheet2.xml", build_sheet_xml(&tx_rows)),
            ("xl/worksheets/sheet3.xml", build_sheet_xml(&cat_rows)),
            ("xl/worksheets/sheet4.xml", build_sheet_xml(&mem_rows)),
            ("xl/worksheets/sheet5.xml", build_sheet_xml(&inv_rows)),
            ("xl/worksheets/sheet6.xml", build_sheet_xml(&set_rows)),
        ];
        for (name, body) in files {
            zip.start_file(name, opts)
                .map_err(|e| format!("XLSX zip error: {e}"))?;
            zip.write_all(body.as_bytes())
                .map_err(|e| format!("XLSX write error: {e}"))?;
        }
        zip.finish()
            .map_err(|e| format!("XLSX finish error: {e}"))?;
    }
    Ok(cursor.into_inner())
}
