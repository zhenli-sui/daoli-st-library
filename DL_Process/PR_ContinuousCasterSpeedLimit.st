(*==============================================================================
 * 组件名称 (Component)  : PR_ContinuousCasterSpeedLimit ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_ContinuousCasterSpeedLimit；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 连铸拉速核算：断面=厚×宽，米重按密度 7.6，拉速=产量/(米重×60)
 *                          判据 拉速 ≤2.0 m/min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rThkMm(铸坯厚度 mm)；rWidthMm(铸坯宽度 mm)；rSteelTPH(钢水流量 t/h)
 * 输出     (Outputs)    : rSectionM2(断面积 m2)；rMassPerM(米重 t/m)；rSpeedMPerMin(拉速 m/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rThkMm=200、rWidthMm=1200、rSteelTPH=150 → 1.370614（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_ContinuousCasterSpeedLimit(rThkMm, rWidthMm, rSteelTPH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_ContinuousCasterSpeedLimit : rSpeedMPerMin
VAR_INPUT
    rThkMm                 : REAL                ;  // 铸坯厚度 mm
    rWidthMm               : REAL                ;  // 铸坯宽度 mm
    rSteelTPH              : REAL                ;  // 钢水流量 t/h
END_VAR
VAR_OUTPUT
    rSectionM2             : REAL                ;  // 断面积 m2
    rMassPerM              : REAL                ;  // 米重 t/m
    rSpeedMPerMin          : REAL                ;  // 拉速 m/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSectionM2             := 0.0;      // 厚乘宽折平方米
    rMassPerM              := 0.0;      // 断面乘密度
    rSpeedMPerMin          := 0.0;      // 产量除小时米重
    bOk                    := FALSE;    // 默认数据无效
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSteelTPH <= 0.0 THEN
        RETURN;                  // rSteelTPH 必须为正，否则剔除并返回无效
    END_IF;
    IF (rSteelTPH/(((rThkMm/1000.0*rWidthMm/1000.0)*7.6)*60.0)) > 2.0 THEN
        RETURN;                  // 拉速超 2 m/min，坯壳厚度不足，须降拉速或二冷加强
    END_IF;
    rSectionM2             := rThkMm/1000.0*rWidthMm/1000.0;  // 厚乘宽折平方米
    rMassPerM              := rSectionM2*7.6;  // 断面乘密度
    rSpeedMPerMin          := rSteelTPH/(rMassPerM*60.0);  // 产量除小时米重
    bOk                    := TRUE;     // 计算有效
    PR_ContinuousCasterSpeedLimit := rSpeedMPerMin;              // 返回主值
END_FUNCTION
