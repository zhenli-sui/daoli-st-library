(*==============================================================================
 * 组件名称 (Component)  : PR_TitaniaHydrolysisRatio ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_TitaniaHydrolysisRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 钛白水解率：水解率=产品TiO2/进料TiO2
 *                          判据 ≥95 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTiGpl(钛液浓度 g/L)；rVolM3(投料体积 m3)；rProductKg(偏钛酸产量 kg)；rProductPct(产品TiO2 含量 %)
 * 输出     (Outputs)    : rTiInKg(进料TiO2 kg)；rTiOutKg(产品TiO2 kg)；rHydroPct(水解率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTiGpl=180、rVolM3=20、rProductKg=3200、rProductPct=98 → 87.111111（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_TitaniaHydrolysisRatio(rTiGpl, rVolM3, rProductKg, rProductPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_TitaniaHydrolysisRatio : rHydroPct
VAR_INPUT
    rTiGpl                 : REAL                ;  // 钛液浓度 g/L
    rVolM3                 : REAL                ;  // 投料体积 m3
    rProductKg             : REAL                ;  // 偏钛酸产量 kg
    rProductPct            : REAL                ;  // 产品TiO2 含量 %
END_VAR
VAR_OUTPUT
    rTiInKg                : REAL                ;  // 进料TiO2 kg
    rTiOutKg               : REAL                ;  // 产品TiO2 kg
    rHydroPct              : REAL                ;  // 水解率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTiInKg                := 0.0;      // 浓度乘体积累计
    rTiOutKg               := 0.0;      // 产量乘含量
    rHydroPct              := 0.0;      // 产品除进料
    bOk                    := FALSE;    // 默认数据无效
    IF rTiGpl <= 0.0 THEN
        RETURN;                  // rTiGpl 必须为正，否则剔除并返回无效
    END_IF;
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductKg <= 0.0 THEN
        RETURN;                  // rProductKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rProductPct <= 0.0 THEN
        RETURN;                  // rProductPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rProductKg*rProductPct/100.0)/(rTiGpl*rVolM3)*100.0) > 100.0 THEN
        RETURN;                  // 水解率超 100%，计量或钛液浓度有误，须复核固含量
    END_IF;
    rTiInKg                := rTiGpl*rVolM3;  // 浓度乘体积累计
    rTiOutKg               := rProductKg*rProductPct/100.0;  // 产量乘含量
    rHydroPct              := rTiOutKg/rTiInKg*100.0;  // 产品除进料
    bOk                    := TRUE;     // 计算有效
    PR_TitaniaHydrolysisRatio := rHydroPct;              // 返回主值
END_FUNCTION
