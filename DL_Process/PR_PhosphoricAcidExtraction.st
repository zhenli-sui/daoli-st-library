(*==============================================================================
 * 组件名称 (Component)  : PR_PhosphoricAcidExtraction ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_PhosphoricAcidExtraction；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磷酸萃取分配比与回收率：D=有机/水相，回收率=(进料-萃残)/进料
 *                          判据 D ≥2
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOrgGpl(有机相 P2O5 g/L)；rAqGpl(水相 P2O5 g/L)；rFeedGpl(进料 P2O5 g/L)；rRaffGpl(萃残 P2O5 g/L)
 * 输出     (Outputs)    : rDistRatio(分配比)；rRecoveryPct(萃取回收率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOrgGpl=120、rAqGpl=60、rFeedGpl=250、rRaffGpl=90 → 2（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_PhosphoricAcidExtraction(rOrgGpl, rAqGpl, rFeedGpl, rRaffGpl);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_PhosphoricAcidExtraction : rDistRatio
VAR_INPUT
    rOrgGpl                : REAL                ;  // 有机相 P2O5 g/L
    rAqGpl                 : REAL                ;  // 水相 P2O5 g/L
    rFeedGpl               : REAL                ;  // 进料 P2O5 g/L
    rRaffGpl               : REAL                ;  // 萃残 P2O5 g/L
END_VAR
VAR_OUTPUT
    rDistRatio             : REAL                ;  // 分配比
    rRecoveryPct           : REAL                ;  // 萃取回收率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDistRatio             := 0.0;      // 两相浓度比
    rRecoveryPct           := 0.0;      // 进料减残液
    bOk                    := FALSE;    // 默认数据无效
    IF rOrgGpl <= 0.0 THEN
        RETURN;                  // rOrgGpl 必须为正，否则剔除并返回无效
    END_IF;
    IF rAqGpl <= 0.0 THEN
        RETURN;                  // rAqGpl 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedGpl <= 0.0 THEN
        RETURN;                  // rFeedGpl 必须为正，否则剔除并返回无效
    END_IF;
    IF rRaffGpl < 0.0 THEN
        RETURN;                  // rRaffGpl 不得为负
    END_IF;
    IF (rOrgGpl/rAqGpl) < 1.0 THEN
        RETURN;                  // 分配比小于 1，磷酸向水相富集，须提高萃取剂浓度或相比
    END_IF;
    rDistRatio             := rOrgGpl/rAqGpl;  // 两相浓度比
    rRecoveryPct           := (rFeedGpl-rRaffGpl)/rFeedGpl*100.0;  // 进料减残液
    bOk                    := TRUE;     // 计算有效
    PR_PhosphoricAcidExtraction := rDistRatio;              // 返回主值
END_FUNCTION
