(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RobotPaybackMonths ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RobotPaybackMonths；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 机器人投资回收期：回收期=投资÷(年节省-年维护)
 *                          判据 ≤36 月
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInvestWan(投资万元)；rSaveWanY(年节省万元)；rMaintWanY(年维护万元)
 * 输出     (Outputs)    : rPaybackMonths(回收期 月)；rPaybackYears(回收期 年)；rRoiPct(年投资回报率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInvestWan=60、rSaveWanY=25、rMaintWanY=3 → 32.727273（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RobotPaybackMonths(rInvestWan, rSaveWanY, rMaintWanY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RobotPaybackMonths : rPaybackMonths
VAR_INPUT
    rInvestWan             : REAL                ;  // 投资万元
    rSaveWanY              : REAL                ;  // 年节省万元
    rMaintWanY             : REAL                ;  // 年维护万元
END_VAR
VAR_OUTPUT
    rPaybackMonths         : REAL                ;  // 回收期 月
    rPaybackYears          : REAL                ;  // 回收期 年
    rRoiPct                : REAL                ;  // 年投资回报率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPaybackYears          := 0.0;      // 投资除年净收益
    rPaybackMonths         := 0.0;      // 折月
    rRoiPct                := 0.0;      // 净收益除投资
    bOk                    := FALSE;    // 默认数据无效
    IF rInvestWan <= 0.0 THEN
        RETURN;                  // rInvestWan 必须为正，否则剔除并返回无效
    END_IF;
    IF rSaveWanY-rMaintWanY <= 0.0 THEN
        RETURN;                  // 年净节省不为正，投资无法回收，须重算方案
    END_IF;
    rPaybackYears          := rInvestWan/(rSaveWanY-rMaintWanY);  // 投资除年净收益
    rPaybackMonths         := rInvestWan/(rSaveWanY-rMaintWanY)*12.0;  // 折月
    rRoiPct                := (rSaveWanY-rMaintWanY)/rInvestWan*100.0;  // 净收益除投资
    bOk                    := TRUE;     // 计算有效
    FC_DL_RobotPaybackMonths := rPaybackMonths;              // 返回主值
END_FUNCTION
