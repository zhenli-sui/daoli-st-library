(*==============================================================================
 * 组件名称 (Component)  : FB_DL_SimWeirOutflowLevel
 * 类型 (Type)           : FB（有状态）
 * 目录 (Category)       : DL_Process ｜ 桶 B8 设备工艺测试仿真·过程对象动力学
 * 功能 (Function)       :
 *   堰流出流型液位对象仿真：池/渠出流经 V 形堰或矩形堰，出流与液位是幂函数
 *   关系（V 形 h^2.5、矩形 h^1.5），不是线性阻力。
 *   这条非线性直接决定液位环的增益随工况漂移：低液位时对象增益极小（几乎不动），
 *   高液位时增益陡增（易振荡）。用线性阻力模型仿真出来的"整定好"的参数，
 *   在现场高液位段必然振铃。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 ISO 1438:2017（V 形堰与矩形堰流量公式）、USBR《Water Measurement
 *                         Manual》第 7 章（堰流系数与淹没修正）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯 IEC，无物理地址
 * 接口约定 (Contract)   : 流量 m³/h、液位 m、堰宽 m；淹没出流不做修正（自由出流假设），需在文档注明适用条件
 * 轮次 (Round)          : AUTHOR-R139 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)

// 参数说明 / Parameter reference
//   rQin     入流 [m³/h]；rArea 池截面积 [m²]，须 >0
//   bVNotch   TRUE=V 形堰（90°，Q=1.38·h^2.5 [m³/s]），FALSE=矩形堰
//   rWeirWidth 矩形堰有效宽 [m]（V 形堰时忽略）
//   rCoef     流量系数（V 形缺省 1.38，矩形缺省 1.84），按实测标定可覆盖
//   rDt       采样间隔 [s]；rHMax 溢流报警液位 [m]
//   rV0       初始持液体积 [m³]；bReset 复位
// 计算口径 / formula:
//   V 形：Qout = Coef·h^2.5 [m³/s]；矩形：Qout = Coef·b·h^1.5 [m³/s]
//   V += (Qin/3600 - Qout)·Δt；h = V/A
//   堰顶以下（h<=0）出流为 0，不倒吸
// 调用示例 / usage:
//   fbW(rQin := rInflow, rArea := 6.0, bVNotch := TRUE, rWeirWidth := 0.0,
//       rCoef := 1.38, rDt := 1.0, rHMax := 1.2, rV0 := 1.0, bReset := FALSE,
//       rH => rLevel, rQout => rOut, bOverflow => bHigh);
// 扫描周期 / 1 s（渠系对象时间常数分钟级）
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_SimWeirOutflowLevel
VAR_INPUT
    rQin       : REAL;
    rArea      : REAL;
    bVNotch    : BOOL;
    rWeirWidth : REAL;
    rCoef      : REAL;
    rDt        : REAL;
    rHMax      : REAL;
    rV0        : REAL;
    bReset     : BOOL;
END_VAR
VAR_OUTPUT
    rH       : REAL;   // 液位/堰上水头 [m]
    rQout    : REAL;   // 出流 [m³/h]
    rV       : REAL;   // 持液体积 [m³]
    bOverflow: BOOL;
    bDry     : BOOL;
END_VAR
VAR
    rVol  : REAL;
    rQo   : REAL;   // m³/s
    rHead : REAL;
END_VAR

IF bReset THEN
    rVol := rV0;
ELSE
    IF (rDt > 0.0) AND (rArea > 0.0) THEN
        rHead := rVol / rArea;
        IF rHead > 0.0 THEN
            IF rWeirWidth < 0.0 THEN
                rQo := 0.0;
            ELSIF bVNotch THEN
                // 段 1｜V 形堰：h^2.5，用 SQRT 组合避免 EXPT 的通用幂开销
                rQo := rCoef * rHead * rHead * SQRT(rHead);
            ELSE
                // 段 2｜矩形堰：h^1.5
                rQo := rCoef * rWeirWidth * rHead * SQRT(rHead);
            END_IF;
        ELSE
            rQo := 0.0;
        END_IF;

        // 段 3｜体积平衡：入流 m³/h 折 m³/s
        rVol := rVol + (rQin / 3600.0 - rQo) * rDt;
        IF rVol < 0.0 THEN
            rVol := 0.0;
        END_IF;
    END_IF;
END_IF;

rV := rVol;
rH := rVol / rArea;
rQout := rQo * 3600.0;
bDry := (rH <= 1.0E-6);
bOverflow := (rH > rHMax);
END_FUNCTION_BLOCK
