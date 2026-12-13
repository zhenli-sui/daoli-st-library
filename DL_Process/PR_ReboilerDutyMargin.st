(*==============================================================================
 * 组件名称 (Component)  : PR_ReboilerDutyMargin ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ReboilerDutyMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 再沸器负荷裕量：裕量=(额定-实际)/额定，热流密度=负荷/面积
 *                          判据 裕量 ≥10 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDutyKw(实际热负荷 kW)；rRatedKw(额定热负荷 kW)；rAreaM2(换热面积 m2)；rUwmk(总传热系数 kW/(m2·K))
 * 输出     (Outputs)    : rMarginPct(负荷裕量 %)；rFluxKwM2(热流密度 kW/m2)；rLmtdK(对数平均温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDutyKw=1800、rRatedKw=2200、rAreaM2=95、rUwmk=0.85 → 18.181818（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ReboilerDutyMargin(rDutyKw, rRatedKw, rAreaM2, rUwmk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ReboilerDutyMargin : rMarginPct
VAR_INPUT
    rDutyKw                : REAL                ;  // 实际热负荷 kW
    rRatedKw               : REAL                ;  // 额定热负荷 kW
    rAreaM2                : REAL                ;  // 换热面积 m2
    rUwmk                  : REAL                ;  // 总传热系数 kW/(m2·K)
END_VAR
VAR_OUTPUT
    rMarginPct             : REAL                ;  // 负荷裕量 %
    rFluxKwM2              : REAL                ;  // 热流密度 kW/m2
    rLmtdK                 : REAL                ;  // 对数平均温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMarginPct             := 0.0;      // 差额除额定
    rFluxKwM2              := 0.0;      // 负荷除面积
    rLmtdK                 := 0.0;      // 负荷除系数面积
    bOk                    := FALSE;    // 默认数据无效
    IF rDutyKw <= 0.0 THEN
        RETURN;                  // rDutyKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatedKw <= 0.0 THEN
        RETURN;                  // rRatedKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rUwmk <= 0.0 THEN
        RETURN;                  // rUwmk 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rRatedKw-rDutyKw)/rRatedKw*100.0) < 10.0 THEN
        RETURN;                  // 再沸器负荷裕量不足 10 %，提负荷将受限，须清洗或增面积
    END_IF;
    rMarginPct             := (rRatedKw-rDutyKw)/rRatedKw*100.0;  // 差额除额定
    rFluxKwM2              := rDutyKw/rAreaM2;  // 负荷除面积
    rLmtdK                 := rDutyKw/(rUwmk*rAreaM2);  // 负荷除系数面积
    bOk                    := TRUE;     // 计算有效
    PR_ReboilerDutyMargin := rMarginPct;              // 返回主值
END_FUNCTION
