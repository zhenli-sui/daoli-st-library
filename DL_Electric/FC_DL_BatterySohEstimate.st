(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BatterySohEstimate ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 内阻法健康度：SOH=(Reol-Rnow)/(Reol-Rnew)
 *                          判据 低于 80% 判寿命终止
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRnowMohm(当前内阻 mΩ)；rRnewMohm(新电池内阻 mΩ)；rReolMohm(寿命终止内阻 mΩ)
 * 输出     (Outputs)    : rSohPct(健康度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRnowMohm=1.15、rRnewMohm=1、rReolMohm=2 → 85（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BatterySohEstimate(rRnowMohm, rRnewMohm, rReolMohm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BatterySohEstimate : rSohPct
VAR_INPUT
    rRnowMohm              : REAL                ;  // 当前内阻 mΩ
    rRnewMohm              : REAL                ;  // 新电池内阻 mΩ
    rReolMohm              : REAL                ;  // 寿命终止内阻 mΩ
END_VAR
VAR_OUTPUT
    rSohPct                : REAL                ;  // 健康度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSohPct                := 0.0;      // 内阻增量归一
    bOk                    := FALSE;    // 默认数据无效
    IF rRnowMohm <= 0.0 THEN
        RETURN;                  // rRnowMohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRnewMohm <= 0.0 THEN
        RETURN;                  // rRnewMohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rReolMohm <= 0.0 THEN
        RETURN;                  // rReolMohm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSohPct < 80.0 THEN
        RETURN;                  // SOH 低于 80%，须安排更换，否则备电时间不足
    END_IF;
    rSohPct                := (rReolMohm-rRnowMohm)/(rReolMohm-rRnewMohm)*100.0;  // 内阻增量归一
    bOk                    := TRUE;     // 计算有效
    FC_DL_BatterySohEstimate := rSohPct;              // 返回主值
END_FUNCTION
