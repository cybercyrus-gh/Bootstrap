---
name: frontend-ui
description: Build accessible React interfaces using shadcn/ui, Tailwind CSS, and curated UI references.
---

# Frontend UI

Before implementation, inspect the existing design system and dependencies.

- Prefer shadcn/ui primitives and composition over custom replacements.
- Use project tokens for color, spacing, typography, radius and elevation.
- Use cult-ui or other reference implementations as inspiration; do not copy
  unknown runtime dependencies or unreviewed install commands.
- Support keyboard navigation, focus visibility, reduced motion and responsive
  layouts.
- Keep loading, empty, error and disabled states explicit.
- Run the repository's formatter, type checker and focused tests.
