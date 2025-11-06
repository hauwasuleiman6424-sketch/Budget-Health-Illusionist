## Description

This PR introduces two smart contracts that gamify personal finance management through behavioral pattern analysis and proactive subscription monitoring.

### Contracts Added

**receipt-red-flag-minifier.clar** (348 lines)
- Analyzes receipt line items for impulse purchase indicators
- Flags keywords like "express shipping", "limited edition", "premium", and "exclusive"
- Calculates risk levels based on red flag frequency
- Tracks user spending patterns and impulse purchase ratios
- Maintains comprehensive statistics across all users

**subscription-amnesia-simulator.clar** (460 lines)
- Tracks subscription services and free trials
- Predicts cancellation probability based on user behavior history
- Sends reminders before trial expirations
- Calculates potential savings from forgotten subscriptions
- Monitors service-level statistics and cancellation trends

## Features

### Receipt Analysis System
- **Line Item Tracking**: Store individual purchase items with descriptions and amounts
- **Red Flag Detection**: Automatic identification of high-risk purchase keywords
- **Risk Scoring**: Multi-level risk assessment (low, medium, high, critical)
- **User Analytics**: Track total spending, impulse purchase ratios, and behavioral trends
- **Global Statistics**: System-wide metrics for receipts analyzed and red flags found

### Subscription Management
- **Trial Monitoring**: Track free trials with expiration dates
- **Behavioral Prediction**: Calculate likelihood of forgotten cancellations based on history
- **Smart Reminders**: Proactive alerts for high-risk trial expirations
- **Savings Calculation**: Estimate money saved through better subscription management
- **Service Insights**: Aggregate data on popular services and cancellation patterns

## Technical Details

### Architecture Decisions
- **No Cross-Contract Calls**: Each contract operates independently for security and simplicity
- **Principal-Based Auth**: All functions verify caller ownership before modifications
- **On-Chain Storage**: Complete data persistence using Clarity maps and data variables
- **Block-Height Timestamps**: Leverages Stacks blockchain height for time tracking

### Data Structures

**Receipt Red Flag Minifier:**
- `receipts` - Main receipt records with totals and risk assessments
- `line-items` - Individual purchase items with flagging status
- `user-stats` - Aggregated user behavior metrics
- `receipt-item-counter` - Item tracking per receipt

**Subscription Amnesia Simulator:**
- `subscriptions` - Service subscriptions with trial periods and probabilities
- `user-behavior` - Historical cancellation patterns and spending
- `reminders` - Sent notifications with acknowledgment tracking
- `service-stats` - Platform-wide service analytics

### Key Functions

#### Public Functions
- `add-receipt` / `add-line-item` - Record purchases and flag impulse items
- `register-subscription` - Track new services and predict forgetting likelihood
- `cancel-subscription` - Update behavior patterns based on cancellation timing
- `send-reminder` / `acknowledge-reminder` - Notification management
- `flag-receipt` - Manual risk level override

#### Read-Only Functions
- `get-receipt` / `get-subscription` - Retrieve individual records
- `get-user-stats` / `get-user-behavior` - Access user analytics
- `calculate-impulse-ratio` - Percentage of receipts with red flags
- `calculate-potential-savings` - Estimated savings from better subscription management
- `needs-reminder` - Check if subscription requires notification

## Testing

Both contracts pass `clarinet check` validation with no errors.

**Warnings**: The contracts have 20 warnings related to "potentially unchecked data" which are expected for user-input fields like descriptions, service names, and IDs. These are intentional design decisions to allow flexible data entry.

## Security Considerations

- All sensitive operations require caller to be the data owner
- Input validation on amounts and counts prevents invalid data
- No external contract calls reduce attack surface
- Principal-based authentication ensures privacy
- Comprehensive error codes for debugging

## Use Cases

1. **Personal Finance Tracking**: Individuals can analyze their spending habits and identify impulse purchase patterns
2. **Subscription Management**: Users can track trial subscriptions and receive reminders before charges
3. **Behavioral Insights**: Historical data reveals patterns in spending and subscription management
4. **Budget Planning**: Risk scores and analytics inform better financial decisions
5. **Savings Optimization**: Identify unnecessary expenses and forgotten subscriptions

## Future Enhancements

Potential additions outside current scope:
- Export functionality for spending reports
- Integration with calendar systems for reminders
- Machine learning model training from aggregated patterns
- Gamification with achievement badges
- Social features for shared accountability

## Contract Metrics

- **Total Lines**: 808 lines of Clarity code
- **Public Functions**: 12 across both contracts
- **Read-Only Functions**: 18 query interfaces
- **Private Functions**: 13 helper functions
- **Data Maps**: 11 storage structures
- **Error Codes**: 9 comprehensive error types

---

Ready for review and deployment to devnet/testnet.
