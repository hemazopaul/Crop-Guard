# Crop Insurance Smart Contract

A comprehensive decentralized crop insurance system built on the Stacks blockchain using Clarity smart contracts. This system allows farmers to purchase crop insurance policies and automatically file claims based on weather data triggers.

## Overview

The Crop Insurance Smart Contract provides a decentralized insurance solution for agricultural risks. Farmers can purchase insurance policies for their crops, and claims are automatically processed based on weather data provided by authorized oracles. The system supports multiple crop types and uses weather thresholds to determine damage percentages and claim amounts.

## Features

- **Policy Creation**: Farmers can create insurance policies for various crop types
- **Weather-Based Claims**: Automated claim processing based on weather triggers
- **Oracle Integration**: Weather data provided by authorized oracles
- **Multiple Crop Support**: Supports wheat, corn, rice, soybeans, and cotton
- **Risk-Based Pricing**: Premium calculation based on crop type and risk factors
- **Emergency Controls**: Contract owner emergency functions

## Contract Components

### Data Structures

#### Policies
- Policy ID (unique identifier)
- Farmer address
- Crop type
- Farm location
- Coverage amount
- Premium amount
- Start and end blocks
- Policy status
- Creation timestamp

#### Claims
- Claim ID (unique identifier)
- Policy ID reference
- Farmer address
- Claim amount
- Damage percentage
- Weather trigger description
- Claim status
- Filing and processing timestamps

#### Weather Data
- Location identifier
- Date/block height
- Temperature (Celsius)
- Rainfall (millimeters)
- Humidity (percentage)
- Wind speed (km/h)
- Oracle address
- Update timestamp

### Constants and Limits

#### Policy Limits
- Minimum premium: 1 STX
- Maximum coverage: 100,000 STX
- Maximum funding amount: 1,000,000 STX
- Minimum policy duration: 1 day (144 blocks)
- Maximum policy duration: 1 year (52,560 blocks)

#### Weather Limits
- Temperature range: -50°C to 60°C
- Maximum rainfall: 1,000mm
- Maximum humidity: 100%
- Maximum wind speed: 300 km/h

#### Crop Types
1. Wheat (Risk rate: 1.5%)
2. Corn (Risk rate: 2.0%)
3. Rice (Risk rate: 1.8%)
4. Soybeans (Risk rate: 1.6%)
5. Cotton (Risk rate: 2.2%)

#### Policy Status
1. Active
2. Expired
3. Claimed
4. Cancelled

#### Claim Status
1. Pending
2. Approved
3. Rejected
4. Paid

## Core Functions

### Read-Only Functions

#### `get-policy (policy-id uint)`
Retrieves policy information by policy ID.

**Returns**: Policy data or none if not found

#### `get-claim (claim-id uint)`
Retrieves claim information by claim ID.

**Returns**: Claim data or none if not found

#### `get-weather-data (location string-ascii-50) (date uint)`
Retrieves weather data for a specific location and date.

**Returns**: Weather data or none if not found

#### `get-farmer-policies (farmer principal)`
Retrieves all policy IDs associated with a farmer.

**Returns**: List of policy IDs

#### `calculate-premium (coverage-amount uint) (crop-type uint) (duration-blocks uint)`
Calculates premium amount based on coverage, crop type, and duration.

**Returns**: Premium amount in microSTX

#### `is-policy-active (policy-id uint)`
Checks if a policy is currently active.

**Returns**: Boolean indicating policy status

### Public Functions

#### `create-policy (crop-type uint) (farm-location string-ascii-50) (coverage-amount uint) (duration-blocks uint)`
Creates a new insurance policy for a farmer.

**Parameters**:
- `crop-type`: Type of crop (1-5)
- `farm-location`: Farm location identifier
- `coverage-amount`: Insurance coverage in microSTX
- `duration-blocks`: Policy duration in blocks

**Returns**: Policy ID on success

**Requirements**:
- Valid crop type
- Valid location string
- Coverage amount within limits
- Duration within acceptable range
- Sufficient STX balance for premium payment

#### `file-claim (policy-id uint) (weather-trigger string-ascii-20)`
Files an insurance claim for a policy.

**Parameters**:
- `policy-id`: ID of the policy to claim against
- `weather-trigger`: Description of weather event

**Returns**: Claim ID on success

**Requirements**:
- Caller must be the policy owner
- Policy must be active and not expired
- Weather data must be available for the farm location
- Weather conditions must meet trigger thresholds

#### `process-claim (claim-id uint) (approved bool)`
Processes a pending claim (contract owner only).

**Parameters**:
- `claim-id`: ID of the claim to process
- `approved`: Whether to approve or reject the claim

**Returns**: Boolean indicating success

**Requirements**:
- Caller must be contract owner
- Claim must be in pending status
- If approved, contract must have sufficient balance

#### `update-weather-data (location string-ascii-50) (temperature int) (rainfall uint) (humidity uint) (wind-speed uint)`
Updates weather data for a location (authorized oracles only).

**Parameters**:
- `location`: Location identifier
- `temperature`: Temperature in Celsius
- `rainfall`: Rainfall in millimeters
- `humidity`: Humidity percentage
- `wind-speed`: Wind speed in km/h

**Returns**: Boolean indicating success

**Requirements**:
- Caller must be an authorized oracle
- All weather parameters must be within valid ranges

#### `cancel-policy (policy-id uint)`
Cancels an active policy with partial refund.

**Parameters**:
- `policy-id`: ID of the policy to cancel

**Returns**: Refund amount

**Requirements**:
- Caller must be the policy owner
- Policy must be active
- 50% premium refund is processed

### Administrative Functions

#### `add-oracle (oracle principal)`
Authorizes a new weather oracle (contract owner only).

#### `remove-oracle (oracle principal)`
Deauthorizes a weather oracle (contract owner only).

#### `fund-contract (amount uint)`
Adds funds to the contract for claim payouts.

#### `withdraw-funds (amount uint)`
Withdraws funds from the contract (contract owner only).

#### `emergency-pause ()`
Emergency function to pause contract operations (contract owner only).

## Weather Trigger Conditions

Claims are automatically approved when weather conditions meet the following thresholds:

### Drought Conditions
- Rainfall < 10mm: Triggers claim evaluation
- Rainfall < 5mm: 80% damage
- Rainfall < 10mm: 50% damage

### Flood Conditions
- Rainfall > 200mm: Triggers claim evaluation
- Rainfall > 300mm: 90% damage
- Rainfall > 200mm: 60% damage

### Frost Conditions
- Temperature < -5°C: Triggers claim evaluation
- Temperature < -10°C: 95% damage
- Temperature < -5°C: 70% damage

### Heat Stress
- Temperature > 45°C: Triggers claim evaluation
- Temperature > 50°C: 85% damage
- Temperature > 45°C: 55% damage

### Wind Damage
- Wind speed > 80 km/h: Triggers claim evaluation
- Wind speed > 120 km/h: 75% damage
- Wind speed > 80 km/h: 45% damage

## Error Codes

- `u100`: Unauthorized access
- `u101`: Policy not found
- `u102`: Policy expired
- `u103`: Policy already exists
- `u104`: Insufficient payment
- `u105`: Claim already processed
- `u106`: Invalid parameters
- `u107`: Policy not active
- `u108`: Claim period expired
- `u109`: Weather data not available
- `u110`: Oracle not authorized
- `u111`: Invalid string input
- `u112`: Invalid amount

## Security Features

- **Input Validation**: All inputs are validated for type, range, and format
- **Access Control**: Role-based permissions for different functions
- **Oracle Authorization**: Only authorized oracles can update weather data
- **Emergency Controls**: Contract owner can pause operations if needed
- **Balance Checks**: Sufficient balance validation before transfers

## Integration

The contract can be integrated with:
- Weather data providers (APIs)
- Frontend applications for farmers
- Oracle networks for decentralized data feeds
- Insurance marketplace platforms