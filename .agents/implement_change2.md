Upgrade `POST /api/v1/ai/assist` and `ai_service.py` so the AI acts as a smart ERP Coworker/Copilot capable of BOTH general business/ERP Q&A and form creation/editing.

1. **Inject Master + Company Instructions:**
   - On every `/api/v1/ai/assist` request, fetch `"master_ai_instruction"` from `master_db.SystemConfig` AND fetch `company.company_context` from `master_db.Company`.
   - Build the LLM system prompt dynamically as:
     `{master_ai_instruction}\n\nCompany Business Context:\n{company.company_context}\n\nUnlocked Modules & Form Fields:\n{unlocked_schemas}`

2. **Unified Structured Output for Q&A + Form Actions:**
   - Update the LLM response schema to return:
     - `action`: `"chat_reply"` | `"open_and_fill"` | `"patch_form"` | `"module_locked"`
     - `reply`: `str` (Always populated! A natural, helpful coworker message—answering general questions, explaining company info, or confirming what fields were filled/changed on a form).
     - `target_entity`: `str | None` (`entity_code`, or `null` when `action == "chat_reply"`).
     - `patch_data`: `dict` (Empty `{}` when `action == "chat_reply"`).
   - Instruct the LLM:
     - For greetings, general questions, or questions about the company's products/policies/workflows, set `action = "chat_reply"` and answer helpfully in `reply` using `company_context`.
     - When asked to create a record (`active_entity` is null) or edit fields (`active_entity` is open), set `action = "open_and_fill"` or `"patch_form"`, populate `patch_data` with ONLY new or modified fields, and confirm the update in `reply`.
     - If asked to access a locked module, set `action = "module_locked"` and explain politely in `reply`.

Test `/api/v1/ai/assist` with both a general question and a form creation command.
