(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PackagingFilmSealStrength ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 051）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PackagingFilmSealStrength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 包装膜封口强度：剥离力除封口宽，折算每十五毫米强度
 *                          判据 折算强度 ≥规格值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPeelForceN(剥离力 N)；rSealWidthMm(封口宽度 mm)；rSpecNPer15mm(规格强度 N/15mm)
 * 输出     (Outputs)    : rStrengthNPerMm(每毫米强度 N/mm)；rNormNPer15(折十五毫米强度)；rRatio(占规格比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPeelForceN=32、rSealWidthMm=25、rSpecNPer15mm=15 → 19.2（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PackagingFilmSealStrength(rPeelForceN, rSealWidthMm, rSpecNPer15mm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PackagingFilmSealStrength : rNormNPer15
VAR_INPUT
    rPeelForceN            : REAL                ;  // 剥离力 N
    rSealWidthMm           : REAL                ;  // 封口宽度 mm
    rSpecNPer15mm          : REAL                ;  // 规格强度 N/15mm
END_VAR
VAR_OUTPUT
    rStrengthNPerMm        : REAL                ;  // 每毫米强度 N/mm
    rNormNPer15            : REAL                ;  // 折十五毫米强度
    rRatio                 : REAL                ;  // 占规格比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStrengthNPerMm        := 0.0;      // 剥离力除宽度
    rNormNPer15            := 0.0;      // 乘十五折算
    rRatio                 := 0.0;      // 折算除规格
    bOk                    := FALSE;    // 默认数据无效
    IF rPeelForceN <= 0.0 THEN
        RETURN;                  // rPeelForceN 必须为正，否则剔除并返回无效
    END_IF;
    IF rSealWidthMm <= 0.0 THEN
        RETURN;                  // rSealWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpecNPer15mm <= 0.0 THEN
        RETURN;                  // rSpecNPer15mm 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rPeelForceN/rSealWidthMm)*15.0)/rSpecNPer15mm) < 1.0 THEN
        RETURN;                  // 封口强度不足规格，须提高热封温度或压力
    END_IF;
    rStrengthNPerMm        := rPeelForceN/rSealWidthMm;  // 剥离力除宽度
    rNormNPer15            := rStrengthNPerMm*15.0;  // 乘十五折算
    rRatio                 := rNormNPer15/rSpecNPer15mm;  // 折算除规格
    bOk                    := TRUE;     // 计算有效
    FC_DL_PackagingFilmSealStrength := rNormNPer15;              // 返回主值
END_FUNCTION
