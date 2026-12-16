set_db init_lib_search_path /home/user_73/Multi_Clk_saifur/synthesis/input/lib

set_db init_hdl_search_path /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/input/rtl

read_libs /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/input/lib/slow_vdd1v0_basicCells.lib


read_hdl System_Top.v 
read_hdl ALU.v 
read_hdl ASYNC_FIFO_BIT_SYNC.v 
read_hdl ASYNC_FIFO_READ.v 
read_hdl ASYNC_FIFO_TOP.v 
read_hdl ASYNC_FIFO_WRITE.v 
read_hdl FIFO_MEMORY.v 
read_hdl CLK_DIV.v 
read_hdl CLK_GATE.v 
read_hdl DATA_SYNC.v 
read_hdl CLK_DIV_MUX.v 
read_hdl pulse_Gen.v 
read_hdl Register_File.v 
read_hdl RST_SYNC.v 
read_hdl Sys_Ctrl.v 
read_hdl Deserializer.v 
read_hdl Edge_Bit_Counter.v 
read_hdl Parity_Chk.v 
read_hdl RX_FSM.v 
read_hdl Sampling.v 
read_hdl Start_Chk.v 
read_hdl Stop_Chk.v 
read_hdl UART_RX_TOP.v 
read_hdl UART_TOP.v 
read_hdl FSM_TX.v 
read_hdl Parity_Calc.v 
read_hdl Serializer.v 
read_hdl UART_TX_TOP.v 

elaborate 


read_sdc /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/input/constraints/SYSTEM_TOP.sdc


set_db syn_generic_effort medium 
set_db syn_map_effort medium 
set_db syn_opt_effort medium


syn_generic 
syn_map 
syn_opt


report_timing > /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/reports/timing_report.rpt 
report_power > /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/reports/power_report.rpt 
report_area > /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/reports/area_report.rpt 
report_qor > /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/reports/qor_report.rpt 


write_hdl > /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/output/multi_clk_netlist.v 
write_sdc > /home/user_56/Saifur_Rahman/Multi_Clock/Synthesis/output/multi_clk_sdc.sdc
