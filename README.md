# 🛢️ Leak & Spill Reporting Bounty System

A decentralized platform for environmental protection! Citizens can report oil leaks and spills while earning STX bounties for verified submissions.

## 🌟 Features

- 📍 **Geo-tagged Reporting**: Submit precise location data for leaks and spills
- 💰 **STX Bounty Rewards**: Earn cryptocurrency for verified environmental reports  
- ✅ **Verification System**: Trained verifiers validate reports for accuracy
- 📊 **Reputation Tracking**: Build your environmental reporting credibility
- 🏆 **Community Driven**: Crowdsourced environmental monitoring
- 📸 **Evidence Support**: Attach photo hashes and witness accounts

## 🚀 Quick Start

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for transactions

### Installation

1. Clone the repository:
```bash
git clone https://github.com/your-username/Leak-Spill-Reporting-Bounty.git
cd Leak-Spill-Reporting-Bounty
```

2. Install dependencies:
```bash
npm install
```

3. Check the contract:
```bash
clarinet check
```

## 📋 Contract Functions

### 🏛️ Admin Functions

#### `add-verifier(verifier: principal)`
Add a new report verifier (contract owner only)

#### `remove-verifier(verifier: principal)`  
Remove a verifier (contract owner only)

#### `set-default-bounty-amount(amount: uint)`
Set the default bounty for new reports

### 📝 Reporting Functions

#### `submit-report(latitude, longitude, description, severity, photo-hash?, additional-notes?)`
Submit a new leak/spill report with:
- **latitude/longitude**: Coordinates (scaled by 1,000,000)
- **description**: Report details (10+ characters)
- **severity**: Scale of 1-5 (1=minor, 5=catastrophic)
- **photo-hash**: Optional photo evidence hash
- **additional-notes**: Optional additional information

**Example:**
```javascript
// Latitude: 40.7128° N = 40712800 (scaled)
// Longitude: 74.0060° W = -74006000 (scaled)
(contract-call? .leak-spill-reporting submit-report 
  40712800 -74006000 
  "Large oil spill near harbor area" 
  u4 
  (some "QmXxXxXxPhotoHash") 
  (some "Strong petroleum odor, affecting local wildlife"))
```

### ✅ Verification Functions

#### `verify-report(report-id: uint, is-valid: bool)`
Verify or reject a pending report (verifiers only)

#### `add-witness(report-id: uint)`
Add witness testimony to strengthen a report

### 💰 Bounty Functions

#### `claim-bounty(report-id: uint)`
Claim STX bounty for a verified report (reporters only)

#### `contribute-to-bounty-pool(amount: uint)`
Add STX to the community bounty pool

### 📊 Query Functions

#### `get-report(report-id: uint)`
Retrieve full report details

#### `get-user-stats(user: principal)`
Get user's reporting statistics and reputation

#### `get-contract-stats()`
View overall platform statistics

#### `get-reports-by-status(status: uint, limit: uint)`
Filter reports by status (0=pending, 1=verified, 2=rejected, 3=claimed)

#### `get-reports-in-area(min-lat, max-lat, min-lon, max-lon)`
Find all reports within geographic boundaries

## 🌍 Usage Examples

### Submit a Report
```bash
clarinet console
>>> (contract-call? .leak-spill-reporting submit-report 40712800 -74006000 "Oil leak from pipeline" u3 none none)
```

### Verify a Report (as verifier)
```bash
>>> (contract-call? .leak-spill-reporting verify-report u1 true)
```

### Claim Your Bounty
```bash
>>> (contract-call? .leak-spill-reporting claim-bounty u1)
```

### Check Your Stats
```bash
>>> (contract-call? .leak-spill-reporting get-user-stats tx-sender)
```

## 🎯 Report Severity Scale

| Level | Description | Examples |
|-------|-------------|----------|
| 1️⃣ | Minor | Small equipment leaks, contained spills |
| 2️⃣ | Moderate | Vehicle fuel leaks, small ground contamination |
| 3️⃣ | Significant | Pipeline leaks, moderate environmental impact |
| 4️⃣ | Major | Large spills affecting waterways or wildlife |
| 5️⃣ | Catastrophic | Major pipeline ruptures, widespread contamination |

## 💡 Coordinate System

Coordinates are stored as integers scaled by 1,000,000 for precision:
- **Example**: 40.7128° becomes 40,712,800
- **Range**: -90,000,000 to 90,000,000 (latitude), -180,000,000 to 180,000,000 (longitude)

## 🏅 Reputation System

Your reputation score is calculated based on:
- ✅ **Verified Reports**: +10 points per verified report  
- 💰 **Bounties Earned**: +1 point per 100,000 STX earned
- 📈 **Consistency**: Regular, accurate reporting builds trust

## 🔒 Security Features

- 👮 **Verifier System**: Only authorized verifiers can approve reports
- 💸 **Bounty Protection**: Claims require verified status
- 🚫 **Duplicate Prevention**: Status checks prevent double-claiming
- 🛡️ **Input Validation**: Coordinates and severity levels are validated

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality  
4. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

## 🌱 Environmental Impact

By using this platform, you're contributing to:
- 🌊 **Water Protection**: Early leak detection prevents contamination
- 🐟 **Wildlife Conservation**: Rapid response saves ecosystems  
- 🌍 **Community Health**: Cleaner environments for everyone
- 📊 **Data Collection**: Building environmental awareness through data

---

*Help protect our planet, one report at a time! 🌍💚*
