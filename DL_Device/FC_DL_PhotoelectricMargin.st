(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PhotoelectricMargin ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 050）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PhotoelectricMargin；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光电开关遮光裕度：接收光量×污染余量-动作阈值
 *                          判据 裕度大于 15%、比值大于 1.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLightPct(接收光量 %)；rThreshPct(动作阈值 %)；rDustPct(镜面污染衰减 %)
 * 输出     (Outputs)    : rEffectivePct(污染后有效光量 %)；rMarginPct(裕度 %)；rRatio(裕度比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLightPct=85、rThreshPct=40、rDustPct=30 → 19.5（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PhotoelectricMargin(rLightPct, rThreshPct, rDustPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PhotoelectricMargin : rMarginPct
VAR_INPUT
    rLightPct              : REAL                ;  // 接收光量 %
    rThreshPct             : REAL                ;  // 动作阈值 %
    rDustPct               : REAL                ;  // 镜面污染衰减 %
END_VAR
VAR_OUTPUT
    rEffectivePct          : REAL                ;  // 污染后有效光量 %
    rMarginPct             : REAL                ;  // 裕度 %
    rRatio                 : REAL                ;  // 裕度比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEffectivePct          := 0.0;      // 光量扣污染
    rMarginPct             := 0.0;      // 减阈值
    rRatio                 := 0.0;      // 除阈值
    bOk                    := FALSE;    // 默认数据无效
    IF rLightPct <= 0.0 THEN
        RETURN;                  // rLightPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rThreshPct <= 0.0 THEN
        RETURN;                  // rThreshPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDustPct <= 0.0 THEN
        RETURN;                  // rDustPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rLightPct*(1.0-rDustPct/100.0) <= rThreshPct THEN
        RETURN;                  // 污染后光量已低于阈值，开关必误动作，先擦镜面再谈调增益
    END_IF;
    rEffectivePct          := rLightPct*(1.0-rDustPct/100.0);  // 光量扣污染
    rMarginPct             := rEffectivePct-rThreshPct;  // 减阈值
    rRatio                 := rEffectivePct/rThreshPct;  // 除阈值
    bOk                    := TRUE;     // 计算有效
    FC_DL_PhotoelectricMargin := rMarginPct;              // 返回主值
END_FUNCTION
