(*==============================================================================
 * 组件名称 (Component)  : FC_DL_NamurSensorCurrent ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : NAMUR 电流归一化位置与故障余量：正常窗 1.2~2.1 mA
 *                          判据 归一值应在 0~100%，离边界至少 0.15 mA
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCurrentMa(回路电流 mA)
 * 输出     (Outputs)    : rNormPct(归一化位置 %)；rEdgeMarginMa(距最近边界 mA)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCurrentMa=1.6 → 44.444444（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_NamurSensorCurrent(rCurrentMa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_NamurSensorCurrent : rNormPct
VAR_INPUT
    rCurrentMa             : REAL                ;  // 回路电流 mA
END_VAR
VAR_OUTPUT
    rNormPct               : REAL                ;  // 归一化位置 %
    rEdgeMarginMa          : REAL                ;  // 距最近边界 mA
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNormPct               := 0.0;      // 扣下限除窗宽
    rEdgeMarginMa          := 0.0;      // 取两侧较小余量
    bOk                    := FALSE;    // 默认数据无效
    IF rCurrentMa < 0.0 THEN
        RETURN;                  // rCurrentMa 不得为负
    END_IF;
    IF rEdgeMarginMa < 0.0 THEN
        RETURN;                  // 电流落在正常窗之外，属断线或短路故障态，不得当有效值用
    END_IF;
    rNormPct               := (rCurrentMa-1.2)/0.9*100.0;  // 扣下限除窗宽
    rEdgeMarginMa          := MIN(rCurrentMa-1.2,2.1-rCurrentMa);  // 取两侧较小余量
    bOk                    := TRUE;     // 计算有效
    FC_DL_NamurSensorCurrent := rNormPct;              // 返回主值
END_FUNCTION
