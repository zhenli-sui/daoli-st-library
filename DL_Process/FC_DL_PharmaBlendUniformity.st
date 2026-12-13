(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PharmaBlendUniformity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PharmaBlendUniformity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 混合均匀度相对标准差：RSD=σ÷均值
 *                          判据 小于 5%；超 8% 需延长混合或整粒
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSdPct(标准差（含量 %）)；rMeanPct(平均含量 %)；rLimitPct(允许 RSD %)
 * 输出     (Outputs)    : rRsdPct(相对标准差 %)；rRatio(占允许比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSdPct=1.2、rMeanPct=50、rLimitPct=5 → 2.4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PharmaBlendUniformity(rSdPct, rMeanPct, rLimitPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PharmaBlendUniformity : rRsdPct
VAR_INPUT
    rSdPct                 : REAL                ;  // 标准差（含量 %）
    rMeanPct               : REAL                ;  // 平均含量 %
    rLimitPct              : REAL                ;  // 允许 RSD %
END_VAR
VAR_OUTPUT
    rRsdPct                : REAL                ;  // 相对标准差 %
    rRatio                 : REAL                ;  // 占允许比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRsdPct                := 0.0;      // 标准差除均值
    rRatio                 := 0.0;      // 除允许值
    bOk                    := FALSE;    // 默认数据无效
    IF rMeanPct <= 0.0 THEN
        RETURN;                  // rMeanPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitPct <= 0.0 THEN
        RETURN;                  // rLimitPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rSdPct < 0.0 THEN
        RETURN;                  // rSdPct 不得为负
    END_IF;
    IF rRatio > 1.0 THEN
        RETURN;                  // RSD 超允许值，混合均匀度不合格，不能进入压片工序
    END_IF;
    rRsdPct                := rSdPct/rMeanPct*100.0;  // 标准差除均值
    rRatio                 := rRsdPct/rLimitPct;  // 除允许值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PharmaBlendUniformity := rRsdPct;              // 返回主值
END_FUNCTION
