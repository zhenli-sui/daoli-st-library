(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveSeatLeakDiag
 * 类型 (Type)           : FC（纯函数，状态外置）
 * 目录 (Category)       : DL_Device ｜ 桶 B5
 * 功能 (Function)       :
 *   关阀内漏判定：按关阀后上游压力衰减速率与管段容积折算等效泄漏量（等温气体），超限报警。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISA-75.01.01（阀门流量与可调比）、IEC 60534-2-3（控制阀流量试验）、Åström & Hägglund《PID Controllers》粘滞-死区三参数辨识、Kano 等（2003）椭圆环粘滞指数、IEC 60079-11（本安回路电气量）、NAMUR NE 43、VDI/VDE 3845（气动执行器）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/BYTE
 * 接口约定 (Contract)   : 纯函数；等温近似 pV=const，仅适用于气体且压降 <10%/min，液体工况不适用
 * 轮次 (Round)          : AUTHOR-R153 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] rVolL          : REAL                     ｜ 关断管段容积（L）
// [IN  ] rDropBarMin    : REAL                     ｜ 压降速率（bar/min）
// [IN  ] rPabsBar       : REAL                     ｜ 管段绝对压力（bar）
// [IN  ] rLimitMlMin    : REAL                     ｜ 允许泄漏（mL/min）
// [OUT ] rLeakMlMin     : REAL                     ｜ 等效泄漏（mL/min，标况近似）
// [OUT ] bLeak          : BOOL                     ｜ 判内漏
// [OUT ] rRatio         : REAL                     ｜ 泄漏/限值倍数
// [OUT ] bDataValid     : BOOL                     ｜ 输入是否有效
// [LOC ] rDen           : REAL                     ｜ 压力钳位
// [LOC ] rLeak          : REAL                     ｜ 泄漏量
// 计算口径 / formula:
//   Q≈V*Δp/dt / p_abs（等温）；Q>limit 判内漏
// 调用示例 / usage:
//   r := FC_DL_ValveSeatLeakDiag(rVolL := 50.0, rDropBarMin := 0.02, rPabsBar := 6.0,
//                rLimitMlMin := 50.0, rLeakMlMin => 166.6667, bLeak => TRUE,
//                rRatio => 3.3333, bDataValid => TRUE);
//   // 50 L 管段、0.02 bar/min、6 bar → 167 mL/min，超 50 限值 3.3 倍 → rLeakMlMin=166.6667；bLeak=TRUE；rRatio=3.3333；bDataValid=TRUE
// 扫描周期 / scan:  每 10 s 计算一次压降速率；须在工艺侧确认真空阀关闭且无其他用气点
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关；REAL=32 位单精度
// 测试状态 / test:  待执行（仅过 RuSTy 静态编译闸 + 数值回代，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_ValveSeatLeakDiag : BOOL
VAR_INPUT
    rVolL          : REAL                      ;  // 关断管段容积（L） / 
    rDropBarMin    : REAL                      ;  // 压降速率（bar/min） / 
    rPabsBar       : REAL                      ;  // 管段绝对压力（bar） / 
    rLimitMlMin    : REAL                      ;  // 允许泄漏（mL/min） / 
END_VAR
VAR_OUTPUT
    rLeakMlMin     : REAL                      ;  // 等效泄漏（mL/min，标况近似） / 
    bLeak          : BOOL                      ;  // 判内漏 / 
    rRatio         : REAL                      ;  // 泄漏/限值倍数 / 
    bDataValid     : BOOL                      ;  // 输入是否有效 / 
END_VAR
VAR
    rDen           : REAL                      ;  // 压力钳位 / 
    rLeak          : REAL                      ;  // 泄漏量 / 
END_VAR
VAR CONSTANT
    P_MIN                     : REAL     := 0.5              ;  // 绝对压力下限 / min pabs
END_VAR
bDataValid := (rVolL > 0.0) AND (rDropBarMin > 0.0);
IF NOT bDataValid THEN
    rLeakMlMin := 0.0;
    bLeak := FALSE;
    rRatio := 0.0;
    RETURN;
END_IF;
rDen := rPabsBar;
IF rDen < P_MIN THEN
    rDen := P_MIN;
END_IF;
rLeak := rVolL * rDropBarMin * 1000.0 / rDen;
rLeakMlMin := rLeak;
IF rLimitMlMin > 0.001 THEN
    rRatio := rLeak / rLimitMlMin;
    bLeak := rRatio > 1.0;
ELSE
    rRatio := 0.0;
    bLeak := FALSE;
END_IF;
END_FUNCTION
