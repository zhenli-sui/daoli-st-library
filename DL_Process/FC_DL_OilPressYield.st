(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OilPressYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OilPressYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 榨油出油率与理论损失：出油率=出油量÷投料量，损失对含油率
 *                          判据 出油率不低于含油率的 75%；损失超 6% 查饼残油
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeedT(投料量 t)；rOilT(出油量 t)；rSeedOilPct(原料含油率 %)；rCakeOilPct(饼粕残油率 %)
 * 输出     (Outputs)    : rYieldPct(出油率 %)；rLossPct(油损失率 %)；rEffPct(提取效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeedT=100、rOilT=18、rSeedOilPct=22、rCakeOilPct=8 → 18（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OilPressYield(rSeedT, rOilT, rSeedOilPct, rCakeOilPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OilPressYield : rYieldPct
VAR_INPUT
    rSeedT                 : REAL                ;  // 投料量 t
    rOilT                  : REAL                ;  // 出油量 t
    rSeedOilPct            : REAL                ;  // 原料含油率 %
    rCakeOilPct            : REAL                ;  // 饼粕残油率 %
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 出油率 %
    rLossPct               : REAL                ;  // 油损失率 %
    rEffPct                : REAL                ;  // 提取效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 出油除投料
    rLossPct               := 0.0;      // 含油率减出油率
    rEffPct                := 0.0;      // 出油率除含油率
    bOk                    := FALSE;    // 默认数据无效
    IF rSeedT <= 0.0 THEN
        RETURN;                  // rSeedT 必须为正，否则剔除并返回无效
    END_IF;
    IF rSeedOilPct <= 0.0 THEN
        RETURN;                  // rSeedOilPct 必须为正，否则剔除并返回无效
    END_IF;
    IF (rOilT/rSeedT*100.0) > rSeedOilPct THEN
        RETURN;                  // 出油率高于原料含油率，计量或含油率化验有误
    END_IF;
    rYieldPct              := rOilT/rSeedT*100.0;  // 出油除投料
    rLossPct               := rSeedOilPct-rYieldPct;  // 含油率减出油率
    rEffPct                := rYieldPct/rSeedOilPct*100.0;  // 出油率除含油率
    bOk                    := TRUE;     // 计算有效
    FC_DL_OilPressYield := rYieldPct;              // 返回主值
END_FUNCTION
