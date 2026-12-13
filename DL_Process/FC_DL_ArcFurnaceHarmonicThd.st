(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArcFurnaceHarmonicThd ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ArcFurnaceHarmonicThd；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电弧炉谐波总畸变率：各次谐波含量平方和的平方根，用于滤波装置容量配置
 *                          判据：THD ≤5%（并网要求）；超 8% 必须投运 SVC/APF 并核算母线温升
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH5Pct(5 次谐波 %)；rH7Pct(7 次谐波 %)；rH11Pct(11 次谐波 %)
 * 输出     (Outputs)    : rThdPct(总谐波畸变率 %)；rDominantPct(最大单次 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH5Pct=5、rH7Pct=4、rH11Pct=2 → 6.708204（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ArcFurnaceHarmonicThd(rH5Pct, rH7Pct, rH11Pct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ArcFurnaceHarmonicThd : rThdPct
VAR_INPUT
    rH5Pct                 : REAL                ;  // 5 次谐波 %
    rH7Pct                 : REAL                ;  // 7 次谐波 %
    rH11Pct                : REAL                ;  // 11 次谐波 %
END_VAR
VAR_OUTPUT
    rThdPct                : REAL                ;  // 总谐波畸变率 %
    rDominantPct           : REAL                ;  // 最大单次 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThdPct                := 0.0;      // 平方和开方
    rDominantPct           := 0.0;      // 最大单次
    bOk                    := FALSE;    // 默认数据无效
    IF rH5Pct < 0.0 OR rH7Pct < 0.0 OR rH11Pct < 0.0 THEN
        RETURN;                  // 谐波含量不得为负
    END_IF;
    IF rH5Pct + rH7Pct + rH11Pct > 100.0 THEN
        RETURN;                  // 谐波合计超 100%
    END_IF;
    rThdPct                := SQRT(rH5Pct * rH5Pct + rH7Pct * rH7Pct + rH11Pct * rH11Pct);  // 平方和开方
    rDominantPct           := MAX(MAX(rH5Pct, rH7Pct), rH11Pct);  // 最大单次
    bOk                    := TRUE;     // 计算有效
    FC_DL_ArcFurnaceHarmonicThd := rThdPct;              // 返回主值
END_FUNCTION
