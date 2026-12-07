(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DaxFBInputEdgeDetection
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/milanlazov/twincat-dual-axis-coordinator ｜ 原 POU FB_InputEdgeDetection ｜ License MIT
 *                         来源文件：src/Tc3_LmDualAxisCoordinator/Tc3_LmDualAxisCoordinator/POUs/FB_InputEdgeDetection.TcPOU
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-Dax
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ==============================================================================
// Author:         Milan Lazov
// Date:           16.09.2026
// POU:            FB_InputEdgeDetection
// Version:        1.0.0.0
// ==============================================================================
/// Converts incoming HMI and physical push button signals into a clean, single-cycle execution pulse.
//
// Operational Architecture & Features:
// - Parallel Signal Conditioning: Evaluates HMI and physical panel inputs in parallel.
// - Edge Isolation: Passes each channel through an independent R_TRIG to guarantee a 
//   single-cycle pulse output, regardless of whether inputs are momentary or held (latched).
// - Anti-Contention: Holding one button TRUE does not inhibit or block rising edges on the other.
FUNCTION_BLOCK FB_InputEdgeDetection
VAR_INPUT
    /// Virtual command signal from the HMI screen (momentary or latched).
    /// Triggers an output pulse on its rising edge (FALSE to TRUE).
    xHmiInput          : BOOL;

    /// Physical command signal from the push button (momentary or latched).
    /// Triggers an output pulse on its rising edge (FALSE to TRUE).
    xPhysicalInput     : BOOL;
END_VAR

VAR_OUTPUT
    /// One-cycle execution pulse (TRUE for exactly one PLC scan).
    /// Fires on a rising edge from either input channel; clears automatically on the next scan.
    xPulsedCmd         : BOOL;
END_VAR

VAR
    // Dedicated channel edge detectors to allow independent edge tracking
    fbTrigPhysical     : R_TRIG; // Edge detector for the physical input channel
    fbTrigHmi          : R_TRIG; // Edge detector for the HMI input channel
END_VAR
// ==============================================================================
// 1. INDEPENDENT CHANNEL EDGE EVALUATION
// ==============================================================================
// Evaluates rising edges (FALSE to TRUE) on each channel independently.
// Dedicated edge detectors guarantee that if one channel is held TRUE (e.g. a latched 
// HMI toggle or stuck panel button), subsequent rising edges on the alternate channel 
// are still captured and produce an execution pulse.
fbTrigPhysical(CLK := xPhysicalInput);
fbTrigHmi     (CLK := xHmiInput);

// ==============================================================================
// 2. UNIFIED PULSE GENERATION
// ==============================================================================
// Combines single-scan output pulses from both channels via OR logic.
// Evaluates TRUE for exactly one PLC scan cycle whenever either source transitions.
xPulsedCmd := fbTrigPhysical.Q OR fbTrigHmi.Q;
END_FUNCTION_BLOCK
