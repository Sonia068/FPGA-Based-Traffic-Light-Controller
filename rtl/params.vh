// =====================================================================
// params.vh — Centralized timing parameters (in seconds)
// Used by traffic_fsm.v. Edit these to retime the intersection.
// =====================================================================
`ifndef PARAMS_VH
`define PARAMS_VH

`define T_GREEN_MIN_S   12   // minimum green hold time
`define T_YELLOW_S       3   // yellow caution time
`define T_ALLRED_S       1   // all-red clearance interval
`define T_WALK_S         8   // pedestrian WALK time
`define T_PED_CLEAR_S    3   // pedestrian clearance (flash DON'T WALK) time

`endif
