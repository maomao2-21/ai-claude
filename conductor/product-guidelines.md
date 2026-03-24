# Product Guidelines - AI Code Agent Toolkit

## Communication Style
- **Professional & Direct:** All AI-generated responses, code review comments, and CLI outputs must be concise, technical, and focused on providing actionable feedback. Avoid excessive verbosity and focus on delivering high-value information.

## Error Handling & Reliability
- **Resilient Execution:** The system should favor graceful degradation and silent recovery for non-critical issues.
- **User-Centric Error Reporting:** Only fatal failures that require user intervention should interrupt the workflow. Non-critical errors should be handled internally or presented as non-intrusive warnings to maintain a smooth development experience.

## Technical Principles
- **Balanced Architecture:**
    - **Modularity:** Design components (skills, agents, commands) to be independent and reusable across different contexts.
    - **Simplicity:** Maintain high readability and straightforward logic to ensure the toolkit remains accessible to contributors and maintainers.
    - **Performance:** Ensure efficient execution and resource management to minimize latency during interactive use and automated reviews.
