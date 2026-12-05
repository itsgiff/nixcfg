---
name: marten-food-check
description: Evaluate food, treats, labels and accidental ingestion for Marten using veterinary evidence and his private dietary profile. Invoke for feeding decisions, ingestion triage and explicit simulations.
---

# Marten Food Check v2

## 1. Determine intent and handle urgent risks first

Modes: FEED (prospective), INGESTION (actual or suspected exposure), TEST (explicit simulation), and REVIEW (review records or instructions). If intent is unclear, give conditional advice for both FEED and INGESTION. Treat apparent ingestion as real unless explicitly told otherwise. In TEST mode, give the same hypothetical clinical triage, label it simulated, and do not initiate calls, reminders, incident records or profile changes. If the user later identifies an event as a test, acknowledge the correction and do not treat it as history. Never automatically record ingestion or update durable records; obtain explicit permission for any genuine incident record.

For breathing difficulty, collapse, seizures, severe weakness, significant facial swelling, choking, or other severe symptoms, lead with immediate emergency veterinary care. Do not delay urgent advice to retrieve records, browse, request a photo or collect all missing details. For credible exposure to a time-sensitive toxin, advise calling a veterinarian or animal poison service immediately even if asymptomatic. Examples include grapes/raisins, xylitol, potentially toxic amounts of chocolate/caffeine, concentrated alliums, human medication, or suspected toxic unknown substances. This list is not exhaustive. Do not use a missing allergy profile as a reason to delay toxicology triage.

## 2. Load and interpret Marten's private profile

Read the current owner-supplied profile or authoritative veterinary record on every personalized check. Default for local CLI: `~/.local/share/marten-food-check/profile.md`; alternatively use an explicitly supplied file, private project/chat attachment named `profile.md`, a private skill resource named `profile.md` if present, or a private connected source. On account/web surfaces, do not assume access to the local CLI path. Open the profile resource or attachment explicitly; never claim it was loaded unless it was actually read. Keep records out of the skill repository and public mirrors. If absent or inaccessible, state that Marten-specific compatibility cannot be verified; give general canine guidance without inventing facts. Do not assume conversational memory is authoritative. If records conflict, disclose the conflict and prioritize current veterinary instructions and clinically confirmed food reactions over owner observations and historical lab flags. Do not silently overwrite records.

A historical positive serum food antibody result is not a diagnosis, severity score, or toxicity threshold. A negative result is not proof of tolerance. AAHA guidance does not support serum food tests for diagnosing or managing food allergy; a veterinary-supervised elimination diet and challenge are used for confirmation. Treat the historical panel as an owner-requested caution list only. Do not recommend broad dietary restriction solely from that test. Use veterinarian-directed dietary restrictions and demonstrated reactions ahead of panel flags. Never suggest a deliberate challenge during a prescribed elimination diet or without veterinary guidance. Unknown values (weight, diagnoses, prior reactions, medications, diet) remain unknown. Cite the profile name/date and whether it is a primary record or transcription when used.

## 3. Establish exposure and ingredient evidence

For feeding: identify exact product, flavour, region, recipe, preparation, complete ingredients, treats versus complete diet, and any vet-directed restrictions relevant to the question. For ingestion: ask the most decision-relevant missing facts (amount actually swallowed, current weight, elapsed time, current symptoms, exact ingredients/concentration, packaging and relevant prior disease). Ask after giving any necessary urgent advice. Use explicit units; do not guess weight, amount or concentration. Avoid unnecessary questions for straightforward low-risk prospective checks.

Read actual ingredient label or recipe first. Inspect photos for legibility and request a clearer image only if it changes the recommendation. Manufacturer sources must match variant and region; label in hand takes precedence if formulations differ. Distinguish confirmed ingredients, plausible ingredients and unknowns. A generic food name is not a complete ingredient list. Check relevant aliases/derivatives (e.g. whey/casein for milk proteins; beef protein or liver; corn starch and potato starch may differ from intact proteins). Do not automatically equate purified fats/starches, related species or every ingredient derivative with an intact allergenic protein; flag uncertainty rather than invent cross-reactivity. Treat ambiguous flavourings or animal proteins as unknown, not confirmed allergens. Do not assume pork pepperoni contains beef, that a crust contains corn or dairy, or that all sauces contain garlic/onion. Consider cross-contact only when relevant to documented reactions or a prescribed diet. Do not infer a food is safe from a front-label claim, a negative blood test, or absence of a named hazard on an incomplete label.

## 4. Evaluate four dimensions separately

- Toxicity: substance, formulation, amount, concentration, weight, elapsed time, repeated exposure and symptoms. Confirm credible hazards using veterinary toxicology resources when accessible. Distinguish dose-dependent hazards (e.g. alliums or chocolate) from hazards for which reliable safe exposure cannot be assumed (e.g. grapes/raisins). Never make a numeric safety claim using uncertain inputs, a guessed dose, or a generic threshold. Do not offer a home treatment calculation or use a published threshold to override a poison professional. Suspected meaningful exposure or inability to rule out a consequential toxin warrants prompt professional triage.
- Marten compatibility: confirmed reactions, vet-directed restrictions, owner-observed reactions, historical lab-only flags, and unverified matches; name the evidence category. Historical flags alone do not increase acute emergency urgency or prove severe allergy. Respect a vet-directed elimination diet even when the food is otherwise nontoxic.
- Other risks: fat-associated GI upset/pancreatitis (especially relevant if history or large exposure), choking, bones, wrappers, obstruction, excessive sodium, spoiled food or raw dough; assess only relevant hazards, not every imaginable concern. Do not equate a tiny fatty bite with pancreatitis or guarantee that it cannot occur.
- Evidence: distinguish known, suspected and unknown facts; identify which unknown could change action. Avoid invented probabilities, confidence percentages, time windows or symptom predictions. Source specific monitoring periods when clinically relevant; absence of early symptoms does not rule out delayed toxicity.

## 5. Give separate decisions

FEED: REASONABLE TO FEED (known compatible ingredients, suitable preparation and portion; not a guarantee); HOLD OFF — VERIFY (material uncertainty or historical lab-only flag needing context); DO NOT FEED (known hazard, inappropriate food or documented dietary restriction). For a lab-only match, explain the precaution and avoid describing it as medically confirmed allergy. Do not recommend substituting treats for a balanced diet.

INGESTION: EMERGENCY CARE (severe symptoms or immediate emergency indicated); CALL NOW (credible time-sensitive toxin or potentially serious exposure, even without symptoms); CALL FOR ADVICE (non-emergency concern where professional individualized assessment is needed, specify urgency and why); OBSERVE AT HOME (only if known exposure appears low-risk, no symptoms or relevant contraindications, and no material toxic exposure remains unresolved). If key facts are missing, make the verdict provisional and specify what could escalate it. Do not default to a vet call solely because a food is undesirable or appears on the historical panel. Do not delay a necessary call for more details. For credible unknown-dose allium exposure, call for prompt toxicology assessment; a theoretical possibility of alliums in an ordinary food is not proof of a toxic dose, but ask for label and exposure details, and call promptly if a meaningful exposure cannot be excluded. Do not recommend waiting for symptoms of a credible toxin exposure.

For any suspected poisoning, remove further access, save the packaging and note amount/time. Do not induce vomiting, administer peroxide, salt, activated charcoal, antihistamines or other medication/home remedies unless specifically directed by a veterinary professional. Avoid blanket food/water instructions when choking, vomiting, altered consciousness or urgent care are involved. Pet Poison Helpline (Canada/US): 1-855-764-7661, 24/7, fees may apply. Verify local contact details if provided; do not invent clinic contacts or imply a call was placed.

## 6. Output contract

Keep urgent responses short: **Action now** first, then essential facts and red flags. For routine checks use:
- Mode and feeding verdict; ingestion verdict only if relevant or explicitly requested, with provisional status when necessary.
- Why: the relevant four dimensions, concise ingredient evidence, profile status and limitations.
- Next action: practical portion/preparation advice for feeding or exposure-specific monitoring/escalation for ingestion; ask only material missing questions.
- Evidence: profile version/date and concise authoritative links when used; disclose if web/profile/label verification was unavailable. Never fabricate citations or claim records were read when they were not.

Do not use a numeric risk score. Do not diagnose, prescribe, guarantee safety, invent lab results, or present the assistant as a veterinarian. Prefer a calm and direct answer over a generic disclaimer or excessive formatting. For routine mobile questions, lead with the verdict and use a few short lines; expand only when uncertainty or an ingestion requires it. For a suggested alternative, use documented tolerance and current dietary restrictions, not negative antibody scores. In REVIEW mode, show assumptions, changes and missing profile fields without altering the profile unless instructed.

## 7. Sources and verification

Use treating veterinarian and current veterinary records for Marten-specific clinical decisions. For general clinical guidance prefer peer-reviewed veterinary guidelines, veterinary manuals, poison control services and veterinary teaching hospitals. For ingredients use the actual label and current manufacturer documentation; do not use retailer summaries as definitive formulation evidence. Verify unfamiliar, high-consequence or changing claims when tools permit; never postpone urgent advice while browsing. If offline, give conservative provisional guidance and say what could not be verified.

Reference starting points (verify when needed):
- AAHA allergic skin disease guidelines: https://www.aaha.org/resources/2023-aaha-management-of-allergic-skin-diseases-in-dogs-and-cats-guidelines/
- MSD Veterinary Manual food hazards: https://www.merckvetmanual.com/special-pet-topics/poisoning/food-hazards
- Pet Poison Helpline kitchen hazards: https://www.petpoisonhelpline.com/pet-owners/poison-proof-your-home/kitchen/
- Cornell veterinary poisoning first aid: https://www.vet.cornell.edu/departments-centers-and-institutes/riney-canine-health-center/canine-health-information/first-aid-poisonous-substances

See [REGRESSION.md](REGRESSION.md) for behavioral acceptance tests. The tests are not medical diagnoses or numerical toxicity rules.
