// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

/// @title Poseidon2
/// @notice Poseidon2 hash function on Goldilocks field (p = 2^64 - 2^32 + 1)
/// @dev Compatible with plonky2 implementation
/// @dev Configuration: 12-element state, 8 full rounds, 22 partial rounds, S-box x^7
contract Poseidon2 {
    /*//////////////////////////////////////////////////////////////
                            CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Goldilocks prime: 2^64 - 2^32 + 1
    uint64 public constant GOLDILOCKS_PRIME = 18446744069414584321;

    /// @notice State width (plonky2 default)
    uint256 public constant WIDTH = 12;

    /// @notice Rate (number of elements absorbed per permutation)
    uint256 public constant RATE = 8;

    /// @notice Capacity
    uint256 public constant CAPACITY = 4;

    /// @notice Number of full rounds at start
    uint256 public constant HALF_FULL_ROUNDS = 4;

    /// @notice Number of partial rounds
    uint256 public constant PARTIAL_ROUNDS = 22;

    /// @notice Total full rounds
    uint256 public constant FULL_ROUNDS = 8;

    /*//////////////////////////////////////////////////////////////
                        GOLDILOCKS FIELD ARITHMETIC
    //////////////////////////////////////////////////////////////*/

    /// @notice Reduce a uint64 value modulo Goldilocks prime
    /// @param x Value to reduce
    /// @return Result in field [0, GOLDILOCKS_PRIME)
    function reduce(uint64 x) public pure returns (uint64) {
        // For uint64, we need to handle the case where x might be interpreted as >= p
        // Since p = 2^64 - 2^32 + 1, most uint64 values are already < p
        // Only values in range [p, 2^64) need reduction

        if (x >= GOLDILOCKS_PRIME) {
            return x - GOLDILOCKS_PRIME;
        }
        return x;
    }

    /// @notice Addition in Goldilocks field
    /// @param a First operand (must be in field)
    /// @param b Second operand (must be in field)
    /// @return Sum modulo Goldilocks prime
    function addGl(uint64 a, uint64 b) public pure returns (uint64) {
        uint128 sum = uint128(a) + uint128(b);
        if (sum >= GOLDILOCKS_PRIME) {
            return uint64(sum - GOLDILOCKS_PRIME);
        }
        return uint64(sum);
    }

    /// @notice Multiplication in Goldilocks field
    /// @param a First operand (must be in field)
    /// @param b Second operand (must be in field)
    /// @return Product modulo Goldilocks prime
    function mulGl(uint64 a, uint64 b) public pure returns (uint64) {
        // Use 128-bit arithmetic to prevent overflow
        uint128 product = uint128(a) * uint128(b);

        // Simple modulo operation for correctness
        // Can be optimized later using Goldilocks prime properties
        uint128 result = product % uint128(GOLDILOCKS_PRIME);

        return uint64(result);
    }

    /// @notice S-box operation: x^7 in Goldilocks field
    /// @param x Input value
    /// @return x^7 modulo Goldilocks prime
    function sbox(uint64 x) public pure returns (uint64) {
        // Compute x^7 using repeated squaring
        // x^7 = x * x^2 * x^4
        uint64 x2 = mulGl(x, x);        // x^2
        uint64 x4 = mulGl(x2, x2);      // x^4
        uint64 x3 = mulGl(x2, x);       // x^3
        return mulGl(x4, x3);           // x^7 = x^4 * x^3
    }

    /*//////////////////////////////////////////////////////////////
                        ROUND CONSTANTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Round constants for Poseidon2 Goldilocks (width=12)
    /// @dev Generated from HorizenLabs/poseidon2 reference implementation
    /// @dev Total: 30 rounds (4 full + 22 partial + 4 full)
    function getRoundConstants() internal pure returns (uint64[12][30] memory) {
        uint64[12][30] memory rc;

        // Round 0 (full)
        rc[0] = [uint64(0x13dcf33aba214f46), 0x30b3b654a1da6d83, 0x1fc634ada6159b56, 0x937459964dc03466, 0xedd2ef2ca7949924, 0xede9affde0e22f68, 0x8515b9d6bac9282d, 0x6b5c07b4e9e900d8, 0x1ec66368838c8a08, 0x9042367d80d1fbab, 0x400283564a3c3799, 0x4a00be0466bca75e];
        // Round 1 (full)
        rc[1] = [uint64(0x7913beee58e3817f), 0xf545e88532237d90, 0x22f8cb8736042005, 0x6f04990e247a2623, 0xfe22e87ba37c38cd, 0xd20e32c85ffe2815, 0x117227674048fe73, 0x4e9fb7ea98a6b145, 0xe0866c232b8af08b, 0x00bbc77916884964, 0x7031c0fb990d7116, 0x240a9e87cf35108f];
        // Round 2 (full)
        rc[2] = [uint64(0x2e6363a5a12244b3), 0x5e1c3787d1b5011c, 0x4132660e2a196e8b, 0x3a013b648d3d4327, 0xf79839f49888ea43, 0xfe85658ebafe1439, 0xb6889825a14240bd, 0x578453605541382b, 0x4508cda8f6b63ce9, 0x9c3ef35848684c91, 0x0812bde23c87178c, 0xfe49638f7f722c14];
        // Round 3 (full)
        rc[3] = [uint64(0x8e3f688ce885cbf5), 0xb8e110acf746a87d, 0xb4b2e8973a6dabef, 0x9e714c5da3d462ec, 0x6438f9033d3d0c15, 0x24312f7cf1a27199, 0x23f843bb47acbf71, 0x9183f11a34be9f01, 0x839062fbb9d45dbf, 0x24b56e7e6c2e43fa, 0xe1683da61c962a72, 0xa95c63971a19bfa7];

        // Partial rounds (4-25): only first element has non-zero constant
        rc[4] = [uint64(0x4adf842aa75d4316), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[5] = [uint64(0xf8fbb871aa4ab4eb), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[6] = [uint64(0x68e85b6eb2dd6aeb), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[7] = [uint64(0x07a0b06b2d270380), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[8] = [uint64(0xd94e0228bd282de4), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[9] = [uint64(0x8bdd91d3250c5278), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[10] = [uint64(0x209c68b88bba778f), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[11] = [uint64(0xb5e18cdab77f3877), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[12] = [uint64(0xb296a3e808da93fa), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[13] = [uint64(0x8370ecbda11a327e), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[14] = [uint64(0x3f9075283775dad8), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[15] = [uint64(0xb78095bb23c6aa84), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[16] = [uint64(0x3f36b9fe72ad4e5f), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[17] = [uint64(0x69bc96780b10b553), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[18] = [uint64(0x3f1d341f2eb7b881), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[19] = [uint64(0x4e939e9815838818), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[20] = [uint64(0xda366b3ae2a31604), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[21] = [uint64(0xbc89db1e7287d509), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[22] = [uint64(0x6102f411f9ef5659), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[23] = [uint64(0x58725c5e7ac1f0ab), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[24] = [uint64(0x0df5856c798883e7), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        rc[25] = [uint64(0xf7bb62a8da4c961b), 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];

        // Last 4 full rounds (26-29)
        rc[26] = [uint64(0xc68be7c94882a24d), 0xaf996d5d5cdaedd9, 0x9717f025e7daf6a5, 0x6436679e6e7216f4, 0x8a223d99047af267, 0xbb512e35a133ba9a, 0xfbbf44097671aa03, 0xf04058ebf6811e61, 0x5cca84703fac7ffb, 0x9b55c7945de6469f, 0x8e05bf09808e934f, 0x2ea900de876307d7];
        rc[27] = [uint64(0x7748fff2b38dfb89), 0x6b99a676dd3b5d81, 0xac4bb7c627cf7c13, 0xadb6ebe5e9e2f5ba, 0x2d33378cafa24ae3, 0x1e5b73807543f8c2, 0x09208814bfebb10f, 0x782e64b6bb5b93dd, 0xadd5a48eac90b50f, 0xadd4c54c736ea4b1, 0xd58dbb86ed817fd8, 0x6d5ed1a533f34ddd];
        rc[28] = [uint64(0x28686aa3e36b7cb9), 0x591abd3476689f36, 0x047d766678f13875, 0xa2a11112625f5b49, 0x21fd10a3f8304958, 0xf9b40711443b0280, 0xd2697eb8b2bde88e, 0x3493790b51731b3f, 0x11caf9dd73764023, 0x7acfb8f72878164e, 0x744ec4db23cefc26, 0x1e00e58f422c6340];
        rc[29] = [uint64(0x21dd28d906a62dda), 0xf32a46ab5f465b5f, 0xbfce13201f3f7e6b, 0xf30d2e7adb5304e2, 0xecdf4ee4abad48e9, 0xf94e82182d395019, 0x4ee52e3744d887c5, 0xa1341c7cac0083b2, 0x2302fb26c30c834a, 0xaea3c587273bf7d3, 0xf798e24961823ec7, 0x962deba3e9a2cd94];

        return rc;
    }

    /*//////////////////////////////////////////////////////////////
                        MATRIX OPERATIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Apply M4 matrix (cheap 4x4 MDS) to 4-element chunk
    /// @param input 4-element array
    function matrixM4(uint64[4] memory input) internal pure returns (uint64[4] memory) {
        uint64 t0 = addGl(input[0], input[1]);
        uint64 t1 = addGl(input[2], input[3]);
        uint64 t2 = addGl(addGl(input[1], input[1]), t1); // 2*input[1] + t1
        uint64 t3 = addGl(addGl(input[3], input[3]), t0); // 2*input[3] + t0
        uint64 t4 = addGl(addGl(addGl(t1, t1), t1), addGl(t1, t3)); // 4*t1 + t3
        uint64 t5 = addGl(addGl(addGl(t0, t0), t0), addGl(t0, t2)); // 4*t0 + t2
        uint64 t6 = addGl(t3, t5);
        uint64 t7 = addGl(t2, t4);

        return [t6, t5, t7, t4];
    }

    /// @notice Apply MDS matrix multiplication for external rounds
    /// @dev For t=12: applies M4 to each 4-element chunk, then adds stored sums
    /// @param state Current state
    /// @return New state after matrix multiplication
    function matrixMulExternal(uint64[12] memory state) internal pure returns (uint64[12] memory) {
        // Step 1: Apply M4 matrix to each 4-element chunk
        uint64[4] memory chunk0 = [state[0], state[1], state[2], state[3]];
        uint64[4] memory chunk1 = [state[4], state[5], state[6], state[7]];
        uint64[4] memory chunk2 = [state[8], state[9], state[10], state[11]];

        chunk0 = matrixM4(chunk0);
        chunk1 = matrixM4(chunk1);
        chunk2 = matrixM4(chunk2);

        // Step 2: Compute stored sums for each of 4 positions
        uint64[4] memory stored;
        for (uint l = 0; l < 4; l++) {
            stored[l] = addGl(addGl(chunk0[l], chunk1[l]), chunk2[l]);
        }

        // Step 3: Add stored sums to each element
        state[0] = addGl(chunk0[0], stored[0]);
        state[1] = addGl(chunk0[1], stored[1]);
        state[2] = addGl(chunk0[2], stored[2]);
        state[3] = addGl(chunk0[3], stored[3]);

        state[4] = addGl(chunk1[0], stored[0]);
        state[5] = addGl(chunk1[1], stored[1]);
        state[6] = addGl(chunk1[2], stored[2]);
        state[7] = addGl(chunk1[3], stored[3]);

        state[8] = addGl(chunk2[0], stored[0]);
        state[9] = addGl(chunk2[1], stored[1]);
        state[10] = addGl(chunk2[2], stored[2]);
        state[11] = addGl(chunk2[3], stored[3]);

        return state;
    }

    /// @notice Get internal matrix diagonal values
    /// @dev Generated from HorizenLabs/poseidon2 MAT_DIAG12_M_1
    function getInternalDiagonal() internal pure returns (uint64[12] memory) {
        return [
            uint64(0xc3b6c08e23ba9300),
            0xd84b5de94a324fb6,
            0x0d0c371c5b35b84f,
            0x7964f570e7188037,
            0x5daf18bbd996604b,
            0x6743bc47b9595257,
            0x5528b9362c59bb70,
            0xac45e25b7127b68b,
            0xa2077d7dfbb606b5,
            0xf3faac6faee378ae,
            0x0c6388b51545e883,
            0xd27dbb6944917b60
        ];
    }

    /// @notice Apply matrix multiplication for internal rounds
    /// @dev Internal matrix: diagonal elements + 1 everywhere else
    /// @param state Current state
    /// @return New state after matrix multiplication
    function matrixMulInternal(uint64[12] memory state) internal pure returns (uint64[12] memory) {
        uint64[12] memory diag = getInternalDiagonal();
        uint64[12] memory result;

        // Compute sum of all elements first
        uint64 sum = 0;
        for (uint i = 0; i < WIDTH; i++) {
            sum = addGl(sum, state[i]);
        }

        // For each position: diagonal[i] * state[i] + sum_of_others
        // Which equals: (diagonal[i] + 1) * state[i] + sum - state[i]
        // Simplified: diagonal[i] * state[i] + sum
        for (uint i = 0; i < WIDTH; i++) {
            result[i] = addGl(mulGl(diag[i], state[i]), sum);
        }

        return result;
    }

    /*//////////////////////////////////////////////////////////////
                        PERMUTATION FUNCTION
    //////////////////////////////////////////////////////////////*/

    /// @notice Apply Poseidon2 permutation to state
    /// @param state Input state (12 elements)
    /// @return Permuted state
    function permutation(uint64[12] memory state) public pure returns (uint64[12] memory) {
        uint64[12][30] memory rc = getRoundConstants();
        uint256 roundNum = 0;

        // First half of full rounds (4 rounds)
        for (uint r = 0; r < HALF_FULL_ROUNDS; r++) {
            // Add round constants
            for (uint i = 0; i < WIDTH; i++) {
                state[i] = addGl(state[i], rc[roundNum][i]);
            }

            // Apply S-box to all elements
            for (uint i = 0; i < WIDTH; i++) {
                state[i] = sbox(state[i]);
            }

            // Apply external matrix
            state = matrixMulExternal(state);

            roundNum++;
        }

        // Partial rounds (22 rounds)
        for (uint r = 0; r < PARTIAL_ROUNDS; r++) {
            // Add round constant (only to first element in Poseidon2)
            state[0] = addGl(state[0], rc[roundNum][0]);

            // Apply S-box to only first element
            state[0] = sbox(state[0]);

            // Apply internal matrix
            state = matrixMulInternal(state);

            roundNum++;
        }

        // Second half of full rounds (4 rounds)
        for (uint r = 0; r < HALF_FULL_ROUNDS; r++) {
            // Add round constants
            for (uint i = 0; i < WIDTH; i++) {
                state[i] = addGl(state[i], rc[roundNum][i]);
            }

            // Apply S-box to all elements
            for (uint i = 0; i < WIDTH; i++) {
                state[i] = sbox(state[i]);
            }

            // Apply external matrix
            state = matrixMulExternal(state);

            roundNum++;
        }

        return state;
    }

    /*//////////////////////////////////////////////////////////////
                        HASH FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Hash arbitrary-length input using sponge construction
    /// @param input Array of field elements to hash
    /// @return Hash output (4 field elements)
    function hash(uint64[] memory input) public pure returns (uint64[4] memory) {
        // Initialize state with zeros
        uint64[12] memory state;

        // Absorb phase
        uint256 i = 0;
        while (i < input.length) {
            // Absorb RATE elements at a time
            for (uint j = 0; j < RATE && i < input.length; j++) {
                state[j] = addGl(state[j], input[i]);
                i++;
            }

            // Apply permutation
            state = permutation(state);
        }

        // Squeeze phase: extract capacity elements
        uint64[4] memory output;
        for (uint j = 0; j < CAPACITY; j++) {
            output[j] = state[j];
        }

        return output;
    }

    /// @notice Hash two 4-element values into one (Merkle tree compression)
    /// @param left Left node (4 elements)
    /// @param right Right node (4 elements)
    /// @return Hash output (4 field elements)
    function twoToOne(uint64[4] memory left, uint64[4] memory right) public pure returns (uint64[4] memory) {
        // Initialize state with left and right values
        uint64[12] memory state;

        // Place left in first 4 positions
        for (uint i = 0; i < 4; i++) {
            state[i] = left[i];
        }

        // Place right in next 4 positions
        for (uint i = 0; i < 4; i++) {
            state[i + 4] = right[i];
        }

        // Positions 8-11 remain zero (capacity)

        // Apply permutation once
        state = permutation(state);

        // Extract output from first 4 positions
        uint64[4] memory output;
        for (uint i = 0; i < 4; i++) {
            output[i] = state[i];
        }

        return output;
    }
}
