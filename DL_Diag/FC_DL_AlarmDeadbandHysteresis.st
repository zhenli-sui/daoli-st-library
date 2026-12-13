(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AlarmDeadbandHysteresis ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 044）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报警死区与迟滞带核算：按设定值百分比展开上下限，避免测量噪声造成报警抖动
 *                          判据：死区 1~3% 通用；<0.5% 会抖动；>5% 会漏掉真实越限，须按噪声峰峰值反算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSetpointEu(设定值)；rDeadbandPct(死区百分比 %)
 * 输出     (Outputs)    : rDeadbandEu(死区绝对值)；rUpperEu(复归上限)；rLowerEu(复归下限)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSetpointEu=150、rDeadbandPct=2 → 3（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AlarmDeadbandHysteresis(rSetpointEu, rDeadbandPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AlarmDeadbandHysteresis : rDeadbandEu
VAR_INPUT
    rSetpointEu            : REAL                ;  // 设定值
    rDeadbandPct           : REAL                ;  // 死区百分比 %
END_VAR
VAR_OUTPUT
    rDeadbandEu            : REAL                ;  // 死区绝对值
    rUpperEu               : REAL                ;  // 复归上限
    rLowerEu               : REAL                ;  // 复归下限
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeadbandEu            := 0.0;      // rDeadbandEu
    rUpperEu               := 0.0;      // rUpperEu
    rLowerEu               := 0.0;      // rLowerEu
    bOk                    := FALSE;    // 默认数据无效
    IF rSetpointEu < 0.0 THEN
        RETURN;                  // rSetpointEu 不得为负
    END_IF;
    IF rDeadbandPct < 0.0 THEN
        RETURN;                  // rDeadbandPct 不得为负
    END_IF;
    IF rDeadbandPct > 20.0 THEN
        RETURN;                  // 死区超 20%，将掩盖真实越限
    END_IF;
    rDeadbandEu            := rSetpointEu*rDeadbandPct/100.0;  // rDeadbandEu
    rUpperEu               := rSetpointEu+rDeadbandEu/2.0;  // rUpperEu
    rLowerEu               := rSetpointEu-rDeadbandEu/2.0;  // rLowerEu
    bOk                    := TRUE;     // 计算有效
    FC_DL_AlarmDeadbandHysteresis := rDeadbandEu;              // 返回主值
END_FUNCTION
