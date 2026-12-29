#include "platform.h"
#include "xil_printf.h"
#include "xil_io.h"
#include "xil_types.h"

static const u32 REG_INDEX  = 0x44A00000U;
static const u32 REG_RDATA  = 0x44A00004U;
static const u32 REG_WENTRY = 0x44A00008U;
static const u32 REG_STATUS = 0x44A0000CU;

static void lut_write(u8 idx, u16 val)
{
    u32 pkt = (((u32)idx) << 16) | ((u32)val);
    Xil_Out32(REG_WENTRY, pkt);
}

static u16 lut_read(u8 idx)
{
    Xil_Out32(REG_INDEX, (u32)idx);
    return (u16)(Xil_In32(REG_RDATA) & 0xFFFFU);
}

int main(void)
{
    init_platform();

    u32 status;
    u16 exp_val, got_val;
    int err_cnt = 0;
    status = Xil_In32(REG_STATUS);
    xil_printf("STATUS ban dau: 0x%08X\r\n", (unsigned int)status);
    if (status != 0x4C550000U) {
        xil_printf("FAIL: ky vong 0x4C550000\r\n");
        err_cnt++;
    }

    for (int i = 0; i < 256; i++) {
        exp_val = (u16)((i * 0x0101) & 0xFFFF);
        lut_write((u8)i, exp_val);
    }
    for (int i = 0; i < 256; i++) {
        exp_val = (u16)((i * 0x0101) & 0xFFFF);
        got_val = lut_read((u8)i);
        if (got_val != exp_val) {
            xil_printf("FAIL[%d]: got 0x%04X, exp 0x%04X\r\n",
                       i, (unsigned int)got_val, (unsigned int)exp_val);
            err_cnt++;
        }
    }

    lut_write(0xA5U, 0xBEEFU);
    got_val = lut_read(0xA5U);
    status = Xil_In32(REG_STATUS);
    xil_printf("Doc o 0xA5: 0x%04X, STATUS: 0x%08X (ky vong 0xBEEF, 0x4C550101)\r\n",
               (unsigned int)got_val, (unsigned int)status);
    if (got_val != 0xBEEFU || status != 0x4C550101U) {
        xil_printf("FAIL OVERWRITE/COUNT\r\n");
        err_cnt++;
    }

    const u16 demo_lut[16] = {
        0x0000, 0x0001, 0x0003, 0x0007,
        0x000F, 0x0005, 0x000A, 0x0009,
        0x0006, 0x0006, 0x0005, 0x0004,
        0x0003, 0x0002, 0x0001, 0x0000
    };
    for (int i = 0; i < 16; i++) {
        lut_write((u8)i, demo_lut[i]);
    }

    status = Xil_In32(REG_STATUS);
    xil_printf("STATUS sau demo: 0x%08X (ky vong 0x4C550111)\r\n",
               (unsigned int)status);
    if (status != 0x4C550111U) {
        xil_printf("FAIL COUNT\r\n");
        err_cnt++;
    }

    if (err_cnt == 0) {
        xil_printf("ALL TESTS PASSED! Hay gat SW0..SW3 de xem LED LD4..LD7.\r\n");
    } else {
        xil_printf("TEST FAILED: %d loi\r\n", err_cnt);
    }

    cleanup_platform();
    return 0;
}
