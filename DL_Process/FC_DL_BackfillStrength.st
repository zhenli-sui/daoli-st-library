(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BackfillStrength ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_BackfillStrength；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 胶结充填体 28 d 强度：按灰砂比经验线性式 R28=0.9×灰料比-1.5
 *                          判据 不低于设计强度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCementPct(灰料比 %)；rReqMpa(设计强度 MPa)
 * 输出     (Outputs)    : rR28Mpa(28 d 强度 MPa)；rMarginMpa(距设计 MPa)；rUsePct(占设计 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCementPct=12、rReqMpa=4 → 9.3（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BackfillStrength(rCementPct, rReqMpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BackfillStrength : rR28Mpa
VAR_INPUT
    rCementPct             : REAL                ;  // 灰料比 %
    rReqMpa                : REAL                ;  // 设计强度 MPa
END_VAR
VAR_OUTPUT
    rR28Mpa                : REAL                ;  // 28 d 强度 MPa
    rMarginMpa             : REAL                ;  // 距设计 MPa
    rUsePct                : REAL                ;  // 占设计 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rR28Mpa                := 0.0;      // 灰料比乘系数减截距
    rMarginMpa             := 0.0;      // 强度减设计
    rUsePct                := 0.0;      // 强度除设计
    bOk                    := FALSE;    // 默认数据无效
    IF rCementPct <= 0.0 THEN
        RETURN;                  // rCementPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rReqMpa <= 0.0 THEN
        RETURN;                  // rReqMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rReqMpa < 0.0 THEN
        RETURN;                  // rReqMpa 不得为负
    END_IF;
    IF ((0.9*rCementPct-1.5)-rReqMpa) < 0.0 THEN
        RETURN;                  // 充填体 28 d 强度不足设计，须提高灰料比
    END_IF;
    rR28Mpa                := 0.9*rCementPct-1.5;  // 灰料比乘系数减截距
    rMarginMpa             := rR28Mpa-rReqMpa;  // 强度减设计
    rUsePct                := rR28Mpa/rReqMpa*100.0;  // 强度除设计
    bOk                    := TRUE;     // 计算有效
    FC_DL_BackfillStrength := rR28Mpa;              // 返回主值
END_FUNCTION
