{{config(materialized='table')}}

select
    claim_id,
    policy_id,
    claim_amount,
    claim_status
from {{ref('stg_claim')}}

