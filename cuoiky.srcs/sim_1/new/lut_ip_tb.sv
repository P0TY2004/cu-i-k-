`timescale 1ns / 1ps

import axi_vip_pkg::*;
import design_1_axi_vip_0_0_pkg::*;

module lut_ip_tb();
    localparam xil_axi_ulong BASE_ADDR  = 32'hC000_0000;
    localparam xil_axi_ulong REG_INDEX  = BASE_ADDR + 32'h00;
    localparam xil_axi_ulong REG_RDATA  = BASE_ADDR + 32'h04;
    localparam xil_axi_ulong REG_WENTRY = BASE_ADDR + 32'h08;
    localparam xil_axi_ulong REG_STATUS = BASE_ADDR + 32'h0C;

    bit        aclk = 0;
    bit        aresetn = 0;
    bit [7:0]  ext_idx_in = 8'h00;
    wire [15:0] ext_data_out;

    xil_axi_prot_t prot = 0;
    xil_axi_resp_t resp;
    bit [31:0] rdata;
    bit [15:0] exp_val;
    bit [31:0] pkt;
    int        err_cnt = 0;

    always #5ns aclk = ~aclk; // 100 MHz

    design_1_wrapper DUT (
        .aclk_0         (aclk),
        .aresetn_0      (aresetn),
        .EXT_IDX_IN_0   (ext_idx_in),
        .EXT_DATA_OUT_0 (ext_data_out)
    );

    design_1_axi_vip_0_0_mst_t master_agent;

    initial begin
        master_agent = new("master vip agent", DUT.design_1_i.axi_vip_0.inst.IF);
        master_agent.set_agent_tag("Master VIP");
        master_agent.set_verbosity(200);
        master_agent.start_master();

        #50ns;
        aresetn = 1;
        #20ns;

        master_agent.AXI4LITE_READ_BURST(REG_STATUS, prot, rdata, resp);
        if (rdata !== 32'h4C55_0000) begin
            $display("FAIL STATUS: got 0x%08h, expected 0x4C550000", rdata);
            err_cnt++;
        end

        for (int i = 0; i < 256; i++) begin
            exp_val = (i * 16'h0101) & 16'hFFFF;
            pkt     = {8'h00, i[7:0], exp_val};
            master_agent.AXI4LITE_WRITE_BURST(REG_WENTRY, prot, pkt, resp);
        end

        for (int i = 0; i < 256; i++) begin
            exp_val    = (i * 16'h0101) & 16'hFFFF;
            ext_idx_in = i[7:0];
            #1ns; 
            if (ext_data_out !== exp_val) begin
                $display("FAIL EXT[%0d]: got 0x%04h, exp 0x%04h", i, ext_data_out, exp_val);
                err_cnt++;
            end

            master_agent.AXI4LITE_WRITE_BURST(REG_INDEX, prot, i, resp);
            master_agent.AXI4LITE_READ_BURST(REG_RDATA, prot, rdata, resp);
            if (rdata !== {16'h0000, exp_val}) begin
                $display("FAIL AXI[%0d]: got 0x%08h, exp 0x0000%04h", i, rdata, exp_val);
                err_cnt++;
            end
        end
        master_agent.AXI4LITE_WRITE_BURST(REG_WENTRY, prot, {8'h00, 8'hA5, 16'hBEEF}, resp);
        master_agent.AXI4LITE_WRITE_BURST(REG_INDEX, prot, 32'h0000_00A5, resp);
        master_agent.AXI4LITE_READ_BURST(REG_RDATA, prot, rdata, resp);
        if (rdata !== 32'h0000_BEEF) begin
            $display("FAIL OVERWRITE[0xA5]: got 0x%08h", rdata);
            err_cnt++;
        end
        master_agent.AXI4LITE_READ_BURST(REG_STATUS, prot, rdata, resp);
        if (rdata !== 32'h4C55_0101) begin
            $display("FAIL WR_COUNT: got 0x%08h, exp 0x4C550101", rdata);
            err_cnt++;
        end

        if (err_cnt == 0)
            $display("ALL TESTS PASSED (256 entries + ext read + overwrite + status)");
        else
            $display("TEST FAILED: %0d error(s)", err_cnt);

        #50ns;
        $finish;
    end
endmodule