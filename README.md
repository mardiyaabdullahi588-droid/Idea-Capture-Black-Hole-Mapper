# Idea-Capture-Black-Hole-Mapper

A Clarity smart contract system that charts where good ideas go after you swear you'll write them down. This project helps capture and manage those brilliant shower thoughts and midnight epiphanies before they disappear into the void.

## Overview

The Idea-Capture-Black-Hole-Mapper provides a decentralized solution for capturing and managing fleeting ideas that often get lost in the chaos of daily life. By leveraging blockchain technology, your ideas are permanently recorded and retrievable whenever inspiration strikes.

## Features

- **Persistent Idea Storage**: Store ideas permanently on the Stacks blockchain
- **Shower Thought Buffer**: Queue insights until you're ready to properly document them
- **Midnight Note Decryptor**: Transform cryptic late-night notes into actionable tasks
- **Ownership Tracking**: Each idea is associated with its creator
- **Priority Management**: Categorize and prioritize your captured thoughts
- **Status Tracking**: Monitor the lifecycle of each idea from capture to implementation

## Smart Contracts

### shower-thought-buffer
Queues insights until hands are dry and phone is unlocked. This contract provides:
- Temporary storage for quick idea captures
- Automatic timestamping
- Buffer management with capacity limits
- Idea retrieval and processing functions

### midnight-note-decryptor
Translates cryptic notes like "fix time problem with time??" into actionable tasks. Features include:
- Note parsing and interpretation
- Task extraction from ambiguous notes
- Priority assignment based on content
- Deadline suggestions
- Task categorization

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contracts

### Installation

1. Clone the repository:
```bash
git clone https://github.com/mardiyaabdullahi588-droid/Idea-Capture-Black-Hole-Mapper.git
cd Idea-Capture-Black-Hole-Mapper
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Development

Run tests:
```bash
npm test
```

Start local development console:
```bash
clarinet console
```

## Usage Examples

### Capturing a Shower Thought
```clarity
(contract-call? .shower-thought-buffer capture-idea 
    "What if clouds are just sky thoughts?" 
    u1)
```

### Decrypting a Midnight Note
```clarity
(contract-call? .midnight-note-decryptor decode-note 
    "fix time problem with time??" 
    u3)
```

### Retrieving Your Ideas
```clarity
(contract-call? .shower-thought-buffer get-user-ideas tx-sender)
```

## Architecture

The system uses a two-contract architecture:
1. **Buffer Layer** (shower-thought-buffer): Handles quick captures and temporary storage
2. **Processing Layer** (midnight-note-decryptor): Transforms raw ideas into structured tasks

Both contracts maintain their own data structures while allowing seamless idea flow between capture and actionable output.

## Data Structures

### Idea Format
- `id`: Unique identifier
- `content`: The idea text
- `creator`: Principal of the idea's creator
- `timestamp`: Block height when captured
- `priority`: Urgency level (1-5)
- `status`: Current state (captured, processed, completed)

### Task Format
- `id`: Unique identifier
- `original-note`: The cryptic source material
- `decoded-task`: Actionable task description
- `category`: Task classification
- `priority`: Importance level
- `deadline-suggestion`: Recommended completion timeframe

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is open source and available under the MIT License.

## Contact

Project maintained by [@mardiyaabdullahi588-droid](https://github.com/mardiyaabdullahi588-droid)

## Acknowledgments

Built with Clarity on the Stacks blockchain. Because good ideas deserve better than the back of a napkin.
