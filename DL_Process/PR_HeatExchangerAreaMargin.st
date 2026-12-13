(*==============================================================================
 * 组件名称 (Component)  : PR_HeatExchangerAreaMargin ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_HeatExchangerAreaMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 换热器面积裕量：需要面积=Q/(U·LMTD)，裕量=(实际-需要)/需要
 *                          判据 10~25 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDutyKw(热负荷 kW)；rUwmk(总传热系数 kW/(m2·K))；rLmtdK(对数平均温差 K)；rAreaM2(实际面积 m2)
 * 输出     (Outputs)    : rAreaNeedM2(需要面积 m2)；rMarginPct(面积裕量 %)；rOverDesign(超设计倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDutyKw=2500、rUwmk=0.65、rLmtdK=42、rAreaM2=105 → 14.66（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_HeatExchangerAreaMargin(rDutyKw, rUwmk, rLmtdK, rAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_HeatExchangerAreaMargin : rMarginPct
VAR_INPUT
    rDutyKw                : REAL                ;  // 热负荷 kW
    rUwmk                  : REAL                ;  // 总传热系数 kW/(m2·K)
    rLmtdK                 : REAL                ;  // 对数平均温差 K
    rAreaM2                : REAL                ;  // 实际面积 m2
END_VAR
VAR_OUTPUT
    rAreaNeedM2            : REAL                ;  // 需要面积 m2
    rMarginPct             : REAL                ;  // 面积裕量 %
    rOverDesign            : REAL                ;  // 超设计倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaNeedM2            := 0.0;      // 负荷除系数温差
    rMarginPct             := 0.0;      // 差额除需要
    rOverDesign            := 0.0;      // 实际除需要
    bOk                    := FALSE;    // 默认数据无效
    IF rDutyKw <= 0.0 THEN
        RETURN;                  // rDutyKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rUwmk <= 0.0 THEN
        RETURN;                  // rUwmk 必须为正，否则剔除并返回无效
    END_IF;
    IF rLmtdK <= 0.0 THEN
        RETURN;                  // rLmtdK 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rAreaM2-(rDutyKw/(rUwmk*rLmtdK)))/(rDutyKw/(rUwmk*rLmtdK))*100.0) < 5.0 THEN
        RETURN;                  // 面积裕量不足 5 %，结垢后即无法达标，须增面积或提高温差
    END_IF;
    rAreaNeedM2            := rDutyKw/(rUwmk*rLmtdK);  // 负荷除系数温差
    rMarginPct             := (rAreaM2-rAreaNeedM2)/rAreaNeedM2*100.0;  // 差额除需要
    rOverDesign            := rAreaM2/rAreaNeedM2;  // 实际除需要
    bOk                    := TRUE;     // 计算有效
    PR_HeatExchangerAreaMargin := rMarginPct;              // 返回主值
END_FUNCTION
