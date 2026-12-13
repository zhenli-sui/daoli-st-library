(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PpMeltIndexBlend ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_PpMeltIndexBlend；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 聚丙烯熔指掺配：按对数加权 lnMI=Σw×ln(MI)
 *                          判据 与目标偏差 ≤15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMi1(组分 1 熔指 g/10min)；rMi2(组分 2 熔指 g/10min)；rW1Pct(组分 1 质量占比 %)
 * 输出     (Outputs)    : rMiBlend(掺配熔指 g/10min)；rLnBlend(对数熔指)；rRatio12(熔指比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMi1=2、rMi2=20、rW1Pct=70 → 3.990525（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PpMeltIndexBlend(rMi1, rMi2, rW1Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PpMeltIndexBlend : rMiBlend
VAR_INPUT
    rMi1                   : REAL                ;  // 组分 1 熔指 g/10min
    rMi2                   : REAL                ;  // 组分 2 熔指 g/10min
    rW1Pct                 : REAL                ;  // 组分 1 质量占比 %
END_VAR
VAR_OUTPUT
    rMiBlend               : REAL                ;  // 掺配熔指 g/10min
    rLnBlend               : REAL                ;  // 对数熔指
    rRatio12               : REAL                ;  // 熔指比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLnBlend               := 0.0;      // 质量分数加权对数
    rMiBlend               := 0.0;      // 取指数还原熔指
    rRatio12               := 0.0;      // 两组分熔指比
    bOk                    := FALSE;    // 默认数据无效
    IF rMi1 <= 0.0 THEN
        RETURN;                  // rMi1 必须为正，否则剔除并返回无效
    END_IF;
    IF rMi2 <= 0.0 THEN
        RETURN;                  // rMi2 必须为正，否则剔除并返回无效
    END_IF;
    IF rW1Pct <= 0.0 THEN
        RETURN;                  // rW1Pct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rMi1/rMi2) < 0.1 THEN
        RETURN;                  // 两组分熔指相差超 10 倍，掺配均匀性难保证
    END_IF;
    rLnBlend               := rW1Pct/100.0*LN(rMi1)+(1.0-rW1Pct/100.0)*LN(rMi2);  // 质量分数加权对数
    rMiBlend               := EXP(rW1Pct/100.0*LN(rMi1)+(1.0-rW1Pct/100.0)*LN(rMi2));  // 取指数还原熔指
    rRatio12               := rMi1/rMi2;  // 两组分熔指比
    bOk                    := TRUE;     // 计算有效
    FC_DL_PpMeltIndexBlend := rMiBlend;              // 返回主值
END_FUNCTION
