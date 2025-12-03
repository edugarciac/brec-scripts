# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

Private internal work repository hosted on Allianz GitHub Enterprise. Contains personal productivity scripts, documentation, and work-related utilities.

**Primary Git Remote**: `allianz` (https://github.developer.allianz.io/e-garcia-casas/internal_work.git)

### Directory Structure

- **travel_expenses/**: Python-based travel expense report generator for EA team
- **performance_reviews/**: Performance review documentation and Allianz People Attributes reference materials
- **personal_brand/**: Personal branding and professional development documentation
- **commands/**, **documents/**, **examples/**: Reserved directories for future organization

## Commands

### Travel Expenses Generator

Generate annual travel expense reports:
```bash
python3 travel_expenses/generate_ea_travel_expenses.py
```

Output: `EA_Team_Travel_Expenses_2026.xlsx` with multiple tabs:
- Team roster and location breakdown
- Barcelona offsite scenarios (1 or 2 per year)
- Individual regional travel estimates (26 trips)
- Budget summary and comparisons

**Dependencies**:
```bash
pip install openpyxl
```

### Git Operations

Push changes to private Allianz repository:
```bash
git push allianz main
```

## Code Architecture

### travel_expenses/generate_ea_travel_expenses.py

Self-contained Python script (~665 lines) that generates Excel-based travel expense projections.

**Configuration Constants**:
- `TEAM_COMPOSITION`: Geographic distribution (US: 1, Singapore: 1, India: 4, Germany: 6, Barcelona: 9)
- `COST_ESTIMATES`: Comprehensive cost dictionary including:
  - Business class flights for overseas travel (€2500-€3500)
  - Regional flights and short-haul travel
  - Hotels, meals, local transport per diem rates
  - Offsite organization costs (meeting rooms, team dinners)

**Tab Generation Architecture**:
Each function creates a standalone worksheet with professional formatting:
- `create_team_setup_tab()`: Member roster with location breakdown
- `create_barcelona_offsite_tab()`: Single 4-day offsite cost calculation
- `create_two_offsites_tab()`: Annual projection for two offsites
- `create_individual_travels_tab()`: Regional travel matrix (26 trips total)
- `create_summary_tab()`: Consolidated budget scenarios with comparison metrics

**Helper Functions**:
- `calculate_single_offsite_cost()`: Aggregates per-person travel + organization costs
- `calculate_individual_travels_cost()`: Sums all regional trip expenses

Uses openpyxl for Excel generation with professional styling (colors, fonts, borders, cell merging, alignment).

## Performance Reviews

### Allianz 4 People Attributes

Performance evaluations assess both WHAT (results/priorities) and HOW (People Attributes):

1. **Collaborative Leadership**: Empowerment, feedback, collaboration, wellbeing
2. **Customer and Market Excellence**: Technical excellence, continuous simplification, benchmark standards
3. **Entrepreneurship**: Risk-taking, ownership, innovation culture, honest failure
4. **Trust**: Integrity, diversity/inclusion, transparency, social responsibility

**Process**: Mid-year and end-year reviews with dual-manager evaluation (line + functional). Each priority and attribute includes comments and rating (Below/At/Above target).

**Reference Materials**: `performance_reviews/documents/` contains PDFs and PPTX with detailed attribute definitions and evaluation frameworks:
- `4 People Attributes and target behaviors.pdf`
- `The People Attributes.pdf`
- `People Attributes Interview Evaluation Sheet.pptx`
- `People Attributes Interview Guide.pdf`
- `EA-OKRS 2025.xlsx`: All priorities with person assignments (Y/N columns)

### Evaluation Structure

Performance reviews are separated into two sections:

**WHAT** (Results/Priorities):
- Individual set of priorities from EA-OKRS 2025
- Each priority requires comment + rating
- Overall WHAT rating

**HOW** (People Attributes):
- Four attributes, each requiring comment + rating:
  1. Collaborative Leadership
  2. Customer and Market Excellence
  3. Entrepreneurship
  4. Trust
- Overall HOW rating

**Rating Scale**: Below Target / At Target / Above Target

### Spanish Team Members

Current team roster for performance reviews:
- Snir Karat
- Alejandro Vivanco
- Livia Zornio
- Ayesha Temuri
- Felix Ferrando
- Riccardo Zanussi

### Performance Review Document Structure

Performance reviews should follow this standardized format in markdown files located in `performance_reviews/`:

#### Document Template Structure

```markdown
# [Name] - Performance Review

## WHAT: Results and Priorities

### [Priority Title]
**Rating: [At Target / Above Target / Below Target]**
[1-2 sentence comment describing achievements and impact. No blank line before this.]

### [Next Priority Title]
**Rating: [At Target / Above Target / Below Target]**
[1-2 sentence comment describing achievements and impact.]

[Repeat for each assigned priority from EA-OKRS 2025]

---

## HOW: People Attributes

### Collaborative Leadership
**RATING: [At Target / Above Target / Below Target]**
[1-2 sentence comment with specific examples of mentoring, team leadership, or collaboration.]

### Customer and Market Excellence
**RATING: [At Target / Above Target / Below Target]**
[1-2 sentence comment with examples of quality improvements or customer satisfaction.]

### Entrepreneurship
**RATING: [At Target / Above Target / Below Target]**
[1-2 sentence comment with examples of creative problem-solving or initiative-taking.]

### Trust
**RATING: [At Target / Above Target / Below Target]**
[1-2 sentence comment with examples of dependability and trust-building.]

---

## Overall Individual Performance Assessment

**WHAT: [At Target / Above Target / Below Target]**
**HOW: [At Target / Above Target / Below Target]**

[1-2 sentence summary highlighting key achievements and readiness for next level.]

---

## Development Areas

### [Development Area Title]

[Opening paragraph: 2-3 sentences describing the issue, with specific examples.]

**Recommended Actions:**

- [Specific action 1]
- [Specific action 2]
- [Specific action 3]
- [Specific action 4]
- [Specific action 5]

[Closing sentence on expected outcome and career impact.]
```

#### Writing Guidelines

**IMPORTANT: Be Concise** - Performance reviews must be brief and direct. Avoid lengthy explanations.

**IMPORTANT: Use Compact Formatting**:
- No blank line between section title (###) and rating line (**Rating:**)
- No blank line between rating line and content
- Only one blank line between sections
- This compact format improves readability and reduces visual clutter

**For Priorities (WHAT section)**:
- **Keep to 1-2 sentences maximum per priority**
- Be specific about achievements and deliverables
- Focus on business value and organizational impact
- Use action-oriented language (drove, implemented, established, enhanced)
- Include concrete examples when possible
- Highlight problem-solving and resourcefulness

**For People Attributes (HOW section)**:
- **Keep to 1-2 sentences maximum per attribute**
- Provide specific behavioral examples
- Connect attributes to observable actions
- Reference specific projects, initiatives, or interactions
- Align language with Allianz People Attributes definitions
- Avoid lengthy descriptions

**For Development Areas**:
- **Keep total section to 2-3 paragraphs maximum**
- Be direct but constructive in opening paragraph (2-3 sentences)
- Use bullet points for recommended actions (5 max)
- Add brief concluding sentence on expected outcome
- Provide specific examples or patterns
- Explain business impact and career relevance
- Frame as growth opportunities

**Tone and Style**:
- Professional and objective
- Action-oriented and specific
- Balanced (recognize strengths, address gaps)
- Forward-looking (focus on growth and development)
- **Concise and direct - avoid wordiness**
- Use concrete examples and outcomes

**Rating Calibration**:
- **Above Target**: Consistently exceeds expectations, demonstrates next-level capabilities
- **At Target**: Meets all expectations, delivers solid performance
- **Below Target**: Does not fully meet expectations, requires significant improvement

#### Reference Documents

When writing performance reviews, consult:
1. `EA-OKRS 2025.xlsx`: Individual priority assignments
2. `performance_reviews/documents/`: People Attributes definitions and frameworks
3. Previous review cycle notes and feedback
4. Specific project deliverables and contributions
5. Feedback from peers, stakeholders, and customers