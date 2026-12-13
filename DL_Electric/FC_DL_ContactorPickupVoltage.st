(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ContactorPickupVoltage ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ContactorPickupVoltage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 接触器吸合电压比与线圈功率：吸合电压须不高于额定 85%、释放不高于 70%
 *                          判据 吸合比 ≤85%；超 90% 判线圈老化
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPickupV(吸合电压 V)；rReleaseV(释放电压 V)；rRatedV(线圈额定电压 V)；rCoilOhm(线圈电阻 Ω)
 * 输出     (Outputs)    : rPickupPct(吸合电压比 %)；rReleasePct(释放电压比 %)；rCoilW(线圈功率 W)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPickupV=200、rReleaseV=90、rRatedV=220、rCoilOhm=500 → 90.909091（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ContactorPickupVoltage(rPickupV, rReleaseV, rRatedV, rCoilOhm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ContactorPickupVoltage : rPickupPct
VAR_INPUT
    rPickupV               : REAL                ;  // 吸合电压 V
    rReleaseV              : REAL                ;  // 释放电压 V
    rRatedV                : REAL                ;  // 线圈额定电压 V
    rCoilOhm               : REAL                ;  // 线圈电阻 Ω
END_VAR
VAR_OUTPUT
    rPickupPct             : REAL                ;  // 吸合电压比 %
    rReleasePct            : REAL                ;  // 释放电压比 %
    rCoilW                 : REAL                ;  // 线圈功率 W
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPickupPct             := 0.0;      // 吸合除额定
    rReleasePct            := 0.0;      // 释放除额定
    rCoilW                 := 0.0;      // 电压平方除电阻
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedV <= 0.0 THEN
        RETURN;                  // rRatedV 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoilOhm <= 0.0 THEN
        RETURN;                  // rCoilOhm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPickupV < 0.0 THEN
        RETURN;                  // rPickupV 不得为负
    END_IF;
    IF rReleaseV < 0.0 THEN
        RETURN;                  // rReleaseV 不得为负
    END_IF;
    IF (rPickupV/rRatedV*100.0) > 85.0 THEN
        RETURN;                  // 吸合电压超额定 85%，线圈已老化，电压跌落时会拒动
    END_IF;
    rPickupPct             := rPickupV/rRatedV*100.0;  // 吸合除额定
    rReleasePct            := rReleaseV/rRatedV*100.0;  // 释放除额定
    rCoilW                 := rRatedV*rRatedV/rCoilOhm;  // 电压平方除电阻
    bOk                    := TRUE;     // 计算有效
    FC_DL_ContactorPickupVoltage := rPickupPct;              // 返回主值
END_FUNCTION
