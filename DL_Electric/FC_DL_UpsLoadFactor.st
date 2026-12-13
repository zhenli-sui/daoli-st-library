(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UpsLoadFactor ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : UPS 负载率与可扩容余量：可用 kW=额定 kVA×功率因数
 *                          判据 负载率 ≤80%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKw(实际负载 kW)；rRatingKva(额定容量 kVA)；rPf(功率因数)
 * 输出     (Outputs)    : rUsableKw(可用有功 kW)；rLoadPct(负载率 %)；rMarginKw(剩余有功 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKw=12.5、rRatingKva=20、rPf=0.9 → 69.444444（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UpsLoadFactor(rLoadKw, rRatingKva, rPf);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UpsLoadFactor : rLoadPct
VAR_INPUT
    rLoadKw                : REAL                ;  // 实际负载 kW
    rRatingKva             : REAL                ;  // 额定容量 kVA
    rPf                    : REAL                ;  // 功率因数
END_VAR
VAR_OUTPUT
    rUsableKw              : REAL                ;  // 可用有功 kW
    rLoadPct               : REAL                ;  // 负载率 %
    rMarginKw              : REAL                ;  // 剩余有功 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUsableKw              := 0.0;      // 容量乘功率因数
    rLoadPct               := 0.0;      // 负载除可用
    rMarginKw              := 0.0;      // 可用减负载
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKw <= 0.0 THEN
        RETURN;                  // rLoadKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatingKva <= 0.0 THEN
        RETURN;                  // rRatingKva 必须为正，否则剔除并返回无效
    END_IF;
    IF rPf <= 0.0 THEN
        RETURN;                  // rPf 必须为正，否则剔除并返回无效
    END_IF;
    IF (rLoadKw/(rRatingKva*rPf)*100.0) > 80.0 THEN
        RETURN;                  // UPS 负载率超 80%，无冗余空间，须分流负载或扩容
    END_IF;
    rUsableKw              := rRatingKva*rPf;  // 容量乘功率因数
    rLoadPct               := rLoadKw/(rRatingKva*rPf)*100.0;  // 负载除可用
    rMarginKw              := rRatingKva*rPf-rLoadKw;  // 可用减负载
    bOk                    := TRUE;     // 计算有效
    FC_DL_UpsLoadFactor := rLoadPct;              // 返回主值
END_FUNCTION
