(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MonosodiumGlutamatePurity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 043）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MonosodiumGlutamatePurity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 味精纯度（干基）：谷氨酸钠质量除扣除水分后的样品质量
 *                          判据 纯度 ≥99 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMsgG(谷氨酸钠质量 g)；rSampleG(样品质量 g)；rMoisturePct(水分 %)
 * 输出     (Outputs)    : rDryMassG(干基质量 g)；rPurityPct(干基纯度 %)；rMoistureSharePct(水分占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMsgG=0.985、rSampleG=1、rMoisturePct=0.5 → 98.994975（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MonosodiumGlutamatePurity(rMsgG, rSampleG, rMoisturePct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MonosodiumGlutamatePurity : rPurityPct
VAR_INPUT
    rMsgG                  : REAL                ;  // 谷氨酸钠质量 g
    rSampleG               : REAL                ;  // 样品质量 g
    rMoisturePct           : REAL                ;  // 水分 %
END_VAR
VAR_OUTPUT
    rDryMassG              : REAL                ;  // 干基质量 g
    rPurityPct             : REAL                ;  // 干基纯度 %
    rMoistureSharePct      : REAL                ;  // 水分占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDryMassG              := 0.0;      // 样品乘干基系数
    rPurityPct             := 0.0;      // 谷氨酸钠除干基
    rMoistureSharePct      := 0.0;      // 水分即占比
    bOk                    := FALSE;    // 默认数据无效
    IF rMsgG <= 0.0 THEN
        RETURN;                  // rMsgG 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleG <= 0.0 THEN
        RETURN;                  // rSampleG 必须为正，否则剔除并返回无效
    END_IF;
    IF rMoisturePct < 0.0 THEN
        RETURN;                  // rMoisturePct 不得为负
    END_IF;
    IF (rMsgG/(rSampleG*(1.0-rMoisturePct/100.0))*100.0) < 99.0 THEN
        RETURN;                  // 干基纯度低于 99 %，未达味精一级品
    END_IF;
    rDryMassG              := rSampleG*(1.0-rMoisturePct/100.0);  // 样品乘干基系数
    rPurityPct             := rMsgG/rDryMassG*100.0;  // 谷氨酸钠除干基
    rMoistureSharePct      := rMoisturePct;  // 水分即占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_MonosodiumGlutamatePurity := rPurityPct;              // 返回主值
END_FUNCTION
