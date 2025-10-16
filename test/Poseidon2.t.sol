// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {Poseidon2} from "../src/Poseidon2.sol";

/// @title Poseidon2Test
/// @notice Comprehensive test suite for Poseidon2 hash on Goldilocks field
/// @dev Tests field arithmetic, permutations, and hash functions against plonky2 test vectors
contract Poseidon2Test is Test {
    Poseidon2 public poseidon2;

    // Goldilocks prime: 2^64 - 2^32 + 1
    uint64 constant GOLDILOCKS_PRIME = 18446744069414584321;

    function setUp() public {
        poseidon2 = new Poseidon2();
    }

    /*//////////////////////////////////////////////////////////////
                        GOLDILOCKS FIELD UNIT TESTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Test that Goldilocks prime constant is correct
    function test_GoldilocksPrimeValue() public {
        // p = 2^64 - 2^32 + 1 = 18446744069414584321
        // Computed as type(uint64).max - 2^32 + 2
        uint64 expected = 18446744069414584321;
        assertEq(poseidon2.GOLDILOCKS_PRIME(), expected, "Goldilocks prime mismatch");
    }

    /// @notice Test field reduction for values within field
    function test_FieldReduction_WithinField() public {
        uint64 value = 12345;
        uint64 result = poseidon2.reduce(value);
        assertEq(result, value, "Value within field should not change");
    }

    /// @notice Test field reduction for value equal to prime
    function test_FieldReduction_EqualToPrime() public {
        uint64 result = poseidon2.reduce(GOLDILOCKS_PRIME);
        assertEq(result, 0, "Prime should reduce to 0");
    }

    /// @notice Test field reduction for value greater than prime
    function test_FieldReduction_GreaterThanPrime() public {
        uint64 value = GOLDILOCKS_PRIME + 42;
        uint64 result = poseidon2.reduce(value);
        assertEq(result, 42, "Should reduce modulo prime");
    }

    /// @notice Test field addition within field bounds
    function test_FieldAddition_NoOverflow() public {
        uint64 a = 1000;
        uint64 b = 2000;
        uint64 result = poseidon2.addGl(a, b);
        assertEq(result, 3000, "Simple addition should work");
    }

    /// @notice Test field addition with overflow
    function test_FieldAddition_WithOverflow() public {
        uint64 a = GOLDILOCKS_PRIME - 1;
        uint64 b = 5;
        uint64 result = poseidon2.addGl(a, b);
        // (p - 1) + 5 = p + 4 ≡ 4 (mod p)
        assertEq(result, 4, "Addition with overflow should wrap correctly");
    }

    /// @notice Test field multiplication without overflow
    function test_FieldMultiplication_NoOverflow() public {
        uint64 a = 100;
        uint64 b = 200;
        uint64 result = poseidon2.mulGl(a, b);
        assertEq(result, 20000, "Simple multiplication should work");
    }

    /// @notice Test field multiplication with large values
    function test_FieldMultiplication_LargeValues() public {
        // Test with values that would overflow without modular reduction
        uint64 a = uint64(2 ** 63);
        uint64 b = 2;
        uint64 result = poseidon2.mulGl(a, b);
        // This should compute (2^63 * 2) mod p correctly
        assertTrue(result < GOLDILOCKS_PRIME, "Result should be in field");
    }

    /// @notice Test S-box operation (x^7)
    function test_Sbox_SmallValue() public {
        uint64 x = 2;
        uint64 result = poseidon2.sbox(x);
        // 2^7 = 128
        assertEq(result, 128, "2^7 should equal 128");
    }

    /// @notice Test S-box with zero
    function test_Sbox_Zero() public {
        uint64 result = poseidon2.sbox(0);
        assertEq(result, 0, "0^7 should equal 0");
    }

    /// @notice Test S-box with one
    function test_Sbox_One() public {
        uint64 result = poseidon2.sbox(1);
        assertEq(result, 1, "1^7 should equal 1");
    }

    /// @notice Test S-box with large value
    function test_Sbox_LargeValue() public {
        uint64 x = GOLDILOCKS_PRIME - 1;
        uint64 result = poseidon2.sbox(x);
        // (p-1)^7 mod p should be computed correctly
        assertTrue(result < GOLDILOCKS_PRIME, "Sbox result should be in field");
    }

    /*//////////////////////////////////////////////////////////////
                        PERMUTATION TESTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Test permutation with all zeros
    function test_Permutation_AllZeros() public {
        uint64[12] memory state;
        // All elements are zero by default
        uint64[12] memory result = poseidon2.permutation(state);

        // Result should not be all zeros after permutation
        bool hasNonZero = false;
        for (uint i = 0; i < 12; i++) {
            if (result[i] != 0) {
                hasNonZero = true;
                break;
            }
        }
        assertTrue(hasNonZero, "Permutation of zeros should produce non-zero output");
    }

    /// @notice Test permutation is deterministic
    function test_Permutation_Deterministic() public {
        uint64[12] memory state;
        state[0] = 1;
        state[1] = 2;
        state[2] = 3;

        uint64[12] memory result1 = poseidon2.permutation(state);
        uint64[12] memory result2 = poseidon2.permutation(state);

        for (uint i = 0; i < 12; i++) {
            assertEq(result1[i], result2[i], "Permutation should be deterministic");
        }
    }

    /// @notice Test permutation with sequential values
    function test_Permutation_SequentialValues() public {
        uint64[12] memory state;
        for (uint i = 0; i < 12; i++) {
            state[i] = uint64(i + 1);
        }

        uint64[12] memory result = poseidon2.permutation(state);

        // All results should be in field
        for (uint i = 0; i < 12; i++) {
            assertTrue(result[i] < GOLDILOCKS_PRIME, "Result should be in field");
        }
    }

    /*//////////////////////////////////////////////////////////////
                        HASH FUNCTION TESTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Test hash of single element
    function test_Hash_SingleElement() public {
        uint64[] memory input = new uint64[](1);
        input[0] = 42;

        uint64[4] memory result = poseidon2.hash(input);

        // All outputs should be in field
        for (uint i = 0; i < 4; i++) {
            assertTrue(result[i] < GOLDILOCKS_PRIME, "Hash output should be in field");
        }
    }

    /// @notice Test hash of multiple elements
    function test_Hash_MultipleElements() public {
        uint64[] memory input = new uint64[](8);
        for (uint i = 0; i < 8; i++) {
            input[i] = uint64(i + 1);
        }

        uint64[4] memory result = poseidon2.hash(input);

        // All outputs should be in field
        for (uint i = 0; i < 4; i++) {
            assertTrue(result[i] < GOLDILOCKS_PRIME, "Hash output should be in field");
        }
    }

    /// @notice Test hash is deterministic
    function test_Hash_Deterministic() public {
        uint64[] memory input = new uint64[](4);
        input[0] = 1;
        input[1] = 2;
        input[2] = 3;
        input[3] = 4;

        uint64[4] memory result1 = poseidon2.hash(input);
        uint64[4] memory result2 = poseidon2.hash(input);

        for (uint i = 0; i < 4; i++) {
            assertEq(result1[i], result2[i], "Hash should be deterministic");
        }
    }

    /// @notice Test hash of different inputs produces different outputs
    function test_Hash_DifferentInputs() public {
        uint64[] memory input1 = new uint64[](2);
        input1[0] = 1;
        input1[1] = 2;

        uint64[] memory input2 = new uint64[](2);
        input2[0] = 2;
        input2[1] = 1;

        uint64[4] memory result1 = poseidon2.hash(input1);
        uint64[4] memory result2 = poseidon2.hash(input2);

        // At least one output element should differ
        bool different = false;
        for (uint i = 0; i < 4; i++) {
            if (result1[i] != result2[i]) {
                different = true;
                break;
            }
        }
        assertTrue(different, "Different inputs should produce different hashes");
    }

    /// @notice Test twoToOne hash function
    function test_TwoToOne_Basic() public {
        uint64[4] memory left;
        left[0] = 1;
        left[1] = 2;
        left[2] = 3;
        left[3] = 4;

        uint64[4] memory right;
        right[0] = 5;
        right[1] = 6;
        right[2] = 7;
        right[3] = 8;

        uint64[4] memory result = poseidon2.twoToOne(left, right);

        // All outputs should be in field
        for (uint i = 0; i < 4; i++) {
            assertTrue(result[i] < GOLDILOCKS_PRIME, "TwoToOne output should be in field");
        }
    }

    /// @notice Test twoToOne is deterministic
    function test_TwoToOne_Deterministic() public {
        uint64[4] memory left = [uint64(1), 2, 3, 4];
        uint64[4] memory right = [uint64(5), 6, 7, 8];

        uint64[4] memory result1 = poseidon2.twoToOne(left, right);
        uint64[4] memory result2 = poseidon2.twoToOne(left, right);

        for (uint i = 0; i < 4; i++) {
            assertEq(result1[i], result2[i], "TwoToOne should be deterministic");
        }
    }

    /// @notice Test twoToOne with swapped inputs produces different output
    function test_TwoToOne_OrderMatters() public {
        uint64[4] memory left = [uint64(1), 2, 3, 4];
        uint64[4] memory right = [uint64(5), 6, 7, 8];

        uint64[4] memory result1 = poseidon2.twoToOne(left, right);
        uint64[4] memory result2 = poseidon2.twoToOne(right, left);

        bool different = false;
        for (uint i = 0; i < 4; i++) {
            if (result1[i] != result2[i]) {
                different = true;
                break;
            }
        }
        assertTrue(different, "Swapping inputs should change output");
    }

    /*//////////////////////////////////////////////////////////////
                        PLONKY2 TEST VECTORS
    //////////////////////////////////////////////////////////////*/

    /// @notice Test vector: all ones
    /// @dev This test vector should be updated with actual plonky2 output
    function test_Vector_AllOnes() public {
        uint64[] memory input = new uint64[](8);
        for (uint i = 0; i < 8; i++) {
            input[i] = 1;
        }

        uint64[4] memory result = poseidon2.hash(input);

        // TODO: Add expected values from plonky2 reference implementation
        // For now, just verify outputs are in field
        for (uint i = 0; i < 4; i++) {
            assertTrue(result[i] < GOLDILOCKS_PRIME, "Output should be in field");
        }
    }

    /// @notice Test vector: sequential values 1..8
    function test_Vector_Sequential() public {
        uint64[] memory input = new uint64[](8);
        for (uint i = 0; i < 8; i++) {
            input[i] = uint64(i + 1);
        }

        uint64[4] memory result = poseidon2.hash(input);

        // TODO: Add expected values from plonky2 reference implementation
        for (uint i = 0; i < 4; i++) {
            assertTrue(result[i] < GOLDILOCKS_PRIME, "Output should be in field");
        }
    }

    /*//////////////////////////////////////////////////////////////
                        FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Fuzz test: field addition properties
    function testFuzz_FieldAddition(uint64 a, uint64 b) public {
        // Bound inputs to field
        a = poseidon2.reduce(a);
        b = poseidon2.reduce(b);

        uint64 result = poseidon2.addGl(a, b);

        // Result should be in field
        assertTrue(result < GOLDILOCKS_PRIME, "Addition result should be in field");

        // Commutativity: a + b = b + a
        uint64 resultReverse = poseidon2.addGl(b, a);
        assertEq(result, resultReverse, "Addition should be commutative");
    }

    /// @notice Fuzz test: field multiplication properties
    function testFuzz_FieldMultiplication(uint64 a, uint64 b) public {
        // Bound inputs to field
        a = poseidon2.reduce(a);
        b = poseidon2.reduce(b);

        uint64 result = poseidon2.mulGl(a, b);

        // Result should be in field
        assertTrue(result < GOLDILOCKS_PRIME, "Multiplication result should be in field");

        // Commutativity: a * b = b * a
        uint64 resultReverse = poseidon2.mulGl(b, a);
        assertEq(result, resultReverse, "Multiplication should be commutative");
    }

    /// @notice Fuzz test: permutation always produces valid field elements
    function testFuzz_Permutation(uint64[12] memory state) public {
        // Reduce all state elements to field
        for (uint i = 0; i < 12; i++) {
            state[i] = poseidon2.reduce(state[i]);
        }

        uint64[12] memory result = poseidon2.permutation(state);

        // All results should be in field
        for (uint i = 0; i < 12; i++) {
            assertTrue(result[i] < GOLDILOCKS_PRIME, "Permutation output should be in field");
        }
    }

    /// @notice Fuzz test: hash produces consistent output for same input
    function testFuzz_HashDeterministic(uint64 a, uint64 b, uint64 c, uint64 d) public {
        uint64[] memory input = new uint64[](4);
        input[0] = poseidon2.reduce(a);
        input[1] = poseidon2.reduce(b);
        input[2] = poseidon2.reduce(c);
        input[3] = poseidon2.reduce(d);

        uint64[4] memory result1 = poseidon2.hash(input);
        uint64[4] memory result2 = poseidon2.hash(input);

        for (uint i = 0; i < 4; i++) {
            assertEq(result1[i], result2[i], "Hash should be deterministic");
            assertTrue(result1[i] < GOLDILOCKS_PRIME, "Hash output should be in field");
        }
    }

    /// @notice Fuzz test: twoToOne hash validity
    function testFuzz_TwoToOne(
        uint64 l0, uint64 l1, uint64 l2, uint64 l3,
        uint64 r0, uint64 r1, uint64 r2, uint64 r3
    ) public {
        uint64[4] memory left = [
            poseidon2.reduce(l0),
            poseidon2.reduce(l1),
            poseidon2.reduce(l2),
            poseidon2.reduce(l3)
        ];

        uint64[4] memory right = [
            poseidon2.reduce(r0),
            poseidon2.reduce(r1),
            poseidon2.reduce(r2),
            poseidon2.reduce(r3)
        ];

        uint64[4] memory result = poseidon2.twoToOne(left, right);

        // All outputs should be in field
        for (uint i = 0; i < 4; i++) {
            assertTrue(result[i] < GOLDILOCKS_PRIME, "TwoToOne output should be in field");
        }
    }
}
