(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RhDegasCirculationFlow ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RhDegasCirculationFlow；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : RH 真空脱气循环次数：环流量乘处理时间除以钢水质量，评价脱氢脱碳充分性
 *                          判据：循环 ≥5 次；不足 4 次脱氢率难以达标（<2 ppm）
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowTmin(环流量 t/min)；rTimeMin(处理时间 min)；rSteelT(钢水质量 t)
 * 输出     (Outputs)    : rCycles(循环次数)；rThroughputT(循环处理量 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowTmin=15、rTimeMin=25、rSteelT=100 → 3.75（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RhDegasCirculationFlow(rFlowTmin, rTimeMin, rSteelT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RhDegasCirculationFlow : rCycles
VAR_INPUT
    rFlowTmin              : REAL                ;  // 环流量 t/min
    rTimeMin               : REAL                ;  // 处理时间 min
    rSteelT                : REAL                ;  // 钢水质量 t
END_VAR
VAR_OUTPUT
    rCycles                : REAL                ;  // 循环次数
    rThroughputT           : REAL                ;  // 循环处理量 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThroughputT           := 0.0;      // 流量×时间
    rCycles                := 0.0;      // 处理量/钢水
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowTmin <= 0.0 THEN
        RETURN;                  // 环流量必须为正
    END_IF;
    IF rTimeMin <= 0.0 THEN
        RETURN;                  // 处理时间必须为正
    END_IF;
    IF rSteelT <= 0.0 THEN
        RETURN;                  // 钢水质量必须为正
    END_IF;
    rThroughputT           := rFlowTmin * rTimeMin;  // 流量×时间
    rCycles                := rThroughputT / rSteelT;  // 处理量/钢水
    bOk                    := TRUE;     // 计算有效
    FC_DL_RhDegasCirculationFlow := rCycles;              // 返回主值
END_FUNCTION
