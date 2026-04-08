{{ config(
    materialized='incremental',
    unique_key='policy_id'
) }}

-- 1. Latest policy data from staging
source_policy as (
    select
        policy_id,
        customer_id,
        premium_amount,
        start_date,
        end_date,
        status,
        updated_at
    from {{ ref('stg_policy_cleaned') }}
),

-- 2. Current active rows in dimension
current_dim as (
    select *
    from {{ this }}
    where is_current = 1
)

-- 3. Final output
select
    policy_id,
    customer_id,
    premium_amount,
    start_date,
    end_date,
    status,
    updated_at,
    current_timestamp() as effective_start_date,
    null as effective_end_date,
    1 as is_current
from source_policy

{% if is_incremental() %}
    where (
        -- NEW policy
        policy_id not in (select policy_id from current_dim)

        -- OR CHANGED policy
        or (
            policy_id in (select policy_id from current_dim)
            and (
                customer_id != (select customer_id from current_dim where policy_id = source_policy.policy_id)
                or premium_amount != (select premium_amount from current_dim where policy_id = source_policy.policy_id)
                or start_date != (select start_date from current_dim where policy_id = source_policy.policy_id)
                or end_date != (select end_date from current_dim where policy_id = source_policy.policy_id)
                or status != (select status from current_dim where policy_id = source_policy.policy_id)
            )
        )
    )
{% endif %}