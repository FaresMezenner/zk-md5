

include "node_modules/circomlib/circuits/gates.circom";
include "node_modules/circomlib/circuits/comparators.circom";
include "node_modules/circomlib/circuits/multiplexer.circom";


template RangeCheck(bits) {
    signal input in;
    // we use Num2Bits because internally it checks if the final result fits within the number of the bits
    component n2b = Num2Bits(bits);
    n2b.in <== in;
}

template EmulatedAdd(bits){
    signal input x;
    signal input y;
    signal output out;

    // range checking
    component rangeCheckX = RangeCheck(bits);
    component rangeCheckY = RangeCheck(bits);
    rangeCheckX.in <== x;
    rangeCheckY.in <== y;


    // adding the numbers and turning them into {bits+1} bits, why? so we can remove the extra bit late, hence emulating the overflow
    component n2b = Num2Bits(bits+1);
    n2b.in <== x+y;

    component b2n = Bits2Num(bits);

    for (var i = 0; i<bits; i++) {
        b2n.in[i] <== n2b.out[i];
    }

    out <== b2n.out;


}



template EmulatedBitShifting(bits) {

    assert(bits<=254);

    signal input in;
    signal input shift;
    signal output out;


    component rangeCheckIn = RangeCheck(bits);
    rangeCheckIn.in <== in;

    // pre compute all values of 2^{bits-1}, and for powers above bits-1, we just replace it with zero, because shifting with that amount will give zero amyways
    component powerSelector = Multiplexer(1, 254);
    powerSelector.inp[0][0] <== 1;
    var currentPower = 1;
    for (var i = 1; i <bits; i++) {
        currentPower = currentPower << 1;
        powerSelector.inp[i][0] <== currentPower;
    }
    for (var i = bits; i <254; i++) {
        powerSelector.inp[i][0] <== 0;
    }

    // the selector of what power of two to use
    powerSelector.sel <== shift;
    out <== powerSelector.out[0]*in;

}




template EmulatedBitwiseAnd(bits) {

    assert(bits<=254);


    signal input x;
    signal input y;
    signal output out;

    // range checking
    component n2bX = Num2Bits(bits);
    component n2bY = Num2Bits(bits);
    n2bX.in <== x;
    n2bY.in <== y;

    // doing AND bit by bit
    component b2n = Bits2Num(bits);
    component ands[bits];
    for (var i = 0; i<bits; i++) {
        ands[i] = AND();
        ands[i].a <== n2bX.out[i];
        ands[i].b <== n2bY.out[i];
        b2n.in[i] <== ands[i].out;
    }

    out <== b2n.out;

}



template EmulatedBitwiseNot(bits) {

    assert(bits<=254);


    signal input x;
    signal output out;

    // range checking
    component n2bX = Num2Bits(bits);
    n2bX.in <== x;

    // doing NOT bit by bit
    component b2n = Bits2Num(bits);
    component nots[bits];
    for (var i = 0; i<bits; i++) {
        nots[i] = NOT();
        nots[i].in <== n2bX.out[i];
        b2n.in[i] <== nots[i].out;
    }

    out <== b2n.out;

}



template EmulatedBitwiseOr(bits) {

    assert(bits<=254);


    signal input x;
    signal input y;
    signal output out;

    // range checking
    component n2bX = Num2Bits(bits);
    component n2bY = Num2Bits(bits);
    n2bX.in <== x;
    n2bY.in <== y;

    // doing OR bit by bit
    component b2n = Bits2Num(bits);
    component ors[bits];
    for (var i = 0; i<bits; i++) {
        ors[i] = OR();
        ors[i].a <== n2bX.out[i];
        ors[i].b <== n2bY.out[i];
        b2n.in[i] <== ors[i].out;
    }

    out <== b2n.out;

}



template EmulatedBitwiseXor(bits) {

    assert(bits<=254);


    signal input x;
    signal input y;
    signal output out;

    // range checking
    component n2bX = Num2Bits(bits);
    component n2bY = Num2Bits(bits);
    n2bX.in <== x;
    n2bY.in <== y;

    // doing XOR bit by bit
    component b2n = Bits2Num(bits);
    component xors[bits];
    for (var i = 0; i<bits; i++) {
        xors[i] = XOR();
        xors[i].a <== n2bX.out[i];
        xors[i].b <== n2bY.out[i];
        b2n.in[i] <== xors[i].out;
    }

    out <== b2n.out;

}



template AddPadding(length) {
    signal input in[length];
    signal output out[64];
    

    for (var i = 0; i<length; i++) {
        out[i] <== in[i];
    }

    // adding the 0x80
    out[length] <== 128;

    // padding with zero
    for (var i = length+1; i<56; i++) {
        out[i] <== 0;
    }

    // adding the size 
    // since we know the size of our input can't surpass 55*8 = 440 bits, so it could fit in one byte
    // meaning the rest of the bytes of the 64 bits are just 0s (because if little endian representation)
    
    out[56] <== length*8;
    for (var i = 56+1; i<64; i++) {
        out[i] <== 0;
    }

}



template MD5(length) {

    // max possible length to work with is 56
    assert(length < 56);

    signal input in[length];
    signal output out[64];

    // sanity check on input
    component sanityChecks[length];
    for (var i=0; i<length; i++) {
        sanityChecks[i] = RangeCheck(8);
        sanityChecks[i].in <== in[i];
    }


    // adding the padding
    component addPadding = AddPadding(length);
    signal paddedData[64];
    for (var i=0; i<length; i++) {
        addPadding.in[i] <== in[i];
    }
    for (var i=0; i<64; i++) {
        paddedData[i] <== addPadding.out[i] ;
        out[i] <== addPadding.out[i] ;
    }

}

component main = MD5(5);


/* INPUT = {
    "in": [102, 97, 114, 101, 115]
} */
