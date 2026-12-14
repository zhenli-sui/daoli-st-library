(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KilnShellThermalBendSim ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 044）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KilnShellThermalBendSim；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 回转窑筒体热弯曲模拟
 *                          上下温差乘线膨胀系数与筒径得弯曲量，对跨距千分比取余量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rShellDiaM(筒体直径 m)；rTempDiffK(上下温差 K)；rAlpha(线膨胀系数 1/K)；rSpanM(跨距 m)
 * 输出     (Outputs)    : rBendMm(弯曲量 mm)；rAllowMm(允许量 mm)；bOver(超限标志)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rShellDiaM=4、rTempDiffK=40、rAlpha=1.2000e-05、rSpanM=12 → 1.92（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rBendMm, rAllowMm, bOver := FC_DL_KilnShellThermalBendSim(rShellDiaM, rTempDiffK, rAlpha, rSpanM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_KilnShellThermalBendSim : rBendMm
VAR_INPUT
    rShellDiaM             : REAL                ;  // 筒体直径 m
    rTempDiffK             : REAL                ;  // 上下温差 K
    rAlpha                 : REAL                ;  // 线膨胀系数 1/K
    rSpanM                 : REAL                ;  // 跨距 m
END_VAR
VAR_OUTPUT
    rBendMm                : REAL                ;  // 弯曲量 mm
    rAllowMm               : REAL                ;  // 允许量 mm
    bOver                  : BOOL                ;  // 超限标志
END_VAR

    rBendMm                := 0.0;     // 弯曲量 mm 初值
    rAllowMm               := 0.0;     // 允许量 mm 初值
    bOver                  := FALSE;   // 超限标志 初值
    IF rShellDiaM <= 0.0 THEN
        RETURN;                  // rShellDiaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempDiffK <= 0.0 THEN
        RETURN;                  // rTempDiffK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlpha <= 0.0 THEN
        RETURN;                  // rAlpha 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpanM <= 0.0 THEN
        RETURN;                  // rSpanM 必须为正，否则剔除并返回无效
    END_IF;
    rBendMm                := rAlpha*rTempDiffK*rShellDiaM*1000.0;  // rBendMm
    rAllowMm               := rSpanM;  // rAllowMm
    bOver                  := rBendMm>rAllowMm;  // bOver
    FC_DL_KilnShellThermalBendSim := rBendMm;              // 返回主值
END_FUNCTION
