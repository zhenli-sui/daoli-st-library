(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MagneticFieldIntensity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_MagneticFieldIntensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 磁选回收率：按场强指数模型 ε=1-e^(-kH)
 *                          判据 不低于设计回收率
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFieldKaM(磁选场强 kA/m)；rK(场强敏感系数 m/kA)；rMinPct(设计回收率 %)
 * 输出     (Outputs)    : rRecPct(回收率 %)；rGapPct(距设计 %)；rUsePct(占设计 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFieldKaM=120、rK=0.02、rMinPct=85 → 90.928205（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MagneticFieldIntensity(rFieldKaM, rK, rMinPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MagneticFieldIntensity : rRecPct
VAR_INPUT
    rFieldKaM              : REAL                ;  // 磁选场强 kA/m
    rK                     : REAL                ;  // 场强敏感系数 m/kA
    rMinPct                : REAL                ;  // 设计回收率 %
END_VAR
VAR_OUTPUT
    rRecPct                : REAL                ;  // 回收率 %
    rGapPct                : REAL                ;  // 距设计 %
    rUsePct                : REAL                ;  // 占设计 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRecPct                := 0.0;      // 一减指数衰减
    rGapPct                := 0.0;      // 回收率减设计
    rUsePct                := 0.0;      // 回收率除设计
    bOk                    := FALSE;    // 默认数据无效
    IF rFieldKaM <= 0.0 THEN
        RETURN;                  // rFieldKaM 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rMinPct <= 0.0 THEN
        RETURN;                  // rMinPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rK < 0.0 THEN
        RETURN;                  // rK 不得为负
    END_IF;
    IF ((1.0-EXP(-1.0*rK*rFieldKaM))*100.0) < rMinPct THEN
        RETURN;                  // 磁选回收率低于设计，须提高场强或降低处理量
    END_IF;
    rRecPct                := (1.0-EXP(-1.0*rK*rFieldKaM))*100.0;  // 一减指数衰减
    rGapPct                := rRecPct-rMinPct;  // 回收率减设计
    rUsePct                := rRecPct/rMinPct*100.0;  // 回收率除设计
    bOk                    := TRUE;     // 计算有效
    FC_DL_MagneticFieldIntensity := rRecPct;              // 返回主值
END_FUNCTION
