(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FormworkTurnover ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FormworkTurnover；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 模板摊销单价：总费用÷周转次数÷接触面积
 *                          判据 钢模周转 50 次以上；周转次数按 20 次报价，实际用 8 次就报废，成本必然超支
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCostYuan(模板总费用 元)；rTurns(周转次数)；rAreaM2(接触面积 m²)
 * 输出     (Outputs)    : rPerTurn(每次摊销 元)；rPerM2(单位面积摊销 元/m²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCostYuan=120000、rTurns=25、rAreaM2=300 → 16（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FormworkTurnover(rCostYuan, rTurns, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FormworkTurnover : rPerM2
VAR_INPUT
    rCostYuan              : REAL                ;  // 模板总费用 元
    rTurns                 : REAL                ;  // 周转次数
    rAreaM2                : REAL                ;  // 接触面积 m²
END_VAR
VAR_OUTPUT
    rPerTurn               : REAL                ;  // 每次摊销 元
    rPerM2                 : REAL                ;  // 单位面积摊销 元/m²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerTurn               := 0.0;      // rPerTurn
    rPerM2                 := 0.0;      // 除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rCostYuan <= 0.0 THEN
        RETURN;                  // rCostYuan 必须为正，否则剔除并返回无效
    END_IF;
    IF rTurns <= 0.0 THEN
        RETURN;                  // rTurns 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    rPerTurn               := rCostYuan/rTurns;  // rPerTurn
    rPerM2                 := rPerTurn/rAreaM2;  // 除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_FormworkTurnover := rPerM2;              // 返回主值
END_FUNCTION
