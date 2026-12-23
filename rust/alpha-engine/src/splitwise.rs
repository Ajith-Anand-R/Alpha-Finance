//! Splitwise-grade shared expense & minimal-transfer debt simplification engine
//! operating exclusively in exact integer paise.

#![forbid(unsafe_code)]

use crate::ledger::JournalEntry;
use serde::{Deserialize, Serialize};
use std::collections::{BTreeMap, HashSet};

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct SettlementTransfer {
    pub from_member_id: String,
    pub to_member_id: String,
    pub amount_paise: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SplitwiseSummary {
    pub net_balance_by_member: BTreeMap<String, i64>,
    pub simplified_transfers: Vec<SettlementTransfer>,
    pub total_shared_spend_paise: i64,
    pub shared_entry_count: usize,
    pub is_all_settled: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
#[serde(rename_all = "camelCase")]
pub struct MemberShare {
    pub member_id: String,
    pub amount_paise: i64,
}

pub fn compute(authorized_entries: &[JournalEntry], member_ids: &[String]) -> SplitwiseSummary {
    let member_set: HashSet<&str> = member_ids.iter().map(String::as_str).collect();
    let mut net: BTreeMap<String, i64> = member_ids.iter().map(|id| (id.clone(), 0i64)).collect();
    let mut total_shared = 0i64;
    let mut shared_count = 0usize;

    for e in authorized_entries {
        if e.is_deleted {
            continue;
        }
        if e.kind == "TRANSFER" && e.tags.iter().any(|t| t == "splitwise_settlement") {
            let Some(payer) = e.member_id.as_deref() else {
                continue;
            };
            let recipient = e
                .lines
                .iter()
                .find(|l| l.debit > 0 && l.member_id.as_deref().is_some_and(|m| m != payer))
                .and_then(|l| l.member_id.as_deref());
            if let Some(rec) = recipient
                && member_set.contains(payer)
                && member_set.contains(rec)
            {
                let amt = e.amount_paise();
                *net.entry(payer.to_string()).or_insert(0) += amt;
                *net.entry(rec.to_string()).or_insert(0) -= amt;
            }
            continue;
        }

        if e.kind != "EXPENSE" {
            continue;
        }
        let Some(payer) = e.member_id.as_deref() else {
            continue;
        };
        if payer.is_empty() || !member_set.contains(payer) {
            continue;
        }
        let share_lines: Vec<_> = e
            .lines
            .iter()
            .filter(|l| {
                l.debit > 0
                    && l.member_id
                        .as_deref()
                        .is_some_and(|m| member_set.contains(m))
            })
            .collect();
        if share_lines.is_empty() {
            continue;
        }
        let mut involved: HashSet<&str> = HashSet::new();
        involved.insert(payer);
        for l in &share_lines {
            if let Some(m) = l.member_id.as_deref() {
                involved.insert(m);
            }
        }
        if involved.len() < 2 {
            continue;
        }

        shared_count += 1;
        total_shared += e.amount_paise();

        let assigned_total: i64 = share_lines.iter().map(|l| l.debit).sum();
        *net.entry(payer.to_string()).or_insert(0) += assigned_total;
        for l in share_lines {
            if let Some(m) = l.member_id.as_deref() {
                *net.entry(m.to_string()).or_insert(0) -= l.debit;
            }
        }
    }

    let transfers = simplify_debts(&net);
    let settled = transfers.is_empty();
    SplitwiseSummary {
        net_balance_by_member: net,
        simplified_transfers: transfers,
        total_shared_spend_paise: total_shared,
        shared_entry_count: shared_count,
        is_all_settled: settled,
    }
}

pub fn simplify_debts(net_by_member: &BTreeMap<String, i64>) -> Vec<SettlementTransfer> {
    let mut creditors: Vec<(String, i64)> = Vec::new();
    let mut debtors: Vec<(String, i64)> = Vec::new();
    for (id, &val) in net_by_member {
        if val > 0 {
            creditors.push((id.clone(), val));
        } else if val < 0 {
            debtors.push((id.clone(), -val));
        }
    }
    creditors.sort_by_key(|a| std::cmp::Reverse(a.1));
    debtors.sort_by_key(|a| std::cmp::Reverse(a.1));

    let mut out = Vec::new();
    let (mut ci, mut di) = (0usize, 0usize);
    while ci < creditors.len() && di < debtors.len() {
        let settled = creditors[ci].1.min(debtors[di].1);
        if settled > 0 {
            out.push(SettlementTransfer {
                from_member_id: debtors[di].0.clone(),
                to_member_id: creditors[ci].0.clone(),
                amount_paise: settled,
            });
        }
        creditors[ci].1 -= settled;
        debtors[di].1 -= settled;
        if creditors[ci].1 == 0 {
            ci += 1;
        }
        if debtors[di].1 == 0 {
            di += 1;
        }
    }
    out
}

pub fn equal_split(total_paise: i64, member_ids: &[String]) -> Vec<MemberShare> {
    if member_ids.is_empty() {
        return Vec::new();
    }
    let n = member_ids.len() as i64;
    let base = total_paise / n;
    let mut rem = total_paise % n;
    member_ids
        .iter()
        .map(|id| {
            let bonus = if rem > 0 {
                rem -= 1;
                1
            } else {
                0
            };
            MemberShare {
                member_id: id.clone(),
                amount_paise: base + bonus,
            }
        })
        .collect()
}

pub fn percentage_split(
    total_paise: i64,
    pct_by_member: &BTreeMap<String, f64>,
) -> Vec<MemberShare> {
    let entries: Vec<(&String, &f64)> = pct_by_member.iter().collect();
    if entries.is_empty() {
        return Vec::new();
    }
    let mut assigned = 0i64;
    let mut out = Vec::with_capacity(entries.len());
    for (i, (id, pct)) in entries.iter().enumerate() {
        let amt = if i == entries.len() - 1 {
            total_paise - assigned
        } else {
            ((total_paise as f64) * (*pct) / 100.0).round() as i64
        };
        assigned += amt;
        out.push(MemberShare {
            member_id: (*id).clone(),
            amount_paise: amt.max(0),
        });
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn equal_split_and_simplify() {
        let shares = equal_split(1000, &["a".into(), "b".into(), "c".into()]);
        assert_eq!(shares.iter().map(|s| s.amount_paise).sum::<i64>(), 1000);
        assert_eq!(shares[0].amount_paise, 334);

        let mut net = BTreeMap::new();
        net.insert("a".into(), 600);
        net.insert("b".into(), -200);
        net.insert("c".into(), -400);
        let transfers = simplify_debts(&net);
        assert_eq!(transfers.len(), 2);
        assert_eq!(transfers[0].from_member_id, "c");
        assert_eq!(transfers[0].to_member_id, "a");
        assert_eq!(transfers[0].amount_paise, 400);
    }
}
