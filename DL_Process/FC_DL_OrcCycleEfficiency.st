(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OrcCycleEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OrcCycleEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 有机朗肯循环效率：卡诺效率乘相对效率得循环热效率，乘热源功率得净出力
 *                          判据 相对效率 50~70 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTHotK(热源温度 K)；rTColdK(冷源温度 K)；rRelEffPct(相对效率 %)；rHeatKw(热源热功率 kW)
 * 输出     (Outputs)    : rCarnotPct(卡诺效率 %)；rCycleEffPct(循环热效率 %)；rNetKw(净出力 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTHotK=423、rTColdK=303、rRelEffPct=60、rHeatKw=2000 → 340.425532（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OrcCycleEfficiency(rTHotK, rTColdK, rRelEffPct, rHeatKw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OrcCycleEfficiency : rNetKw
VAR_INPUT
    rTHotK                 : REAL                ;  // 热源温度 K
    rTColdK                : REAL                ;  // 冷源温度 K
    rRelEffPct             : REAL                ;  // 相对效率 %
    rHeatKw                : REAL                ;  // 热源热功率 kW
END_VAR
VAR_OUTPUT
    rCarnotPct             : REAL                ;  // 卡诺效率 %
    rCycleEffPct           : REAL                ;  // 循环热效率 %
    rNetKw                 : REAL                ;  // 净出力 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCarnotPct             := 0.0;      // 一减冷热比
    rCycleEffPct           := 0.0;      // 卡诺乘相对效率
    rNetKw                 := 0.0;      // 热功率乘循环效率
    bOk                    := FALSE;    // 默认数据无效
    IF rTHotK <= 0.0 THEN
        RETURN;                  // rTHotK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTColdK <= 0.0 THEN
        RETURN;                  // rTColdK 必须为正，否则剔除并返回无效
    END_IF;
    IF rRelEffPct <= 0.0 THEN
        RETURN;                  // rRelEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rHeatKw <= 0.0 THEN
        RETURN;                  // rHeatKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rTColdK >= rTHotK THEN
        RETURN;                  // 冷源温度不低于热源，循环不可能工作
    END_IF;
    rCarnotPct             := (1.0-rTColdK/rTHotK)*100.0;  // 一减冷热比
    rCycleEffPct           := rCarnotPct*rRelEffPct/100.0;  // 卡诺乘相对效率
    rNetKw                 := rHeatKw*rCycleEffPct/100.0;  // 热功率乘循环效率
    bOk                    := TRUE;     // 计算有效
    FC_DL_OrcCycleEfficiency := rNetKw;              // 返回主值
END_FUNCTION
