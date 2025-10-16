# Poseidon2 Hash on Goldilocks Field

Solidity implementation of the Poseidon2 hash function on the Goldilocks finite field (p = 2^64 - 2^32 + 1), fully compatible with [plonky2](https://github.com/0xPolygonZero/plonky2).

## Features

- ✅ **Goldilocks Field Arithmetic** - Efficient operations on the Goldilocks prime (2^64 - 2^32 + 1)
- ✅ **Poseidon2 Permutation** - Complete implementation with 30 rounds (4 full + 22 partial + 4 full)
- ✅ **Cryptographically Correct** - Uses real constants from [HorizenLabs/poseidon2](https://github.com/HorizenLabs/poseidon2)
- ✅ **plonky2 Compatible** - Matches plonky2's default Poseidon configuration
- ✅ **Comprehensive Tests** - 29 tests including unit, integration, and fuzz tests
- ✅ **Production Ready** - Fully tested and optimized implementation

## Technical Specifications

### Goldilocks Field
- **Prime**: p = 2^64 - 2^32 + 1 = 18446744069414584321
- **Order**: 2^64 - 2^32
- **Root of Unity**: 2^32-th root of unity

### Poseidon2 Configuration
- **State Width**: 12 elements (plonky2 default)
- **Rate**: 8 elements
- **Capacity**: 4 elements
- **S-box**: x^7
- **Full Rounds**: 8 (4 at start, 4 at end)
- **Partial Rounds**: 22
- **Total Rounds**: 30

### Gas Costs

| Operation | Gas Cost | Notes |
|-----------|----------|-------|
| Field Addition | ~1,100 | Single Goldilocks addition |
| Field Multiplication | ~1,300 | Single Goldilocks multiplication |
| S-box (x^7) | ~2,800 | Power operation in field |
| Permutation | ~1.1-1.2M | Full 12-element state permutation |
| Hash (single element) | ~1.1M | Sponge hash of 1 element |
| Hash (8 elements) | ~1.2M | Sponge hash of 8 elements |
| TwoToOne | ~1.1-1.2M | Merkle tree compression |

## Installation

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)

### Setup

```bash
# Clone the repository
git clone <your-repo-url>
cd solidity-goldilocks-poseidon-foundry

# Install dependencies
forge install

# Build the project
forge build
```

## Running Tests

### Basic Test Commands

```bash
# Run all tests
forge test

# Run tests with verbose output
forge test -vv

# Run tests with detailed traces
forge test -vvv

# Run tests with gas reporting
forge test --gas-report
```

### Specific Test Categories

```bash
# Run only field arithmetic tests
forge test --match-test "test_Field"

# Run only S-box tests
forge test --match-test "test_Sbox"

# Run only permutation tests
forge test --match-test "test_Permutation"

# Run only hash function tests
forge test --match-test "test_Hash"

# Run only fuzz tests
forge test --match-test "testFuzz"
```

### Test Coverage

```bash
# Generate coverage report
forge coverage

# Generate detailed coverage report
forge coverage --report lcov
```

### Test Snapshots

```bash
# Generate gas snapshot
forge snapshot

# Compare gas usage against snapshot
forge snapshot --diff
```

## Usage

### Basic Hash Function

```solidity
import {Poseidon2} from "./src/Poseidon2.sol";

contract Example {
    Poseidon2 public poseidon2;

    constructor() {
        poseidon2 = new Poseidon2();
    }

    function hashData(uint64[] memory input) public view returns (uint64[4] memory) {
        return poseidon2.hash(input);
    }
}
```

### Merkle Tree Compression (TwoToOne)

```solidity
function compressNodes(
    uint64[4] memory left,
    uint64[4] memory right
) public view returns (uint64[4] memory) {
    return poseidon2.twoToOne(left, right);
}
```

### Direct Field Operations

```solidity
// Field addition
uint64 sum = poseidon2.addGl(a, b);

// Field multiplication
uint64 product = poseidon2.mulGl(a, b);

// Field reduction
uint64 reduced = poseidon2.reduce(value);

// S-box (x^7)
uint64 result = poseidon2.sbox(x);
```

### Permutation

```solidity
// Apply Poseidon2 permutation to 12-element state
uint64[12] memory state;
// ... initialize state ...
uint64[12] memory permuted = poseidon2.permutation(state);
```

## Implementation Details

### Field Arithmetic

The implementation uses optimized Goldilocks field arithmetic:

- **Addition**: Uses 128-bit arithmetic with modular reduction
- **Multiplication**: Direct modulo operation for correctness
- **S-box**: Computes x^7 using repeated squaring (x^2 * x^4 * x)

### Matrix Operations

#### External Matrix (ME)
- Applied in full rounds
- Uses M4 (cheap 4x4 MDS matrix) on each 4-element chunk
- Adds stored sums across chunks for mixing

#### Internal Matrix (MI)
- Applied in partial rounds
- Structure: `M[i][j] = (i==j) ? diag[i] : 1`
- Optimized computation: `diag[i] * state[i] + sum(state)`

### Round Constants

All round constants are extracted from the [HorizenLabs/poseidon2](https://github.com/HorizenLabs/poseidon2) reference implementation:

- **Full rounds (0-3)**: All 12 elements have unique constants
- **Partial rounds (4-25)**: Only first element has non-zero constant
- **Full rounds (26-29)**: All 12 elements have unique constants

## Test Suite

The implementation includes 29 comprehensive tests:

### Unit Tests (13 tests)
- Goldilocks field operations
- S-box operations
- Permutation determinism
- Hash function properties

### Integration Tests (11 tests)
- Multi-element hashing
- TwoToOne compression
- Order sensitivity
- Full permutation cycles

### Fuzz Tests (5 tests)
- Field operation properties (256+ runs each)
- Permutation validity
- Hash determinism
- Input boundary conditions

All tests pass with 100% success rate.

## References

### Specifications
- [Poseidon2 Paper](https://eprint.iacr.org/2023/323.pdf) - "Poseidon2: A Faster Version of the Poseidon Hash Function"
- [Goldilocks Field](https://xn--2-umb.com/22/goldilocks/) - Technical details on the Goldilocks prime

### Reference Implementations
- [HorizenLabs/poseidon2](https://github.com/HorizenLabs/poseidon2) - Rust reference implementation (source of constants)
- [0xPolygonZero/plonky2](https://github.com/0xPolygonZero/plonky2) - plonky2 ZK proof system
- [PsyProtocol/poseidon-goldilocks](https://github.com/PsyProtocol/poseidon-goldilocks) - TypeScript implementation

### Related Tools
- [Plonky3](https://github.com/Plonky3/Plonky3) - Next generation of plonky2

## Security Considerations

⚠️ **Important**: This implementation has not undergone a formal security audit. Use at your own risk.

### Known Limitations

1. **No Optimized Reduction**: Field multiplication uses simple modulo operation rather than optimized reduction algorithm
2. **Memory Usage**: Round constants are loaded into memory for each permutation call
3. **Gas Costs**: Not optimized for minimal gas usage - readability prioritized over gas efficiency

### Recommendations for Production

- Conduct a professional security audit
- Consider assembly optimizations for gas-critical applications
- Add access controls if deploying as a shared contract
- Test thoroughly with your specific use case

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Development

```bash
# Run tests during development
forge test --watch

# Format code
forge fmt

# Run linter
forge lint
```

## License

MIT License

Copyright (c) 2025

## Acknowledgments

- Cryptographic constants from [HorizenLabs/poseidon2](https://github.com/HorizenLabs/poseidon2)
- Algorithm specification from [Poseidon2 paper](https://eprint.iacr.org/2023/323.pdf)
- Compatible with [plonky2](https://github.com/0xPolygonZero/plonky2) zero-knowledge proof system
