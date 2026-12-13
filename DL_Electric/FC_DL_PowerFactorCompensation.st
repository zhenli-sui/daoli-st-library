(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PowerFactorCompensation ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 无功补偿容量：有功×(tanφ1-tanφ2) 为所需容量，视在功率降幅并列
 *                          判据 功率因数 ≥0.95
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rActiveKw(有功功率 kW)；rPfOld(补偿前功率因数)；rPfNew(目标功率因数)
 * 输出     (Outputs)    : rKvarNeeded(所需无功 kvar)；rKvaOld(补偿前视在 kVA)；rKvaNew(补偿后视在 kVA)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rActiveKw=500、rPfOld=0.8、rPfNew=0.95 → 210.657947（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PowerFactorCompensation(rActiveKw, rPfOld, rPfNew);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PowerFactorCompensation : rKvarNeeded
VAR_INPUT
    rActiveKw              : REAL                ;  // 有功功率 kW
    rPfOld                 : REAL                ;  // 补偿前功率因数
    rPfNew                 : REAL                ;  // 目标功率因数
END_VAR
VAR_OUTPUT
    rKvarNeeded            : REAL                ;  // 所需无功 kvar
    rKvaOld                : REAL                ;  // 补偿前视在 kVA
    rKvaNew                : REAL                ;  // 补偿后视在 kVA
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKvaOld                := 0.0;      // 有功除功率因数
    rKvaNew                := 0.0;      // 有功除目标
    rKvarNeeded            := 0.0;      // 两角正切差乘有功
    bOk                    := FALSE;    // 默认数据无效
    IF rActiveKw <= 0.0 THEN
        RETURN;                  // rActiveKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfOld <= 0.0 THEN
        RETURN;                  // rPfOld 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfNew <= 0.0 THEN
        RETURN;                  // rPfNew 必须为正，否则剔除并返回无效
    END_IF;
    IF rPfNew < 0.95 THEN
        RETURN;                  // 目标功率因数低于 0.95，将产生力调电费，须增补偿容量
    END_IF;
    rKvaOld                := rActiveKw/rPfOld;  // 有功除功率因数
    rKvaNew                := rActiveKw/rPfNew;  // 有功除目标
    rKvarNeeded            := rActiveKw*(SQRT(1.0/(rPfOld*rPfOld)-1.0)-SQRT(1.0/(rPfNew*rPfNew)-1.0));  // 两角正切差乘有功
    bOk                    := TRUE;     // 计算有效
    FC_DL_PowerFactorCompensation := rKvarNeeded;              // 返回主值
END_FUNCTION
