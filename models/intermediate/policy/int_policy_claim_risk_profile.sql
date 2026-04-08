{{ config(materialized='table') }}

-- 1. Aggregate claim totals per policy
claim_totals as (
    select
        policy_id,
        sum(claim_amount) as total_claim_amount,
        count(*) as total_claims
    from {{ ref('int_claim_enhanced_features') }}
    group by policy_id
),

-- 2. Highest claim per policy
top_claim as (
    select
        policy_id,
        claim_id,
        claim_amount,
        rank() over (
            partition by policy_id
            order by claim_amount desc
        ) as rnk
    from {{ ref('int_claim_enhanced_features') }}
),

-- 3. Join policy with claim metrics
policy_enriched as (
    select
        p.policy_id,
        p.customer_id,
        p.premium_amount,
        p.start_date,
        p.end_date,
        p.status,
        ct.total_claim_amount,
        ct.total_claims,
        tc.claim_id as highest_claim_id,
        tc.claim_amount as highest_claim_amount,

        -- 4. Loss ratio
        case 
            when ct.total_claim_amount is null then 0
            else ct.total_claim_amount / p.premium_amount
        end as loss_ratio,

        -- 5. Risk category
        case
            when ct.total_claim_amount > p.premium_amount * 2 then 'HIGH_RISK'
            when ct.total_claim_amount > p.premium_amount then 'MEDIUM_RISK'
            else 'LOW_RISK'
        end as risk_category

    from {{ ref('stg_policy_cleaned') }} p
    left join claim_totals ct
        on p.policy_id = ct.policy_id
    left join top_claim tc
        on p.policy_id = tc.policy_id
        and tc.rnk = 1
)

select * from policy_enriched;