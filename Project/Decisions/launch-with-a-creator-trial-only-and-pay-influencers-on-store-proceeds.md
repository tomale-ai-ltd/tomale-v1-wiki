---
type: decision
title: launch-with-a-creator-trial-only-and-pay-influencers-on-store-proceeds
project: tomale-rn-v1
status: proposed
date: 2026-12-11
related:
  - "[[PRD-Subscription-Entitlement-System]]"
  - "[[v2-backlog]]"
affects:
  - "[[PRD-Subscription-Entitlement-System]]"
  - "[[v1-feature-map]]"
  - entitlement_plans (Free row)
  - App Store Connect / Play Console subscription offers
  - RevenueCat
features:
  - F-subscriptions
---

# Decision: launch-with-a-creator-trial-only-and-pay-influencers-on-store-proceeds

## What we decided (proposed, Kyle 11/12)

- **No Free tier at launch.** New users start Creator's existing 1-month free trial (Apple and Google introductory offer), then pay £6.99 a month or £69.90 a year, or lose access to creation. What a lapsed account can still see (existing stories, the bookshelf) is an open question for the PRD.
- **Club stays in V2.** The App Store bundling question that moved it there is unchanged, so a Club-only launch is not possible in-app.
- **Influencer referral codes.** Each influencer gets a code (e.g. `KIM10`). The code records who referred the account and gives no extra discount: everyone already gets the free month. A user enters it at sign-up or arrives through a link that fills it in. It is a Tomale attribution field, not an Apple offer code.
- **Revenue share:** 25% of the store's payout for that subscriber, after VAT and the store's 15% commission (not of profit), for the subscriber's first 6 paid months. Monthly report from RevenueCat by referral code; payouts by hand at first. A written agreement with each influencer, and their posts labelled as ads.
- **Trial fair use:** the trial keeps Creator's limits (30 stories and 30 character images); any lower trial cap is an entitlement row, with no code change.

## Why

Advice from Matthew Reeder (11/12), with Kyle's reasons:
- He can introduce parenting influencers with 10k–100k followers, so referrals can be the main acquisition channel.
- Story and image costs are covered by cloud credits until the end of June 2027, so heavy use in the first month costs little.
- A full month of Creator gives families more stories and more chances to make one they value than a 4-story Free tier would.
- No free users to keep and serve after the trial.
- A long-running share of revenue motivates smaller influencers without an upfront fee.

## Alternatives considered

- **Free tier (4 stories and 4 character images a month) plus a trial:** the plan in [[PRD-Subscription-Entitlement-System]] until now. It brings more casual sign-ups but means serving free users indefinitely.
- **Club only:** rejected for launch because of the App Store rules on bundling a physical book with a digital subscription.
- **Apple offer codes as influencer codes:** needed only if a code should give more than the standard trial (e.g. 2 months free). Apple does not allow an app's own codes to discount in-app purchases. Not needed while codes only track referrals.
- **Share on the list price:** 25% of £6.99 is about 35% of what Tomale receives. Rejected.

## Open points

- Exact payout base: the store's reported proceeds (after VAT and commission, about £4.95 on £6.99 monthly), or the price less 15% only (about £5.94, which includes VAT Tomale never keeps). This note assumes proceeds.
- UK subscription rules starting January 2027 (DMCC Act): a reminder before the trial ends and a 14-day cooling-off after it converts. Check with a lawyer how much the stores handle for in-app purchases.
- Lapsed-account access, and whether a referral code can be added after sign-up.
