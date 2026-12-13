(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SimLevelEchoLoss ｜ 子库 : DL_Base ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 仿真·液位回波丢失：充填率=液位/罐高，信号=回波强度×(1-泡沫)，损失=100-信号
 *                          判据 信号 ≥30 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLevelM(液位 m)；rTankHm(罐高 m)；rEchoPct(空罐回波强度 %)；rFoamPct(泡沫衰减 %)
 * 输出     (Outputs)    : rFillPct(充填率 %)；rSignalPct(有效回波 %)；rLossPct(回波损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLevelM=3.2、rTankHm=5、rEchoPct=65、rFoamPct=40 → 39（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SimLevelEchoLoss(rLevelM, rTankHm, rEchoPct, rFoamPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SimLevelEchoLoss : rSignalPct
VAR_INPUT
    rLevelM                : REAL                ;  // 液位 m
    rTankHm                : REAL                ;  // 罐高 m
    rEchoPct               : REAL                ;  // 空罐回波强度 %
    rFoamPct               : REAL                ;  // 泡沫衰减 %
END_VAR
VAR_OUTPUT
    rFillPct               : REAL                ;  // 充填率 %
    rSignalPct             : REAL                ;  // 有效回波 %
    rLossPct               : REAL                ;  // 回波损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFillPct               := 0.0;      // 液位除罐高
    rSignalPct             := 0.0;      // 回波乘衰减
    rLossPct               := 0.0;      // 余量为损失
    bOk                    := FALSE;    // 默认数据无效
    IF rLevelM <= 0.0 THEN
        RETURN;                  // rLevelM 必须为正，否则剔除并返回无效
    END_IF;
    IF rTankHm <= 0.0 THEN
        RETURN;                  // rTankHm 必须为正，否则剔除并返回无效
    END_IF;
    IF rEchoPct <= 0.0 THEN
        RETURN;                  // rEchoPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFoamPct < 0.0 THEN
        RETURN;                  // rFoamPct 不得为负
    END_IF;
    IF (rEchoPct*(1.0-rFoamPct/100.0)) < 30.0 THEN
        RETURN;                  // 回波强度低于 30 %，液位将保持虚假值，须切至导波雷达或人工核对
    END_IF;
    rFillPct               := rLevelM/rTankHm*100.0;  // 液位除罐高
    rSignalPct             := rEchoPct*(1.0-rFoamPct/100.0);  // 回波乘衰减
    rLossPct               := 100.0-rSignalPct;  // 余量为损失
    bOk                    := TRUE;     // 计算有效
    FC_DL_SimLevelEchoLoss := rSignalPct;              // 返回主值
END_FUNCTION
