## Changes Made

This PR introduces the core smart contract infrastructure for the Inbox-Sanity-Quantum-Splitter system, implementing quantum-inspired email management on the Stacks blockchain.

### Contracts Added

#### 1. Schrödinger's Labeler (`schrodingers-labeler.clar`)

A 275-line contract implementing quantum state-based email prioritization:

**Core Features:**
- **Quantum State Management**: Emails exist in superposition until observed
- **State Collapse Mechanism**: Reading an email triggers priority determination
- **Priority Levels**: 5-tier system (critical, high, medium, low, trivial)
- **Probability Distribution**: Each email maintains quantum probability states
- **Batch Operations**: Process multiple emails simultaneously

**Public Functions:**
- `create-email`: Creates new email in superposition state
- `observe-email`: Collapses quantum state and assigns priority
- `batch-observe`: Process multiple emails at once
- `reset-email-state`: Return email to superposition

**Read-Only Functions:**
- `get-email-info`, `get-email-state`, `get-probability-distribution`
- `get-total-emails`, `get-total-observed`, `get-observation-rate`
- `get-user-email-count`, `get-priority-count`, `is-in-superposition`

**Data Structures:**
- Email tracking with sender, quantum state, priority, timestamps
- User statistics and priority distribution analytics
- Global entropy management for quantum calculations

#### 2. Temporal Snooze Engine (`temporal-snooze-engine.clar`)

A 365-line contract managing time-based email delivery:

**Core Features:**
- **Timeline Management**: 5 timeline categories (immediate to someday)
- **Temporal Locks**: Prevent early message access
- **Dynamic Scheduling**: Priority-boost adjusted delivery times
- **Temporal Windows**: Define specific time periods for delivery
- **Batch Delivery**: Process multiple ready messages

**Public Functions:**
- `create-message`: Schedule message with timeline and priority
- `deliver-message`: Deliver when temporal lock expires
- `extend-snooze`: Delay delivery further
- `cancel-snooze`: Immediate unlock
- `batch-deliver`: Process multiple messages
- `create-temporal-window`: Define custom time periods

**Read-Only Functions:**
- `get-message-info`, `is-message-ready`, `get-time-remaining`
- `get-total-messages`, `get-total-snoozed`, `get-total-delivered`
- `get-delivery-rate`, `get-user-message-stats`
- `get-timeline-count`, `get-temporal-window`, `is-window-active`

**Data Structures:**
- Message tracking with owner, timeline, snooze duration
- User message statistics (total and active counts)
- Timeline analytics and temporal window management

### Technical Implementation

**Architecture:**
- No cross-contract dependencies (as required)
- Clean separation of concerns
- Efficient data map structures
- Comprehensive error handling

**Clarity Best Practices:**
- Proper use of assertions and error codes
- Read-only vs public function separation
- Private helper functions for code organization
- Type-safe buffer and uint operations

**Block Height Usage:**
- Uses `stacks-block-height` for temporal calculations
- Tracks creation, observation, and delivery timestamps
- Implements temporal offset for testing flexibility

### Testing Status

✅ All contracts pass `clarinet check`
- schrodingers-labeler.clar: Syntax valid
- temporal-snooze-engine.clar: Syntax valid

### Line Count

- `schrodingers-labeler.clar`: 275 lines
- `temporal-snooze-engine.clar`: 365 lines
- **Total**: 640 lines of Clarity code

### Configuration Updates

- Updated `Clarinet.toml` with both contract definitions
- Created test scaffolding for both contracts
- Maintained project structure and naming conventions

## Why This Matters

This implementation provides a unique approach to email management by leveraging blockchain's immutable, deterministic nature combined with quantum-inspired state mechanics. The contracts enable:

1. **Trustless Priority Assignment**: No central authority determines importance
2. **Temporal Reliability**: Guaranteed delivery based on blockchain time
3. **User Sovereignty**: Full control over email states and timing
4. **Transparent Operations**: All actions recorded on-chain
5. **Composable Design**: Clean interfaces for future integrations

## Next Steps

After merge, the following can be built:
- Frontend interface for email management
- Integration with email providers
- Analytics dashboard for quantum states
- Advanced temporal scheduling algorithms
- Multi-user collaboration features

---

**Note:** Both contracts include comprehensive inline documentation and follow Clarity security best practices. The quantum mechanics concepts are implemented as deterministic algorithms suitable for blockchain execution.
