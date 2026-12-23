//! Authoritative Privacy Projection Engine preventing direct or indirect leakage
//! across timelines, totals, search, analytics, AI prompts, and exports.

#![forbid(unsafe_code)]

use crate::ledger::{JournalEntry, JournalLine, LedgerAccount, LedgerFinancialSummary, summarize};
use serde::{Deserialize, Serialize};
use std::collections::{HashMap, HashSet};

#[derive(Debug, Clone, Deserialize, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PrivacyMeta {
    #[serde(default)]
    pub owner_member_id: String,
    #[serde(default = "default_fully_shared")]
    pub visibility: String,
    #[serde(default)]
    pub shared_with_member_ids: HashSet<String>,
}

fn default_fully_shared() -> String {
    "FULLY_SHARED".to_string()
}

impl PrivacyMeta {
    pub fn can_viewer_access(&self, viewer_member_id: &str, is_personal_workspace: bool) -> bool {
        if is_personal_workspace {
            return self.owner_member_id == viewer_member_id || self.owner_member_id.is_empty();
        }
        if self.owner_member_id.is_empty() || self.owner_member_id == viewer_member_id {
            return true;
        }
        match self.visibility.to_ascii_uppercase().as_str() {
            "PRIVATE" => false,
            "SELECTIVE" => self.shared_with_member_ids.contains(viewer_member_id),
            _ => true,
        }
    }
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ProjectedLedgerResult {
    pub timeline_entries: Vec<JournalEntry>,
    pub aggregate_entries: Vec<JournalEntry>,
    pub hidden_private_count: usize,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PersonalVsShared {
    pub personal_total_paise: i64,
    pub shared_total_paise: i64,
}

fn scrub_to_amount_only(e: &JournalEntry) -> JournalEntry {
    JournalEntry {
        id: e.id.clone(),
        workspace_id: e.workspace_id.clone(),
        timestamp_millis: e.timestamp_millis,
        kind: e.kind.clone(),
        title: "Private Item".to_string(),
        merchant: "Private Item".to_string(),
        payment_method: e.payment_method.clone(),
        reference_id: String::new(),
        notes: String::new(),
        tags: Vec::new(),
        member_id: e.member_id.clone(),
        import_source: "redacted".to_string(),
        reconciliation_status: e.reconciliation_status.clone(),
        confidence_score: e.confidence_score,
        linked_entry_id: None,
        receipt_path: None,
        is_recurring: e.is_recurring,
        is_deleted: false,
        lines: e
            .lines
            .iter()
            .map(|l| JournalLine {
                id: l.id.clone(),
                entry_id: l.entry_id.clone(),
                account_id: l.account_id.clone(),
                debit: l.debit,
                credit: l.credit,
                category: if l.debit > 0 {
                    "Private (Amount Only)".to_string()
                } else {
                    String::new()
                },
                memo: String::new(),
                member_id: l.member_id.clone(),
            })
            .collect(),
    }
}

fn scrub_to_summary_only(e: &JournalEntry) -> JournalEntry {
    JournalEntry {
        id: e.id.clone(),
        workspace_id: e.workspace_id.clone(),
        timestamp_millis: e.timestamp_millis,
        kind: e.kind.clone(),
        title: "Shared Summary Item".to_string(),
        merchant: "Shared Summary Item".to_string(),
        payment_method: e.payment_method.clone(),
        reference_id: String::new(),
        notes: String::new(),
        tags: Vec::new(),
        member_id: e.member_id.clone(),
        import_source: "summary_only".to_string(),
        reconciliation_status: e.reconciliation_status.clone(),
        confidence_score: e.confidence_score,
        linked_entry_id: None,
        receipt_path: None,
        is_recurring: e.is_recurring,
        is_deleted: false,
        lines: e
            .lines
            .iter()
            .map(|l| JournalLine {
                id: l.id.clone(),
                entry_id: l.entry_id.clone(),
                account_id: l.account_id.clone(),
                debit: l.debit,
                credit: l.credit,
                category: l.category.clone(),
                memo: String::new(),
                member_id: l.member_id.clone(),
            })
            .collect(),
    }
}

pub fn project_entries(
    viewer_member_id: &str,
    entries: &[JournalEntry],
    entry_meta: &HashMap<String, PrivacyMeta>,
    account_meta: &HashMap<String, PrivacyMeta>,
    is_personal_workspace: bool,
) -> ProjectedLedgerResult {
    let mut timeline = Vec::new();
    let mut aggregates = Vec::new();
    let mut hidden = 0usize;

    for e in entries {
        if e.is_deleted {
            continue;
        }
        let fallback_meta = PrivacyMeta {
            owner_member_id: e.member_id.clone().unwrap_or_default(),
            visibility: "FULLY_SHARED".to_string(),
            shared_with_member_ids: HashSet::new(),
        };
        let meta = entry_meta.get(&e.id).unwrap_or(&fallback_meta);
        let touches_hidden_account = e.lines.iter().any(|l| {
            account_meta
                .get(&l.account_id)
                .is_some_and(|am| !am.can_viewer_access(viewer_member_id, is_personal_workspace))
        });
        if touches_hidden_account
            || !meta.can_viewer_access(viewer_member_id, is_personal_workspace)
        {
            hidden += 1;
            continue;
        }

        let is_owner = meta.owner_member_id.is_empty() || meta.owner_member_id == viewer_member_id;
        if is_owner {
            timeline.push(e.clone());
            aggregates.push(e.clone());
            continue;
        }

        match meta.visibility.to_ascii_uppercase().as_str() {
            "FULLY_SHARED" | "SELECTIVE" => {
                timeline.push(e.clone());
                aggregates.push(e.clone());
            }
            "AMOUNT_ONLY" => {
                let red = scrub_to_amount_only(e);
                timeline.push(red.clone());
                aggregates.push(red);
            }
            "SUMMARY_ONLY" => {
                aggregates.push(scrub_to_summary_only(e));
            }
            _ => hidden += 1,
        }
    }

    ProjectedLedgerResult {
        timeline_entries: timeline,
        aggregate_entries: aggregates,
        hidden_private_count: hidden,
    }
}

pub fn summarize_authorized(
    viewer_member_id: &str,
    accounts: &[LedgerAccount],
    entries: &[JournalEntry],
    entry_meta: &HashMap<String, PrivacyMeta>,
    account_meta: &HashMap<String, PrivacyMeta>,
    is_personal_workspace: bool,
    period_start_millis: i64,
    period_end_millis: i64,
) -> Result<LedgerFinancialSummary, String> {
    let visible_accounts: Vec<LedgerAccount> = accounts
        .iter()
        .filter(|a| {
            account_meta
                .get(&a.id)
                .is_none_or(|m| m.can_viewer_access(viewer_member_id, is_personal_workspace))
        })
        .cloned()
        .collect();
    let projected = project_entries(
        viewer_member_id,
        entries,
        entry_meta,
        account_meta,
        is_personal_workspace,
    );
    summarize(
        &visible_accounts,
        &projected.aggregate_entries,
        period_start_millis,
        period_end_millis,
    )
}

pub fn search_authorized(projected: &ProjectedLedgerResult, query: &str) -> Vec<JournalEntry> {
    let q = query.trim().to_lowercase();
    if q.is_empty() {
        return projected.timeline_entries.clone();
    }
    projected
        .timeline_entries
        .iter()
        .filter(|e| {
            e.title.to_lowercase().contains(&q)
                || e.merchant.to_lowercase().contains(&q)
                || e.primary_category().to_lowercase().contains(&q)
                || e.reference_id.to_lowercase().contains(&q)
                || e.tags.iter().any(|t| t.to_lowercase().contains(&q))
        })
        .cloned()
        .collect()
}

pub fn split_personal_vs_shared(
    own_entries: &[JournalEntry],
    entry_meta: &HashMap<String, PrivacyMeta>,
    period_start_millis: i64,
    period_end_millis: i64,
) -> PersonalVsShared {
    let mut personal = 0i64;
    let mut shared = 0i64;
    for e in own_entries {
        if e.is_deleted
            || e.timestamp_millis < period_start_millis
            || e.timestamp_millis > period_end_millis
        {
            continue;
        }
        let kind = e.kind.to_ascii_uppercase();
        let delta = if kind == "EXPENSE" {
            e.amount_paise()
        } else if kind == "REFUND" {
            -e.amount_paise()
        } else {
            continue;
        };
        personal += delta;
        let is_priv = entry_meta
            .get(&e.id)
            .is_some_and(|m| m.visibility.eq_ignore_ascii_case("PRIVATE"));
        if !is_priv {
            shared += delta;
        }
    }
    PersonalVsShared {
        personal_total_paise: personal,
        shared_total_paise: shared,
    }
}
