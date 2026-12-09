# Prechecks

## Dockerfile: PASS

- **PASS** `editable_install_guidance`: Python installs are editable or test invocation is documented
- **PASS** `dockerfile_validation`: Dockerfile guidelines

## GitHub Repository: PASS

- **PASS** `repository_compliance`: Repository meets compliance requirements (500+ stars, permissive license, active maintenance)

## Plagiarism Review: PASS

- **PASS** `llm_dedup`: LLM compares against flagged similar problems (AI, only runs when prior plagiarism step finds candidates)

## Problem Description & Tests: PASS

- **PASS** `description_word_count`: Problem description stays within the hard word cap (pass ≤1000 words, fail >1000)
- **PASS** `utf8_validation`: Problem description should be valid UTF-8
- **PASS** `description_formatting`: Problem description doesn't look AI-generated (line wrapping, em-dashes)
- **PASS** `valid_test_patch`: Test patch applies correctly
- **PASS** `description_technical`: Problem description sanity checks (AI, up to 1 min)
- **PASS** `category_alignment`: Problem description matches the selected category
- **PASS** `predictable_test_names`: Test file names don't collide with predictable defaults (AI)
- **PASS** `test_patch_format`: Test patch sanity checks
- **PASS** `sequence_length_prediction`: Predicted Orion run length (advisory, up to 2 min)
  - Orion runs on this task are not predicted to fall under 200K tokens.
- **PASS** `plagiarism`: Problem is not plagiarized

## Solution Patch: PASS

- **PASS** `valid_solution_patch`: Solution patch is valid
