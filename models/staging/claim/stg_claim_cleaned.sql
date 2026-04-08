{{ config(materialized='view') }}

with raw as (
    select *
    from {{ source('raw', 'raw_claim') }}
),

cleaned as (
    select
        -- Convert claim_id to number
        claim_id::number as claim_id,

        -- Convert policy_id to number, replace nulls with -1
        nullif(policy_id, '')::number as policy_id,

        -- Clean claim_amount: trim, convert to number, replace nulls, fix negatives
        case
            when try_to_number(claim_amount) is null then 0
            when try_to_number(claim_amount) < 0 then abs(try_to_number(claim_amount))
            else try_to_number(claim_amount)
        end as claim_amount,

        -- Clean claim_status: trim + uppercase
        upper(trim(claim_status)) as claim_status,

        -- Convert updated_at to timestamp
        updated_at::timestamp as updated_at

    from raw
)

select * from cleaned;