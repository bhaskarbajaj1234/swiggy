# Swiggy Stay — 3–4 Minute Demo Script

Mapped to evaluation criteria: **Problem-Solution Fit**, **Core User Journey**, **Swiggy MCP Usage**, and **Feasibility**.

## Setup before recording
1. Launch app in default mock MCP mode (`flutter run`).
2. Keep **MCP debug pill** visible (enabled by default).
3. Start on the Onboarding screen.

---

## Shot 1 · Problem-Solution Fit & Onboarding (0:00 – 0:30)
- **Show:** Onboarding headline *"Predictable food spend, daily kitchen freshness"*.
- **Action:** Keep role on **Student**, pick **Muscle gain** fitness goal, select **Hostel Block B**, tap **Enter Swiggy Stay**.
- **Narration:** Hostel students hate variable daily food bills and low-protein mess food. Swiggy Stay is a single prepaid pass with two tiers inside the same wallet: Standard (1 credit, ₹150 cap) and High-Protein Low-Carb (1.5 credits, ₹220 cap).

## Shot 2 · Buy Starter Pass & Credit Model (0:30 – 1:00)
- **Show:** **Pass** tab → price comparison card (*Standard ₹150/meal eq. vs High-Protein ₹220/meal eq.*) + rollover rule (*max 2 unused credits*).
- **Action:** Tap **₹2,000** on **Starter (10 meals)** → mock payment sheet → **Pay ₹2,000 (Mock)**.
- **Narration:** Credits are stored in integer half-credit units so 1.5-credit deductions never have floating-point rounding bugs. The pass card displays both equivalents: *10 credits left (about 10 standard or 6 high-protein meals)*.

## Shot 3 · Swiggy MCP Kitchen Discovery & Tier Filter (1:00 – 1:30)
- **Show:** **Kitchens** tab loading with skeleton placeholders, then displaying 8 partner kitchens.
- **Action:** Tap **MCP · Mock** pill in the AppBar to briefly reveal `discover_kitchens` with latency. Then tap **High-Protein Low-Carb · 1.5 cr** filter chip.
- **Narration:** Kitchen discovery, menus, cart, ordering, tracking, and hostel addresses all route through our typed `SwiggyMcpClient` layer—switching to live Swiggy MCP is a single `--dart-define=USE_MOCK_MCP=false` flag. Macros come from a separate `NutritionCatalog` overlay merged in mappers.

## Shot 4 · Redeem Standard (10 → 9) & High-Protein (9 → 7.5) (1:30 – 2:15)
- **Action:** Open **MacroBox Kitchen** → tap **Redeem** on **Classic Rajma Chawal Box** (Standard, 1 credit) → show **₹0 to pay now** → confirm → briefly view live `OrderStatusStepper` (`placed → preparing`).
- **Action:** Go back → filter **High-Protein · 1.5 cr** → show green macro chips (`42g protein · 18g carbs · 348 kcal`) → redeem **Herb Grilled Chicken Bowl** (1.5 credits) → confirm.
- **Show:** Pass tab animated balance drops cleanly to **7.5 credits left** with transaction log entries.

## Shot 5 · Weekly Meal Planner (2:15 – 2:40)
- **Action:** Open **Planner** tab → tap **Dinner** on **Tomorrow** → choose a High-Protein meal.
- **Show:** Weekly protein summary updates (*"1 high-protein meal planned, about 42 g protein from these meals"*) and 1.5 credits move to *reserved*. Mention evening-before 8:00 PM local reminder.

## Shot 6 · Voice Assistant "Hey Stay" (English + Hinglish) (2:40 – 3:10)
- **Action:** Tap **Hey Stay** FAB → tap prompt **"kitni meals bachi hain"** → hear/read exact Hinglish balance reply.
- **Action:** Tap **"high protein lunch dikhao"** → show matched 30g+ protein cards with green badges.
- **Action:** Tap **"kal ka dinner high protein schedule karo"** → point out mandatory confirmation gate showing the 1.5-credit reservation before executing.

## Shot 7 · Cloud Kitchen Portal & Per-Tier AI Forecast (3:10 – 3:50)
- **Action:** **Profile** tab (briefly highlight *Protein via Meal Pass this month*) → **Switch to Cloud Kitchen Portal**.
- **Action:** On **Orders & Menu**, tap **Edit tier & macros** on an item and try lowering protein to `22g` while on High-Protein → show domain validation rejection.
- **Action:** Open **Forecast** tab → toggle **Standard** vs **High-Protein** → flip **Exam week** and **Rainy weather** chips → show `fl_chart` confidence band, plain-language "why" explanation, waste risk pill, and per-item prep plan.
- **Action:** Open **Earnings** tab → show revenue split by tier and higher **₹185 payout** per High-Protein meal vs ₹125 Standard.
- **Close:** Predictable spend for students, assured demand & zero-guesswork prep for kitchens, and higher ARPU + retention for Swiggy.
