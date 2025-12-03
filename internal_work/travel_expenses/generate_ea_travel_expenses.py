#!/usr/bin/env python3
"""
EA Team Travel Expenses Estimation Generator
Generates Excel file with travel expense projections for 2026
"""

from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter
from datetime import datetime

# Team composition
TEAM_COMPOSITION = {
    'US': 1,
    'Singapore': 1,
    'India': 4,
    'Germany': 6,
    'Barcelona': 9
}

# Realistic cost estimates in EUR
COST_ESTIMATES = {
    # Flight costs (round trip) - BUSINESS CLASS for overseas
    'flight_us_barcelona': 3500,  # Business class long-haul
    'flight_singapore_barcelona': 3200,  # Business class long-haul
    'flight_india_barcelona': 2500,  # Business class long-haul
    'flight_germany_barcelona': 250,  # Economy/flexible short-haul Europe

    # Hotel per night (business hotel)
    'hotel_per_night': 150,

    # Meals per day (lunch + dinner, breakfast usually included in hotel)
    'meals_per_day': 60,

    # Local transport per day (taxis, metro)
    'transport_per_day': 30,

    # Regional flights (average)
    'flight_regional_us': 350,
    'flight_regional_europe': 150,
    'flight_regional_asia': 300,

    # Offsite organization costs (per offsite event)
    'offsite_meeting_rooms': 9000,  # Meeting rooms, team building, catering for 4 days
    'offsite_team_dinner': 50,  # Per person team dinner

    # Individual travel costs (per trip, 2-3 days average)
    'regional_hotel_per_night': 120,  # Regional hotel rate
    'regional_meals_per_day': 50,  # Meals for regional travel
    'regional_transport_per_day': 25,  # Local transport for regional travel
}

def create_team_setup_tab(ws):
    """Create team setup tab with member information"""
    # Title
    ws['A1'] = 'EA Team - Travel Expenses 2026'
    ws['A1'].font = Font(size=16, bold=True)
    ws.merge_cells('A1:C1')

    ws['A2'] = f'Generated: {datetime.now().strftime("%Y-%m-%d")}'
    ws['A2'].font = Font(italic=True)
    ws.merge_cells('A2:C2')

    # Headers
    headers = ['Member ID', 'Name', 'Location']
    ws.append([])
    ws.append(headers)
    header_row = ws.max_row

    for col_num, header in enumerate(headers, 1):
        cell = ws.cell(row=header_row, column=col_num)
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill(start_color="366092", end_color="366092", fill_type="solid")
        cell.alignment = Alignment(horizontal='center', vertical='center')

    # Generate team members
    member_id = 1

    for location, count in TEAM_COMPOSITION.items():
        for i in range(count):
            ws.append([
                f'EA-{member_id:03d}',
                f'Member {member_id}',
                location
            ])
            member_id += 1

    # Summary section
    ws.append([])
    ws.append(['Team Summary', '', ''])
    summary_row = ws.max_row
    ws[f'A{summary_row}'].font = Font(bold=True, size=12)

    ws.append(['Total Team Members:', len(list(TEAM_COMPOSITION.values())), ''])

    for location, count in TEAM_COMPOSITION.items():
        ws.append([f'{location}:', count, ''])

    # Column widths
    ws.column_dimensions['A'].width = 12
    ws.column_dimensions['B'].width = 20
    ws.column_dimensions['C'].width = 15

def create_barcelona_offsite_tab(ws, offsite_number=1):
    """Create Barcelona offsite expense estimation"""
    # Title
    title = f'Barcelona Offsite #{offsite_number} - 4 Days'
    ws['A1'] = title
    ws['A1'].font = Font(size=14, bold=True)
    ws.merge_cells('A1:G1')

    ws['A2'] = 'Assumption: All non-Barcelona team members travel to Barcelona for 4-day offsite'
    ws['A2'].font = Font(italic=True, size=10)
    ws.merge_cells('A2:G2')

    # Headers
    headers = ['Location', 'Travelers', 'Flight Cost', 'Hotel (3 nights)', 'Meals (4 days)', 'Transport (4 days)', 'Total per Location']
    ws.append([])
    ws.append(headers)
    header_row = ws.max_row

    for col_num, header in enumerate(headers, 1):
        cell = ws.cell(row=header_row, column=col_num)
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill(start_color="366092", end_color="366092", fill_type="solid")
        cell.alignment = Alignment(horizontal='center', vertical='center')

    # Calculate expenses per location
    total_offsite_cost = 0

    for location, count in TEAM_COMPOSITION.items():
        if location == 'Barcelona':
            continue  # Barcelona team members don't travel

        # Determine flight cost
        if location == 'US':
            flight_cost = COST_ESTIMATES['flight_us_barcelona']
        elif location == 'Singapore':
            flight_cost = COST_ESTIMATES['flight_singapore_barcelona']
        elif location == 'India':
            flight_cost = COST_ESTIMATES['flight_india_barcelona']
        elif location == 'Germany':
            flight_cost = COST_ESTIMATES['flight_germany_barcelona']

        hotel_cost = COST_ESTIMATES['hotel_per_night'] * 3  # 3 nights for 4 days
        meals_cost = COST_ESTIMATES['meals_per_day'] * 4
        transport_cost = COST_ESTIMATES['transport_per_day'] * 4

        cost_per_person = flight_cost + hotel_cost + meals_cost + transport_cost
        location_total = cost_per_person * count
        total_offsite_cost += location_total

        row_num = ws.max_row + 1
        ws.append([
            location,
            count,
            f'€{flight_cost:,.2f}',
            f'€{hotel_cost:,.2f}',
            f'€{meals_cost:,.2f}',
            f'€{transport_cost:,.2f}',
            f'€{location_total:,.2f}'
        ])

    # Subtotal for travel costs
    ws.append([])
    subtotal_row = ws.max_row + 1
    ws.append(['SUBTOTAL - Travel Costs', '', '', '', '', '', f'€{total_offsite_cost:,.2f}'])
    ws[f'A{subtotal_row}'].font = Font(bold=True, size=11)
    ws[f'G{subtotal_row}'].font = Font(bold=True, size=11)
    ws[f'G{subtotal_row}'].fill = PatternFill(start_color="D3D3D3", end_color="D3D3D3", fill_type="solid")

    # Offsite organization costs
    ws.append([])
    ws.append(['Offsite Organization', '', '', '', '', '', ''])
    org_row = ws.max_row
    ws[f'A{org_row}'].font = Font(bold=True, size=11)

    total_team = sum(TEAM_COMPOSITION.values())
    team_dinner_cost = COST_ESTIMATES['offsite_team_dinner'] * total_team
    meeting_rooms_cost = COST_ESTIMATES['offsite_meeting_rooms']
    organization_total = team_dinner_cost + meeting_rooms_cost

    ws.append(['Meeting Rooms (4 days)', '', '', '', '', '', f'€{meeting_rooms_cost:,.2f}'])
    ws.append([f'Team Dinner ({total_team} people)', '', '', '', '', '', f'€{team_dinner_cost:,.2f}'])

    ws.append([])
    org_subtotal_row = ws.max_row + 1
    ws.append(['SUBTOTAL - Organization', '', '', '', '', '', f'€{organization_total:,.2f}'])
    ws[f'A{org_subtotal_row}'].font = Font(bold=True, size=11)
    ws[f'G{org_subtotal_row}'].font = Font(bold=True, size=11)
    ws[f'G{org_subtotal_row}'].fill = PatternFill(start_color="D3D3D3", end_color="D3D3D3", fill_type="solid")

    # Grand total
    grand_total = total_offsite_cost + organization_total
    ws.append([])
    total_row = ws.max_row + 1
    ws.append(['TOTAL OFFSITE COST', '', '', '', '', '', f'€{grand_total:,.2f}'])
    ws[f'A{total_row}'].font = Font(bold=True, size=12)
    ws[f'G{total_row}'].font = Font(bold=True, size=12)
    ws[f'G{total_row}'].fill = PatternFill(start_color="FFD966", end_color="FFD966", fill_type="solid")

    # Breakdown section
    ws.append([])
    ws.append(['Expense Breakdown', '', '', '', '', '', ''])
    breakdown_row = ws.max_row
    ws[f'A{breakdown_row}'].font = Font(bold=True, size=11)

    traveling_members = sum(TEAM_COMPOSITION.values()) - TEAM_COMPOSITION['Barcelona']

    ws.append(['Total Traveling Members:', traveling_members, '', '', '', '', ''])
    ws.append(['Average Cost per Traveler:', f'€{total_offsite_cost/traveling_members:,.2f}', '', '', '', '', ''])
    ws.append(['Organization Costs:', f'€{organization_total:,.2f}', '', '', '', '', ''])
    ws.append(['Grand Total per Offsite:', f'€{grand_total:,.2f}', '', '', '', '', ''])

    # Column widths
    for col in range(1, 8):
        ws.column_dimensions[get_column_letter(col)].width = 18

def create_two_offsites_tab(ws):
    """Create tab for 2 Barcelona offsites per year"""
    # Title
    ws['A1'] = 'Two Barcelona Offsites per Year'
    ws['A1'].font = Font(size=14, bold=True)
    ws.merge_cells('A1:G1')

    ws['A2'] = 'Total annual cost for 2 Barcelona offsites (4 days each)'
    ws['A2'].font = Font(italic=True, size=10)
    ws.merge_cells('A2:G2')

    # Headers
    headers = ['Location', 'Travelers', 'Flight Cost (x2)', 'Hotel (x2)', 'Meals (x2)', 'Transport (x2)', 'Total per Location']
    ws.append([])
    ws.append(headers)
    header_row = ws.max_row

    for col_num, header in enumerate(headers, 1):
        cell = ws.cell(row=header_row, column=col_num)
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill(start_color="366092", end_color="366092", fill_type="solid")
        cell.alignment = Alignment(horizontal='center', vertical='center')

    # Calculate expenses per location (x2)
    total_cost = 0

    for location, count in TEAM_COMPOSITION.items():
        if location == 'Barcelona':
            continue

        if location == 'US':
            flight_cost = COST_ESTIMATES['flight_us_barcelona'] * 2
        elif location == 'Singapore':
            flight_cost = COST_ESTIMATES['flight_singapore_barcelona'] * 2
        elif location == 'India':
            flight_cost = COST_ESTIMATES['flight_india_barcelona'] * 2
        elif location == 'Germany':
            flight_cost = COST_ESTIMATES['flight_germany_barcelona'] * 2

        hotel_cost = COST_ESTIMATES['hotel_per_night'] * 3 * 2
        meals_cost = COST_ESTIMATES['meals_per_day'] * 4 * 2
        transport_cost = COST_ESTIMATES['transport_per_day'] * 4 * 2

        cost_per_person = flight_cost + hotel_cost + meals_cost + transport_cost
        location_total = cost_per_person * count
        total_cost += location_total

        ws.append([
            location,
            count,
            f'€{flight_cost:,.2f}',
            f'€{hotel_cost:,.2f}',
            f'€{meals_cost:,.2f}',
            f'€{transport_cost:,.2f}',
            f'€{location_total:,.2f}'
        ])

    # Subtotal for travel costs
    ws.append([])
    subtotal_row = ws.max_row + 1
    ws.append(['SUBTOTAL - Travel Costs (x2)', '', '', '', '', '', f'€{total_cost:,.2f}'])
    ws[f'A{subtotal_row}'].font = Font(bold=True, size=11)
    ws[f'G{subtotal_row}'].font = Font(bold=True, size=11)
    ws[f'G{subtotal_row}'].fill = PatternFill(start_color="D3D3D3", end_color="D3D3D3", fill_type="solid")

    # Offsite organization costs (x2)
    ws.append([])
    ws.append(['Offsite Organization (x2)', '', '', '', '', '', ''])
    org_row = ws.max_row
    ws[f'A{org_row}'].font = Font(bold=True, size=11)

    total_team = sum(TEAM_COMPOSITION.values())
    team_dinner_cost = COST_ESTIMATES['offsite_team_dinner'] * total_team * 2
    meeting_rooms_cost = COST_ESTIMATES['offsite_meeting_rooms'] * 2
    organization_total = team_dinner_cost + meeting_rooms_cost

    ws.append(['Meeting Rooms (x2)', '', '', '', '', '', f'€{meeting_rooms_cost:,.2f}'])
    ws.append([f'Team Dinners (x2, {total_team} people)', '', '', '', '', '', f'€{team_dinner_cost:,.2f}'])

    ws.append([])
    org_subtotal_row = ws.max_row + 1
    ws.append(['SUBTOTAL - Organization (x2)', '', '', '', '', '', f'€{organization_total:,.2f}'])
    ws[f'A{org_subtotal_row}'].font = Font(bold=True, size=11)
    ws[f'G{org_subtotal_row}'].font = Font(bold=True, size=11)
    ws[f'G{org_subtotal_row}'].fill = PatternFill(start_color="D3D3D3", end_color="D3D3D3", fill_type="solid")

    # Grand total
    grand_total = total_cost + organization_total
    ws.append([])
    total_row = ws.max_row + 1
    ws.append(['TOTAL (2 OFFSITES)', '', '', '', '', '', f'€{grand_total:,.2f}'])
    ws[f'A{total_row}'].font = Font(bold=True, size=12)
    ws[f'G{total_row}'].font = Font(bold=True, size=12)
    ws[f'G{total_row}'].fill = PatternFill(start_color="FFD966", end_color="FFD966", fill_type="solid")

    # Column widths
    for col in range(1, 8):
        ws.column_dimensions[get_column_letter(col)].width = 18

def create_individual_travels_tab(ws):
    """Create tab for individual regional travels"""
    # Title
    ws['A1'] = 'Individual Regional Travels'
    ws['A1'].font = Font(size=14, bold=True)
    ws.merge_cells('A1:I1')

    ws['A2'] = 'Assumption: 1 domestic trip per person (21 trips) + 5 additional trips = 26 total trips'
    ws['A2'].font = Font(italic=True, size=10)
    ws.merge_cells('A2:I2')

    # Headers
    headers = ['Region', 'Trips', 'Days', 'Flight', 'Hotel', 'Meals', 'Transport', 'Total Cost', 'Notes']
    ws.append([])
    ws.append(headers)
    header_row = ws.max_row

    for col_num, header in enumerate(headers, 1):
        cell = ws.cell(row=header_row, column=col_num)
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill(start_color="366092", end_color="366092", fill_type="solid")
        cell.alignment = Alignment(horizontal='center', vertical='center')

    # Regional travel estimates with full expenses
    # 1 trip per person (21 total) + 5 additional = 26 trips
    regional_travels = [
        ('US Domestic', 2, 3, COST_ESTIMATES['flight_regional_us'], '1 per person + 1 additional'),
        ('Asia Regional', 7, 2, COST_ESTIMATES['flight_regional_asia'], '5 per person + 2 additional'),
        ('Europe Regional', 17, 2, COST_ESTIMATES['flight_regional_europe'], '15 per person + 2 additional'),
    ]

    total_individual_travel_cost = 0

    for region, trips, days, flight_cost, notes in regional_travels:
        # Calculate costs per trip
        hotel_nights = days - 1  # Assuming last day doesn't need hotel
        hotel_cost = COST_ESTIMATES['regional_hotel_per_night'] * hotel_nights
        meals_cost = COST_ESTIMATES['regional_meals_per_day'] * days
        transport_cost = COST_ESTIMATES['regional_transport_per_day'] * days

        cost_per_trip = flight_cost + hotel_cost + meals_cost + transport_cost
        total = trips * cost_per_trip
        total_individual_travel_cost += total

        ws.append([
            region,
            trips,
            days,
            f'€{flight_cost * trips:,.2f}',
            f'€{hotel_cost * trips:,.2f}',
            f'€{meals_cost * trips:,.2f}',
            f'€{transport_cost * trips:,.2f}',
            f'€{total:,.2f}',
            notes
        ])

    # Total row
    ws.append([])
    total_row = ws.max_row + 1
    total_trips = sum(t[1] for t in regional_travels)
    ws.append(['TOTAL REGIONAL TRAVELS', total_trips, '', '', '', '', '', f'€{total_individual_travel_cost:,.2f}', ''])
    ws[f'A{total_row}'].font = Font(bold=True, size=12)
    ws[f'H{total_row}'].font = Font(bold=True, size=12)
    ws[f'H{total_row}'].fill = PatternFill(start_color="FFD966", end_color="FFD966", fill_type="solid")

    # Breakdown section
    ws.append([])
    ws.append(['Expense Breakdown', '', '', '', '', '', '', '', ''])
    breakdown_row = ws.max_row
    ws[f'A{breakdown_row}'].font = Font(bold=True, size=11)

    total_team = sum(TEAM_COMPOSITION.values())
    ws.append([f'Team Members: {total_team}', '', '', '', '', '', '', '', ''])
    ws.append([f'Trips per Person (avg): {total_trips / total_team:.1f}', '', '', '', '', '', '', '', ''])
    ws.append(['Average Days per Trip:', f'{sum(t[2] * t[1] for t in regional_travels) / total_trips:.1f}', '', '', '', '', '', '', ''])
    ws.append(['Average Cost per Trip:', f'€{total_individual_travel_cost / total_trips:,.2f}', '', '', '', '', '', '', ''])

    # Column widths
    ws.column_dimensions['A'].width = 20
    ws.column_dimensions['B'].width = 10
    ws.column_dimensions['C'].width = 10
    ws.column_dimensions['D'].width = 15
    ws.column_dimensions['E'].width = 15
    ws.column_dimensions['F'].width = 15
    ws.column_dimensions['G'].width = 15
    ws.column_dimensions['H'].width = 18
    ws.column_dimensions['I'].width = 30

def create_summary_tab(ws, offsite_1_cost, offsite_2_cost, individual_cost):
    """Create summary tab with two budget scenarios"""
    # Title
    ws['A1'] = 'EA Team Annual Travel Expenses Summary'
    ws['A1'].font = Font(size=16, bold=True, color="FFFFFF")
    ws['A1'].fill = PatternFill(start_color="203864", end_color="203864", fill_type="solid")
    ws.merge_cells('A1:E1')

    ws['A2'] = f'Budget Period: 2026 | Currency: EUR (€)'
    ws['A2'].font = Font(size=10, italic=True)
    ws.merge_cells('A2:E2')

    # ===== SCENARIO 1: 1 OFFSITE =====
    ws.append([])
    ws.append(['SCENARIO 1: One Barcelona Offsite per Year', '', '', '', ''])
    scenario1_title_row = ws.max_row
    ws[f'A{scenario1_title_row}'].font = Font(size=14, bold=True, color="FFFFFF")
    ws[f'A{scenario1_title_row}'].fill = PatternFill(start_color="4472C4", end_color="4472C4", fill_type="solid")
    ws.merge_cells(f'A{scenario1_title_row}:E{scenario1_title_row}')

    # Headers for Scenario 1
    ws.append(['Expense Category', 'Details', 'Cost (EUR)', 'Percentage', ''])
    header_row = ws.max_row

    for col_num in range(1, 5):
        cell = ws.cell(row=header_row, column=col_num)
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill(start_color="366092", end_color="366092", fill_type="solid")
        cell.alignment = Alignment(horizontal='center', vertical='center')

    # Calculate Scenario 1 total
    scenario1_total = offsite_1_cost + individual_cost

    # Scenario 1 expenses
    expenses_s1 = [
        ('Barcelona Offsite', '4 days, 12 travelers + organization', offsite_1_cost),
        ('Individual Regional Travels', '26 trips: 1 per person + 5 additional', individual_cost),
    ]

    for category, details, cost in expenses_s1:
        percentage = (cost / scenario1_total) * 100
        ws.append([category, details, f'€{cost:,.2f}', f'{percentage:.1f}%', ''])

    # Scenario 1 Total
    ws.append([])
    total_row_s1 = ws.max_row + 1
    ws.append(['TOTAL SCENARIO 1', '', f'€{scenario1_total:,.2f}', '100.0%', ''])

    for col in ['A', 'C', 'D']:
        ws[f'{col}{total_row_s1}'].font = Font(bold=True, size=12)
        ws[f'{col}{total_row_s1}'].fill = PatternFill(start_color="FFD966", end_color="FFD966", fill_type="solid")

    # ===== SCENARIO 2: 2 OFFSITES =====
    ws.append([])
    ws.append([])
    ws.append(['SCENARIO 2: Two Barcelona Offsites per Year', '', '', '', ''])
    scenario2_title_row = ws.max_row
    ws[f'A{scenario2_title_row}'].font = Font(size=14, bold=True, color="FFFFFF")
    ws[f'A{scenario2_title_row}'].fill = PatternFill(start_color="70AD47", end_color="70AD47", fill_type="solid")
    ws.merge_cells(f'A{scenario2_title_row}:E{scenario2_title_row}')

    # Headers for Scenario 2
    ws.append(['Expense Category', 'Details', 'Cost (EUR)', 'Percentage', ''])
    header_row = ws.max_row

    for col_num in range(1, 5):
        cell = ws.cell(row=header_row, column=col_num)
        cell.font = Font(bold=True, color="FFFFFF")
        cell.fill = PatternFill(start_color="366092", end_color="366092", fill_type="solid")
        cell.alignment = Alignment(horizontal='center', vertical='center')

    # Calculate Scenario 2 total
    scenario2_total = offsite_2_cost + individual_cost

    # Scenario 2 expenses
    expenses_s2 = [
        ('Barcelona Offsite #1', '4 days, 12 travelers + organization', offsite_1_cost),
        ('Barcelona Offsite #2', '4 days, 12 travelers + organization', offsite_1_cost),
        ('Individual Regional Travels', '26 trips: 1 per person + 5 additional', individual_cost),
    ]

    for category, details, cost in expenses_s2:
        percentage = (cost / scenario2_total) * 100
        ws.append([category, details, f'€{cost:,.2f}', f'{percentage:.1f}%', ''])

    # Scenario 2 Total
    ws.append([])
    total_row_s2 = ws.max_row + 1
    ws.append(['TOTAL SCENARIO 2', '', f'€{scenario2_total:,.2f}', '100.0%', ''])

    for col in ['A', 'C', 'D']:
        ws[f'{col}{total_row_s2}'].font = Font(bold=True, size=12)
        ws[f'{col}{total_row_s2}'].fill = PatternFill(start_color="FFD966", end_color="FFD966", fill_type="solid")

    # ===== COMPARISON =====
    ws.append([])
    ws.append([])
    ws.append(['Budget Comparison', '', '', '', ''])
    comparison_row = ws.max_row
    ws[f'A{comparison_row}'].font = Font(size=13, bold=True)
    ws[f'A{comparison_row}'].fill = PatternFill(start_color="E7E6E6", end_color="E7E6E6", fill_type="solid")
    ws.merge_cells(f'A{comparison_row}:E{comparison_row}')

    comparison_data = [
        ('Scenario 1 (1 Offsite)', f'€{scenario1_total:,.2f}'),
        ('Scenario 2 (2 Offsites)', f'€{scenario2_total:,.2f}'),
        ('Difference', f'€{scenario2_total - scenario1_total:,.2f}'),
    ]

    for label, value in comparison_data:
        ws.append([label, value, '', '', ''])

    # Additional metrics
    ws.append([])
    ws.append(['Key Metrics', '', '', '', ''])
    metrics_row = ws.max_row
    ws[f'A{metrics_row}'].font = Font(bold=True, size=12)

    total_team = sum(TEAM_COMPOSITION.values())
    traveling_members = total_team - TEAM_COMPOSITION['Barcelona']

    metrics = [
        ('Total Team Members', str(total_team), '', '', ''),
        ('Barcelona-based Members', str(TEAM_COMPOSITION['Barcelona']), '', '', ''),
        ('Traveling Members (non-Barcelona)', str(traveling_members), '', '', ''),
        ('', '', '', '', ''),
        ('Scenario 1 - Avg Cost per Team Member', f'€{scenario1_total/total_team:,.2f}', '', '', ''),
        ('Scenario 1 - Avg Cost per Traveling Member', f'€{scenario1_total/traveling_members:,.2f}', '', '', ''),
        ('', '', '', '', ''),
        ('Scenario 2 - Avg Cost per Team Member', f'€{scenario2_total/total_team:,.2f}', '', '', ''),
        ('Scenario 2 - Avg Cost per Traveling Member', f'€{scenario2_total/traveling_members:,.2f}', '', '', ''),
    ]

    for metric_row in metrics:
        ws.append(list(metric_row))

    # Assumptions section
    ws.append([])
    ws.append(['Key Assumptions', '', '', '', ''])
    assumptions_row = ws.max_row
    ws[f'A{assumptions_row}'].font = Font(bold=True, size=12)

    assumptions = [
        '• BUSINESS CLASS flights for overseas travel (US, Singapore, India)',
        '• Offsite organization: €9,000 (meeting rooms, team building, catering) + €50/person team dinner',
        '• Individual travels: 1 domestic trip per person (21) + 5 additional = 26 total trips',
        '• Regional trips: 2-3 days each with full expenses (flight, hotel, meals, transport)',
        '• Offsite hotel rate: €150/night | Regional hotel: €120/night',
        '• Offsite meals: €60/day | Regional meals: €50/day',
        '• Offsite transport: €30/day | Regional transport: €25/day',
        '• Costs based on 2026 market estimates',
    ]

    for assumption in assumptions:
        ws.append([assumption, '', '', '', ''])

    # Column widths
    ws.column_dimensions['A'].width = 40
    ws.column_dimensions['B'].width = 30
    ws.column_dimensions['C'].width = 18
    ws.column_dimensions['D'].width = 15
    ws.column_dimensions['E'].width = 5

def calculate_single_offsite_cost():
    """Helper function to calculate cost of single Barcelona offsite (including organization)"""
    travel_cost = 0
    for location, count in TEAM_COMPOSITION.items():
        if location == 'Barcelona':
            continue

        if location == 'US':
            flight_cost = COST_ESTIMATES['flight_us_barcelona']
        elif location == 'Singapore':
            flight_cost = COST_ESTIMATES['flight_singapore_barcelona']
        elif location == 'India':
            flight_cost = COST_ESTIMATES['flight_india_barcelona']
        elif location == 'Germany':
            flight_cost = COST_ESTIMATES['flight_germany_barcelona']

        hotel_cost = COST_ESTIMATES['hotel_per_night'] * 3
        meals_cost = COST_ESTIMATES['meals_per_day'] * 4
        transport_cost = COST_ESTIMATES['transport_per_day'] * 4

        cost_per_person = flight_cost + hotel_cost + meals_cost + transport_cost
        travel_cost += cost_per_person * count

    # Add organization costs
    total_team = sum(TEAM_COMPOSITION.values())
    organization_cost = COST_ESTIMATES['offsite_meeting_rooms'] + (COST_ESTIMATES['offsite_team_dinner'] * total_team)

    return travel_cost + organization_cost

def calculate_individual_travels_cost():
    """Helper function to calculate total individual travel costs with full expenses"""
    # 1 trip per person (21 total) + 5 additional = 26 trips
    regional_travels = [
        (2, 3, COST_ESTIMATES['flight_regional_us']),  # US: 1 per person + 1 additional
        (7, 2, COST_ESTIMATES['flight_regional_asia']),  # Asia: 5 per person + 2 additional
        (17, 2, COST_ESTIMATES['flight_regional_europe']),  # Europe: 15 per person + 2 additional
    ]

    total = 0
    for trips, days, flight_cost in regional_travels:
        hotel_nights = days - 1
        hotel_cost = COST_ESTIMATES['regional_hotel_per_night'] * hotel_nights
        meals_cost = COST_ESTIMATES['regional_meals_per_day'] * days
        transport_cost = COST_ESTIMATES['regional_transport_per_day'] * days

        cost_per_trip = flight_cost + hotel_cost + meals_cost + transport_cost
        total += trips * cost_per_trip

    return total

def main():
    """Main function to generate the Excel file"""
    print("Generating EA Team Travel Expenses Excel...")

    # Create workbook
    wb = Workbook()

    # Calculate costs for summary
    offsite_1_cost = calculate_single_offsite_cost()
    offsite_2_cost = offsite_1_cost * 2  # 2 offsites
    individual_cost = calculate_individual_travels_cost()

    # Create tabs
    # Tab 1: Team Setup
    ws_team = wb.active
    ws_team.title = "Team Setup"
    create_team_setup_tab(ws_team)
    print("✓ Team Setup tab created")

    # Tab 2: 1 Barcelona Offsite
    ws_offsite1 = wb.create_sheet("1 Barcelona Offsite")
    create_barcelona_offsite_tab(ws_offsite1, offsite_number=1)
    print("✓ 1 Barcelona Offsite tab created")

    # Tab 3: 2 Barcelona Offsites
    ws_offsite2 = wb.create_sheet("2 Barcelona Offsites")
    create_two_offsites_tab(ws_offsite2)
    print("✓ 2 Barcelona Offsites tab created")

    # Tab 4: Individual Travels
    ws_individual = wb.create_sheet("Individual Regional Travels")
    create_individual_travels_tab(ws_individual)
    print("✓ Individual Regional Travels tab created")

    # Tab 5: Summary
    ws_summary = wb.create_sheet("Summary", 0)  # Insert as first tab
    create_summary_tab(ws_summary, offsite_1_cost, offsite_2_cost, individual_cost)
    print("✓ Summary tab created")

    # Save file
    output_file = 'EA_Team_Travel_Expenses_2026.xlsx'
    wb.save(output_file)
    print(f"\n✅ Excel file generated successfully: {output_file}")
    print(f"📊 Total Annual Travel Budget: €{offsite_1_cost + offsite_2_cost + individual_cost:,.2f}")

if __name__ == "__main__":
    main()
