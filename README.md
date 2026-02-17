# Plant Parent Failure Monitoring

A blockchain-based system for tracking houseplant care failures and the inevitable journey from optimism to compost. This project chronicles the reality gap between "easy care" label promises and actual plant survival outcomes.

## Overview

The Plant Parent Failure Monitoring system consists of two smart contracts that work together to provide transparent, immutable tracking of houseplant care attempts and their outcomes. Whether you're documenting your struggle with IKEA succulents or logging how quickly watering reminders become background noise, this system provides the brutal honesty every plant parent needs.

## System Architecture

### Contract 1: IKEA Plant Survival Rate Tracker
Tracks the actual survival days of plants versus their promised "easy care" label claims. This contract allows plant parents to:
- Register new plants with their purchase date and promised care difficulty
- Log daily check-ins to track survival progress
- Record the eventual demise (or miraculous survival) of plants
- Calculate survival rates against marketing promises
- Generate statistics on which plant types over-promise the most

### Contract 2: Watering Schedule Abandonment Speed Tracker
Documents the timeline of watering schedule abandonment. This contract enables users to:
- Create watering schedules with intended frequency
- Log actual watering events
- Track when app reminders start being ignored
- Measure the degradation of care commitment over time
- Calculate the "abandonment velocity" for different plant types

## Features

### Core Functionality
- **Immutable Plant Records**: Once a plant is registered, its journey is permanently recorded on the blockchain
- **Survival Metrics**: Transparent calculation of actual vs. promised care difficulty
- **Time-Series Tracking**: Monitor the decline of watering discipline with precision
- **Statistical Analysis**: Aggregate data across all plant parents to reveal universal truths
- **Honest Documentation**: No judgment, just data about the optimism-to-compost pipeline

### Data Tracked
- Plant species and purchase source
- Promised care level vs. actual maintenance required
- Daily survival status
- Watering schedule creation and adherence
- Time until complete abandonment
- Cause of plant demise (underwatering, overwatering, mysterious brown spots, etc.)

## Smart Contract Details

### IKEA Plant Survival Rate
- **Data Structures**: Plant registry with timestamps, survival counters, and outcome records
- **Key Functions**: Register plant, log daily status, record plant death, calculate survival statistics
- **Access Control**: Public read access, owner-controlled write operations
- **Events**: Plant registered, status updated, final outcome recorded

### Watering Schedule Abandonment Speed
- **Data Structures**: Schedule registry, actual watering logs, reminder dismissal tracking
- **Key Functions**: Create schedule, log watering event, track reminder interactions, calculate abandonment metrics
- **Access Control**: User-specific schedules with public aggregate statistics
- **Events**: Schedule created, watering logged, reminder dismissed, abandonment threshold reached

## Use Cases

1. **Personal Accountability**: Track your own plant care failures with brutal honesty
2. **Research**: Contribute to the collective understanding of plant care reality gaps
3. **IKEA Feedback**: Provide evidence for "easy care" label accuracy
4. **App Development**: Build notification systems that adapt to observed abandonment patterns
5. **Community Building**: Share and compare plant failure stories with fellow struggling plant parents

## Technical Stack

- **Language**: Clarity (for Stacks blockchain)
- **Development Tool**: Clarinet
- **Testing Framework**: Built-in Clarinet testing
- **Deployment**: Stacks blockchain (mainnet/testnet)

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- A history of plant care attempts (successful or otherwise)

### Installation
```bash
git clone https://github.com/ameerat336-source/Plant-Parent-Failure-Monitoring.git
cd Plant-Parent-Failure-Monitoring
clarinet check
```

### Running Tests
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contract Interaction Examples

### Register a New Plant
```clarity
(contract-call? .ikea-plant-survival-rate register-plant 
  "Succulent" 
  "IKEA" 
  u1 
  "Requires water once a month")
```

### Create Watering Schedule
```clarity
(contract-call? .watering-schedule-abandonment-speed create-schedule 
  u1 
  u7 
  "Water every 7 days")
```

### Log Plant Status
```clarity
(contract-call? .ikea-plant-survival-rate log-daily-status u1 true)
```

## Data Privacy

All data is stored on-chain and is publicly accessible. No personal identifying information is required to use the system. Your plant failures are anonymous unless you choose to associate them with your wallet address publicly.

## Contributing

Contributions welcome! Whether you want to add new tracking metrics, improve statistical calculations, or document additional failure modes, please feel free to submit PRs.

## Future Enhancements

- Integration with plant identification apps
- Automated reminder systems that learn from abandonment patterns
- NFT minting for plants that miraculously survive beyond expectations
- Leaderboards for longest survival streaks
- Community challenges and plant care competitions

## License

MIT License - Feel free to use this system to document your own plant care journey.

## Acknowledgments

Dedicated to all the houseplants that didn't make it, and to the eternal optimism of plant parents everywhere who believe "this time will be different."

---

**Disclaimer**: This system is for tracking and documentation purposes only. Always consult proper plant care resources for actual care advice. Past plant failures do not guarantee future failures (but they're a pretty good indicator).
