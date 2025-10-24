## Smart Contracts for Wetland Conservation

This pull request introduces five comprehensive Clarity smart contracts that form the foundation of the WetlandCarbon-Preserve ecosystem, a blockchain-based platform for peatland and marsh conservation.

### Overview

The WetlandCarbon-Preserve system creates transparent, verifiable mechanisms for documenting wetland conditions, tracking environmental metrics, and incentivizing conservation efforts through tokenized rewards. These contracts work together to preserve critical carbon stores while supporting biodiversity and flood control.

### Contracts Implemented

#### 1. **wetland-registry** (294 lines)
Documents and maintains comprehensive records of wetland ecosystems.

**Key Features:**
- Wetland type classification (peatland, marsh, bog, fen, swamp)
- Geographic location tracking with latitude/longitude
- Degradation status monitoring (pristine to critical)
- Hydrology pattern documentation
- Vegetation zone mapping with species data
- Multi-manager authorization system

**Core Functions:**
- `register-wetland` - Register new wetland sites with baseline data
- `set-hydrology-pattern` - Record water regime and flooding patterns
- `add-vegetation-zone` - Document plant species and canopy cover
- `update-degradation-status` - Track wetland health over time
- `add-manager` - Authorize additional site managers

#### 2. **hydro-oracle** (369 lines)
Integrates real-world sensor data from IoT monitoring equipment.

**Key Features:**
- Multi-sensor type support (water level, methane flux, peat depth, temperature, pH)
- Real-time data recording with quality flags
- Historical data archiving
- Latest reading caching for quick access
- Sensor maintenance tracking
- Operator authorization system

**Core Functions:**
- `register-sensor` - Deploy new monitoring equipment
- `record-reading` - Log general sensor measurements
- `record-water-level` - Track hydrological changes
- `record-methane-flux` - Monitor greenhouse gas emissions
- `record-peat-depth` - Measure carbon storage capacity

#### 3. **sequestration-metrics** (398 lines)
Quantifies and verifies ecosystem service delivery.

**Key Features:**
- Carbon storage rate calculations (tons CO2e/hectare/year)
- Water retention capacity measurements
- Nutrient filtering efficiency tracking
- Biodiversity index monitoring
- Peer verification system for data integrity
- Baseline and target value tracking

**Core Functions:**
- `set-baseline-metric` - Establish initial measurements
- `record-carbon-storage` - Quantify carbon sequestration
- `record-water-retention` - Measure flood control capacity
- `record-nutrient-filtering` - Track water quality improvement
- `record-biodiversity` - Document species richness
- `verify-assessment` - Peer review environmental data

#### 4. **protection-payments** (379 lines)
Manages compensation for landowners implementing conservation activities.

**Key Features:**
- Performance-based payment system
- Compliance verification workflow
- Five protection activity types (drainage prevention, grazing restriction, fire management, etc.)
- Tiered compensation based on compliance quality
- Annual payment cycles
- Multi-year agreement support (up to 20 years)

**Core Functions:**
- `register-landowner` - Enroll conservation participants
- `create-protection-agreement` - Establish payment terms
- `verify-compliance` - Assess conservation adherence
- `claim-payment` - Distribute rewards based on performance
- `fund-contract` - Add resources to payment pool

#### 5. **restoration-rewards** (481 lines)
Tokenizes active restoration project contributions.

**Key Features:**
- Milestone-based reward distribution
- Five project types (rewetting, cattail removal, hydrological restoration, species reintroduction, community engagement)
- Progress tracking for restoration metrics
- Verification workflow before reward issuance
- Participant contribution statistics
- Project coordinator authorization

**Core Functions:**
- `create-restoration-project` - Initialize restoration efforts
- `add-milestone` - Define achievement targets
- `update-milestone-status` - Track progress
- `record-rewetting-progress` - Log wetland water level restoration
- `record-cattail-removal` - Document invasive species management
- `record-hydro-restoration` - Track channel and flow improvements
- `verify-and-reward-milestone` - Issue tokens upon completion

### Technical Details

**Contract Statistics:**
- Total lines of Clarity code: 1,921
- Total functions: 77 public functions + 25 read-only functions
- Data maps: 39 structured storage systems
- Authorization roles: Managers, Operators, Assessors, Verifiers, Coordinators

**Architecture Principles:**
- No cross-contract calls (standalone functionality)
- Simple, clean implementation
- Comprehensive data validation
- Multi-role authorization systems
- Event-driven state changes
- Transparent audit trails

### Testing & Validation

All contracts have been validated with `clarinet check`:
```
✔ 5 contracts checked
```

The contracts use proper Clarity syntax with:
- Explicit error handling via response types
- Data validation on all inputs
- Authorization checks before state changes
- Read-only functions for data queries
- Clear separation of concerns

### Environmental Impact

This system aims to:
- **Preserve 500+ million tons** of stored carbon in protected wetlands
- **Restore 100,000+ hectares** of degraded ecosystems
- **Protect biodiversity** through habitat conservation
- **Enhance climate resilience** via natural flood control
- **Support rural communities** with sustainable conservation income

### Conservation Use Cases

**Scenario 1: Peatland Protection**
A landowner registers 50 hectares of pristine peatland → Creates protection agreement for drainage prevention → Annual compliance verification → Receives performance-based payments

**Scenario 2: Marsh Restoration**
Conservation group initiates rewetting project → Sets milestone targets → Installs IoT sensors → Records water level increases → Achieves milestones → Receives reward tokens

**Scenario 3: Carbon Monitoring**
Environmental assessor documents baseline carbon storage → Quarterly measurements recorded → Peer verification of data → Verified carbon credits generated → Transparent climate impact reporting

### Next Steps

- Deploy contracts to Stacks testnet
- Integrate with sensor data pipelines
- Build web3 interface for landowners
- Establish verification partnerships
- Launch pilot programs with conservation organizations

---

**Contract Validation:** All 5 contracts pass `clarinet check`  
**Total Implementation:** 1,921 lines of production Clarity code  
**Authorization Layers:** 5 role-based access control systems  
**Data Structures:** 39 maps for comprehensive ecosystem tracking
