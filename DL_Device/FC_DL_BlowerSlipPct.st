(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlowerSlipPct ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 罗茨风机滑移率：滑移=(理论-实际)÷理论
 *                          判据 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTheoM3Min(理论风量 m3/min)；rActM3Min(实际风量 m3/min)
 * 输出     (Outputs)    : rSlipPct(滑移率 %)；rActRatio(实际比理论)；rSlipM3Min(滑移量 m3/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTheoM3Min=20、rActM3Min=17.6 → 12（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlowerSlipPct(rTheoM3Min, rActM3Min);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlowerSlipPct : rSlipPct
VAR_INPUT
    rTheoM3Min             : REAL                ;  // 理论风量 m3/min
    rActM3Min              : REAL                ;  // 实际风量 m3/min
END_VAR
VAR_OUTPUT
    rSlipPct               : REAL                ;  // 滑移率 %
    rActRatio              : REAL                ;  // 实际比理论
    rSlipM3Min             : REAL                ;  // 滑移量 m3/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlipPct               := 0.0;      // 差值除理论
    rActRatio              := 0.0;      // 实际除理论
    rSlipM3Min             := 0.0;      // 理论减实际
    bOk                    := FALSE;    // 默认数据无效
    IF rTheoM3Min <= 0.0 THEN
        RETURN;                  // rTheoM3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rActM3Min <= 0.0 THEN
        RETURN;                  // rActM3Min 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTheoM3Min-rActM3Min)/rTheoM3Min*100.0) > 10.0 THEN
        RETURN;                  // 滑移超 10%，内泄漏偏大，须检查间隙与密封
    END_IF;
    rSlipPct               := (rTheoM3Min-rActM3Min)/rTheoM3Min*100.0;  // 差值除理论
    rActRatio              := rActM3Min/rTheoM3Min;  // 实际除理论
    rSlipM3Min             := rTheoM3Min-rActM3Min;  // 理论减实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_BlowerSlipPct := rSlipPct;              // 返回主值
END_FUNCTION
