{{ config(
    materialized='incremental',
    unique_key='claim_id'
) }}

with source_claims as (
    select *
    from {{ ref('int_claim_enhanced_features') }}
),

-- Only process new or updated claims during incremental runs
incremental_source as (
    select *
    from source_claims
    {% if is_incremental() %}
        where updated_at > (select max(updated_at) from {{ this }})
    {% endif %}
)

select
    claim_id,
    policy_id,
    claim_amount,
    claim_status,
    claim_date,
    rolling_30d_claim_count,
    severity_bucket,
    updated_at
from incremental_source;