# D Flip-Flop Verification using SystemVerilog

## Overview

A class-based SystemVerilog verification environment for a D flip-flop (DFF) with synchronous reset and unknown-input handling. The testbench implements a modular, self-checking verification architecture without UVM, incorporating directed and randomized stimulus, functional coverage, assertions, and a reference model.

## Features

- Object-oriented, class-based verification environment.
- Directed and constrained-random stimulus generation.
- Mailbox-based communication between verification components.
- Event-based synchronization.
- Deep copying of transaction objects.
- Self-checking scoreboard with a reference model.
- Functional coverage using covergroups, coverpoints, and bins.
- SystemVerilog Assertions (SVA).
- Four-state logic verification, including unknown (`X`) inputs.
- Automated pass/fail reporting and simulation timeout.

## Testbench Architecture

```text
              Generator
              /       \
             /         \
         Mailbox      Mailbox
            |            |
          Driver         |
            |            |
        Interface        |
            |            |
           DUT           |
            |            |
        Interface        |
            |            |
          Monitor        |
            |            |
         Mailbox         |
            |            |
            +------------+
                  |
              Scoreboard
                  |
          Verification Report
```

### Verification Components

| Component | Description |
|---|---|
| Transaction | Encapsulates input and output data and implements object copying. |
| Generator | Generates directed and randomized transactions. |
| Driver | Drives stimulus to the DUT through a virtual interface. |
| Monitor | Samples DUT signals and collects functional coverage. |
| Scoreboard | Compares actual results against the reference model. |
| Environment | Instantiates, connects, and synchronizes verification components. |
| Testbench Top | Instantiates the DUT, interface, assertions, and verification environment. |

## Verification Strategy

The testbench executes 30 transactions, consisting of three directed tests followed by 27 randomized tests.

| Test Scenario | Expected Behaviour |
|---|---|
| DIN = 0 | DOUT = 0 |
| DIN = 1 | DOUT = 1 |
| DIN = X | DOUT = 0 |
| Synchronous reset | DOUT = 0 |
| Randomized inputs | DOUT follows the captured input |

## Functional Coverage

Functional coverage is implemented using three coverpoints:

- Input coverage: logic 0 and logic 1.
- Output coverage: logic 0 and logic 1.
- Unknown-input coverage: normal and unknown input conditions.

The target is 100% coverage across the six defined coverage bins.

## SystemVerilog Assertions

Three concurrent assertions independently verify:

- Correct DFF operation.
- Unknown-input handling.
- Synchronous reset behaviour.

Assertions sample DUT signals at rising clock edges and verify the corresponding output at the next sampled edge.

## Project Structure

```text
DFF-Verification/
├── dff.sv
├── dff_if.sv
├── tb.sv
└── README.md
```

## Tools and Technologies

- SystemVerilog
- AMD Vivado
- Object-Oriented Programming (OOP)
- SystemVerilog Assertions (SVA)
- Functional Coverage

## Simulation Instructions

1. Create an RTL project in Vivado.
2. Add `dff_if.sv` and `dff.sv` under Design Sources.
3. Add `tb.sv` under Simulation Sources.
4. Set `tb` as the simulation top.
5. Run Behavioral Simulation using a simulator that supports the required SystemVerilog verification constructs.
6. Inspect the simulation transcript, functional coverage, assertion results, and waveforms.

## Expected Results

```text
==========================
   VERIFICATION SUMMARY
==========================
Total Tests         : 30
Passed              : 30
Failed              : 0
Functional Coverage : 100.00%
==========================
ALL TRANSACTIONS PASSED
```

The expected result is successful completion of all transactions, full coverage of the defined bins, and no assertion failures.

## Learning Outcomes

- SystemVerilog class-based verification architecture.
- Transaction-level communication using mailboxes.
- Object handles and deep copying.
- Event-based synchronization.
- Reference model development.
- Directed and randomized verification.
- Functional coverage and assertion-based verification.
- Automated verification reporting.
