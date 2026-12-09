# Fetch log

| Call | OK | Note |
|---|---|---|
| page state | yes | 31 queries embedded in the page |
| backend url | yes | https://academic-jellyfish-943.convex.cloud |
| challenge <- problems:getWithLatestVersion | yes |  |
| prechecks <- stages:getValidationResults | yes |  |
| scope gate <- scopeGate:getScopeGate | yes |  |
| quality checks <- runDynamicChecks:getDynamicChecks | yes |  |
| check order <- runDynamicChecks:getCheckOrder | yes |  |
| trial qa <- fpReview:getFpCheckForVersion | yes |  |
| readiness <- submissionReadiness:getSubmissionReadiness | yes |  |
| rollout criteria <- runAgentRuns:getAgentRunCriteria | yes |  |
| submit verification <- deliveryVerify:getSubmitVerification | yes |  |
| versions <- problems:listVersions | yes |  |
| runs <- runAgentRuns:getAgentRuns | yes |  |
| run presets <- runAgentRuns:getRunPresets | yes |  |
| image status <- dockerImage:getImageStatus | yes |  |
| image build <- dockerImage:getLatestBuildJobForVersion | yes |  |
| image gate <- dockerImage:getImageBuildGate | yes |  |
| inline comments <- inlineComments:getForProblem | yes |  |
| review history <- reviews:getReviewHistory | yes |  |
| manager feedback <- managerReview:getManagerFeedbackHistory | yes |  |
| auto review | yes | not available (optional): orchestratorReview:getOrchestratorReview: [Request ID: be4b017dc948c364] Server Error |
| run Orion #1 | yes | 7 files |
| run Vega #1 | yes | 7 files |
| run Orion #1 | yes | 7 files |
| run Vega #2 | yes | 7 files |
| run Orion #1 · re-eval 1 | yes | 6 files; missing evalResult (not available) |
| run Vega #2 · re-eval 1 | yes | 6 files; missing evalResult (not available) |
| run Orion #1 · re-eval 1 | yes | 6 files; missing evalResult (not available) |
| run Vega #1 · re-eval 1 | yes | 6 files; missing evalResult (not available) |
| run Vega #3 | yes | 7 files |
| run Orion #1 | yes | 7 files |
| run Vega #4 | yes | 7 files |
| run Orion #2 | yes | 7 files |
| run Orion #1 · re-eval 1 | yes | 6 files; missing evalResult (not available) |
| run Vega #3 · re-eval 1 | yes | 6 files; missing evalResult (not available) |
| run Vega #4 · re-eval 1 | yes | 6 files; missing evalResult (not available) |
| run Orion #2 · re-eval 1 | yes | 6 files; missing evalResult (not available) |
| run Orion #1 | yes | 7 files |
