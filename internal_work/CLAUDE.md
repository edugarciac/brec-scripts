# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is a utility repository for internal work scripts and tools. Currently contains:
- **travel_expenses/**: Python script for generating EA team travel expense reports in Excel format

## Commands

### Travel Expenses Generator

Run the travel expenses report generator:
```bash
python3 travel_expenses/generate_ea_travel_expenses.py
```

This generates `EA_Team_Travel_Expenses_2026.xlsx` with multiple tabs showing:
- Team setup and composition
- Barcelona offsite scenarios (1 or 2 per year)
- Individual regional travel costs
- Summary with budget comparisons

### Dependencies

The travel expenses script requires:
```bash
pip install openpyxl
```

## Code Architecture

### travel_expenses/generate_ea_travel_expenses.py

A self-contained script that generates comprehensive Excel-based travel expense reports. Key components:

- **Configuration Constants**:
  - `TEAM_COMPOSITION`: Team member distribution across locations (US, Singapore, India, Germany, Barcelona)
  - `COST_ESTIMATES`: All travel cost estimates including flights (business class for overseas), hotels, meals, transport, and offsite organization costs

- **Tab Generation Functions**: Each function creates a specific worksheet:
  - `create_team_setup_tab()`: Team member roster and location breakdown
  - `create_barcelona_offsite_tab()`: Single 4-day offsite cost calculation
  - `create_two_offsites_tab()`: Annual cost for two offsites
  - `create_individual_travels_tab()`: Regional travel estimates (26 trips total)
  - `create_summary_tab()`: Two budget scenarios with comparison metrics

- **Helper Functions**:
  - `calculate_single_offsite_cost()`: Returns total cost for one Barcelona offsite including organization costs
  - `calculate_individual_travels_cost()`: Returns total for all regional trips with full expenses

The script uses openpyxl for Excel generation with professional formatting (colors, fonts, borders, merged cells).
