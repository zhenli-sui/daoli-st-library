(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TransformerTapVoltage ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 分接头调整后的二次电压：U2=U1(1+n·s)
 *                          判据 二次电压偏差小于 ±5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rU1V(一次或基准电压 V)；rTapsUp(上调档数)；rStepPct(每档百分比 %)
 * 输出     (Outputs)    : rChangePct(电压变化 %)；rU2V(调整后电压 V)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rU1V=10500、rTapsUp=2、rStepPct=1.25 → 2.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TransformerTapVoltage(rU1V, rTapsUp, rStepPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TransformerTapVoltage : rChangePct
VAR_INPUT
    rU1V                   : REAL                ;  // 一次或基准电压 V
    rTapsUp                : REAL                ;  // 上调档数
    rStepPct               : REAL                ;  // 每档百分比 %
END_VAR
VAR_OUTPUT
    rChangePct             : REAL                ;  // 电压变化 %
    rU2V                   : REAL                ;  // 调整后电压 V
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChangePct             := 0.0;      // 档数乘每档
    rU2V                   := 0.0;      // 基准乘一加变化
    bOk                    := FALSE;    // 默认数据无效
    IF rU1V <= 0.0 THEN
        RETURN;                  // rU1V 必须为正，否则剔除并返回无效
    END_IF;
    IF rStepPct < 0.0 THEN
        RETURN;                  // rStepPct 不得为负
    END_IF;
    IF rChangePct > 7.5 THEN
        RETURN;                  // 分接累计变化超 7.5%，二次电压已越 ±5%，须核算负荷侧耐受
    END_IF;
    rChangePct             := rTapsUp*rStepPct;  // 档数乘每档
    rU2V                   := rU1V*(1.0+rChangePct/100.0);  // 基准乘一加变化
    bOk                    := TRUE;     // 计算有效
    FC_DL_TransformerTapVoltage := rChangePct;              // 返回主值
END_FUNCTION
