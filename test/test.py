import cocotb
from cocotb.triggers import RisingEdge, with_timeout


@cocotb.test()
async def spi_programs(dut):
    await with_timeout(RisingEdge(dut.passed), 100, "us")
