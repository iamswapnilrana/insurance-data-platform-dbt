{{ config(materialized='view') }}

with raw as (
    select *
    from {{ source('raw', 'raw_policy') }}
),

cleaned as (
    select
        -- Convert policy_id to number
        policy_id::number as policy_id,

        -- Convert customer_id to number, replace nulls with -1
        nullif(customer_id, '')::number as customer_id,

        -- Clean premium_amount: convert to number, replace nulls
        case
            when try_to_number(premium_amount) is null then 0
            else try_to_number(premium_amount)
        end as premium_amount,

        -- Fix start_date: replace nulls with current_date
        coalesce(start_date::date, current_date()) as start_date,

        -- Fix end_date: if null or before start_date, set to start_date + 30 days
        case
            when end_date is null then dateadd('day', 30, start_date::date)
            when end_date::date < start_date::date then dateadd('day', 30, start_date::date)
            else end_date::date
        end as end_date,

        -- Clean status: trim + uppercase
        upper(trim(status)) as status,

        -- Standardize timestamp
        updated_at::timestamp as updated_at

    from raw
)

select * from cleaned;