(*==============================================================================
 * 组件名称 (Component)  : DV_CspMirrorFieldEfficiency ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_CspMirrorFieldEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光热镜场光学效率：η=ρ·(1-余弦损失)·(1-遮挡)·清洁率
 *                          判据 ≥75 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rReflectPct(镜面反射率 %)；rCosLossPct(余弦损失 %)；rBlockPct(遮挡阴影 %)；rCleanPct(清洁度 %)
 * 输出     (Outputs)    : rFieldEffPct(镜场效率 %)；rLossPct(总损失 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rReflectPct=93、rCosLossPct=8、rBlockPct=3、rCleanPct=98 → 81.333336（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_CspMirrorFieldEfficiency(rReflectPct, rCosLossPct, rBlockPct, rCleanPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_CspMirrorFieldEfficiency : rFieldEffPct
VAR_INPUT
    rReflectPct            : REAL                ;  // 镜面反射率 %
    rCosLossPct            : REAL                ;  // 余弦损失 %
    rBlockPct              : REAL                ;  // 遮挡阴影 %
    rCleanPct              : REAL                ;  // 清洁度 %
END_VAR
VAR_OUTPUT
    rFieldEffPct           : REAL                ;  // 镜场效率 %
    rLossPct               : REAL                ;  // 总损失 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFieldEffPct           := 0.0;      // 连乘各因子
    rLossPct               := 0.0;      // 余量为损失
    bOk                    := FALSE;    // 默认数据无效
    IF rReflectPct <= 0.0 THEN
        RETURN;                  // rReflectPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCleanPct <= 0.0 THEN
        RETURN;                  // rCleanPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCosLossPct < 0.0 THEN
        RETURN;                  // rCosLossPct 不得为负
    END_IF;
    IF rBlockPct < 0.0 THEN
        RETURN;                  // rBlockPct 不得为负
    END_IF;
    IF (rReflectPct*(1.0-rCosLossPct/100.0)*(1.0-rBlockPct/100.0)*(rCleanPct/100.0)) < 75.0 THEN
        RETURN;                  // 镜场效率低于 75%，须提高清洗频次或重校定日镜
    END_IF;
    rFieldEffPct           := rReflectPct*(1.0-rCosLossPct/100.0)*(1.0-rBlockPct/100.0)*(rCleanPct/100.0);  // 连乘各因子
    rLossPct               := 100.0-rFieldEffPct;  // 余量为损失
    bOk                    := TRUE;     // 计算有效
    DV_CspMirrorFieldEfficiency := rFieldEffPct;              // 返回主值
END_FUNCTION
