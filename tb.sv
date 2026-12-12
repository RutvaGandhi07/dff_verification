
`timescale 1ns / 1ps

//////////////////////////////////////////////////
// TRANSACTION
//////////////////////////////////////////////////

class transaction;

    rand logic din;
    logic dout;

    function transaction copy();
        copy = new();
        copy.din = this.din;
        copy.dout = this.dout;
    endfunction

    function void display(input string tag);
        $display("[%0s] : DIN : %0b DOUT : %0b",
                  tag, din, dout);
    endfunction

endclass


//////////////////////////////////////////////////
// GENERATOR
//////////////////////////////////////////////////

class generator;

    transaction tr;

    mailbox #(transaction) mbx;
    mailbox #(transaction) mbxref;

    event sconxt;
    event done;

    int count;

    function new(mailbox #(transaction) mbx,
                 mailbox #(transaction) mbxref);

        this.mbx = mbx;
        this.mbxref = mbxref;

        tr = new();

    endfunction

    task run();

        for(int i = 0; i < count; i++) begin

            // Directed testing
            case(i)

                0: tr.din = 1'b0;
                1: tr.din = 1'b1;
                2: tr.din = 1'bx;

                // Randomized testing
                default: begin
                    assert(tr.randomize())
                    else $fatal(1, "Randomization failed");
                end

            endcase

            mbx.put(tr.copy());
            mbxref.put(tr.copy());

            tr.display("GEN");

            @(sconxt);

        end

        ->done;

    endtask

endclass


//////////////////////////////////////////////////
// DRIVER
//////////////////////////////////////////////////

class driver;

    transaction tr;

    virtual dff_if vif;

    mailbox #(transaction) mbx;

    function new(mailbox #(transaction) mbx);
        this.mbx = mbx;
    endfunction

    task reset();

        vif.rst <= 1'b1;
        vif.din <= 1'b0;

        repeat(5) @(posedge vif.clk);

        vif.rst <= 1'b0;

        @(posedge vif.clk);

        $display("[DRV] : RESET DONE");

    endtask

    task run();

        forever begin

            mbx.get(tr);

            vif.din <= tr.din;

            @(posedge vif.clk);

            tr.display("DRV");

            vif.din <= 1'b0;

            @(posedge vif.clk);

        end

    endtask

endclass


//////////////////////////////////////////////////
// MONITOR
//////////////////////////////////////////////////

class monitor;

    transaction tr;

    virtual dff_if vif;

    mailbox #(transaction) mbx;

    // Functional coverage
    covergroup dff_cov;

        cp_din: coverpoint tr.din {
            bins zero = {0};
            bins one  = {1};
        }

        cp_dout: coverpoint tr.dout {
            bins zero = {0};
            bins one  = {1};
        }

        // Track whether unknown input was tested
        cp_unknown: coverpoint (tr.din === 1'bx) {
            bins normal_input  = {0};
            bins unknown_input = {1};
        }

    endgroup

    function new(mailbox #(transaction) mbx);

        this.mbx = mbx;

        dff_cov = new();

    endfunction

    task run();

        forever begin

            // Independent transaction object
            tr = new();

            // Capture input
            @(posedge vif.clk);

            tr.din = vif.din;

            // Capture corresponding output
            @(posedge vif.clk);

            tr.dout = vif.dout;

            // Record functional coverage
            dff_cov.sample();

            mbx.put(tr);

            tr.display("MON");

        end

    endtask

    function void report();

        $display("Functional Coverage : %0.2f%%",
                  dff_cov.get_inst_coverage());

    endfunction

endclass


//////////////////////////////////////////////////
// SCOREBOARD
//////////////////////////////////////////////////

class scoreboard;

    transaction tr;
    transaction trref;

    mailbox #(transaction) mbx;
    mailbox #(transaction) mbxref;

    event sconxt;

    int pass_count = 0;
    int fail_count = 0;

    logic expected;

    function new(mailbox #(transaction) mbx,
                 mailbox #(transaction) mbxref);

        this.mbx = mbx;
        this.mbxref = mbxref;

    endfunction

    // Reference model
    function logic predict(logic din);

        if(din === 1'bx)
            return 1'b0;
        else
            return din;

    endfunction

    task run();

        forever begin

            mbx.get(tr);
            mbxref.get(trref);

            tr.display("SCO");
            trref.display("REF");

            expected = predict(trref.din);

            if((tr.din === trref.din) &&
               (tr.dout === expected)) begin

                pass_count++;

                $display("[SCO] : TEST PASSED");

            end

            else begin

                fail_count++;

                $error("[SCO] : TEST FAILED");

                $display("Generated DIN : %0b",
                          trref.din);

                $display("Observed DIN  : %0b",
                          tr.din);

                $display("Expected DOUT : %0b",
                          expected);

                $display("Actual DOUT   : %0b",
                          tr.dout);

            end

            $display("--------------------------");

            ->sconxt;

        end

    endtask

    function void report();

        $display("Total Tests  : %0d",
                  pass_count + fail_count);

        $display("Passed       : %0d", pass_count);
        $display("Failed       : %0d", fail_count);

    endfunction

endclass


//////////////////////////////////////////////////
// ENVIRONMENT
//////////////////////////////////////////////////

class environment;

    generator gen;
    driver drv;
    monitor mon;
    scoreboard sco;

    event next;

    mailbox #(transaction) gdmbx;
    mailbox #(transaction) mbxref;
    mailbox #(transaction) msmbx;

    virtual dff_if vif;

    function new(virtual dff_if vif);

        gdmbx = new();
        mbxref = new();
        msmbx = new();

        gen = new(gdmbx, mbxref);
        drv = new(gdmbx);
        mon = new(msmbx);
        sco = new(msmbx, mbxref);

        this.vif = vif;

        drv.vif = this.vif;
        mon.vif = this.vif;

        gen.sconxt = next;
        sco.sconxt = next;

    endfunction

    task pre_test();

        drv.reset();

    endtask

    task test();

        fork

            gen.run();
            drv.run();
            mon.run();
            sco.run();

        join_any

        disable fork;

    endtask

    task post_test();

        $display("==========================");
        $display("   VERIFICATION SUMMARY");
        $display("==========================");

        sco.report();
        mon.report();

        $display("==========================");

        if(sco.fail_count != 0 ||
           sco.pass_count != gen.count)
            $fatal(1, "VERIFICATION FAILED");

        else
            $display("ALL TRANSACTIONS PASSED");

        $finish();

    endtask

    task run();

        pre_test();
        test();
        post_test();

    endtask

endclass


//////////////////////////////////////////////////
// TESTBENCH TOP
//////////////////////////////////////////////////

module tb;

    dff_if vif();

    dff dut(vif);

    environment env;

    // Clock generation
    initial
        vif.clk = 0;

    always #10 vif.clk = ~vif.clk;


    //////////////////////////////////////////////
    // ASSERTION 1: NORMAL DFF OPERATION
    //////////////////////////////////////////////

    property dff_check;

        @(posedge vif.clk)

        ((vif.rst === 1'b0) &&
         (vif.din !== 1'bx))

        |=>

        (vif.dout === $past(vif.din));

    endproperty

    assert property(dff_check)
        else $error("DFF ASSERTION FAILED");


    //////////////////////////////////////////////
    // ASSERTION 2: UNKNOWN INPUT HANDLING
    //////////////////////////////////////////////

    property unknown_check;

        @(posedge vif.clk)

        ((vif.rst === 1'b0) &&
         (vif.din === 1'bx))

        |=>

        (vif.dout === 1'b0);

    endproperty

    assert property(unknown_check)
        else $error("UNKNOWN INPUT ASSERTION FAILED");


    //////////////////////////////////////////////
    // ASSERTION 3: RESET OPERATION
    //////////////////////////////////////////////

    property reset_check;

        @(posedge vif.clk)

        (vif.rst === 1'b1)

        |=>

        (vif.dout === 1'b0);

    endproperty

    assert property(reset_check)
        else $error("RESET ASSERTION FAILED");


    //////////////////////////////////////////////
    // START VERIFICATION
    //////////////////////////////////////////////

    initial begin

        env = new(vif);

        env.gen.count = 30;

        env.run();

    end


    //////////////////////////////////////////////
    // SIMULATION TIMEOUT
    //////////////////////////////////////////////

    initial begin

        #100000;

        $fatal(1, "SIMULATION TIMEOUT");

    end


    //////////////////////////////////////////////
    // WAVEFORM GENERATION
    //////////////////////////////////////////////

    initial begin

        $dumpfile("dump.vcd");
        $dumpvars;

    end

endmodule
