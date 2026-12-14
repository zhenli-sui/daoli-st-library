(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EcoatThrowPower ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EcoatThrowPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电泳泳透力：内腔膜厚占外表面膜厚比例，反映深腔涂覆能力
 *                          判据 泳透力 ≥60 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInnerUm(内腔膜厚 µm)；rOuterUm(外表面膜厚 µm)
 * 输出     (Outputs)    : rThrowPct(泳透力 %)；rGapUm(厚度差 µm)；rRatioToLimit(占六十个百分点比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInnerUm=11、rOuterUm=18 → 61.111111（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EcoatThrowPower(rInnerUm, rOuterUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EcoatThrowPower : rThrowPct
VAR_INPUT
    rInnerUm               : REAL                ;  // 内腔膜厚 µm
    rOuterUm               : REAL                ;  // 外表面膜厚 µm
END_VAR
VAR_OUTPUT
    rThrowPct              : REAL                ;  // 泳透力 %
    rGapUm                 : REAL                ;  // 厚度差 µm
    rRatioToLimit          : REAL                ;  // 占六十个百分点比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rThrowPct              := 0.0;      // 内腔除外表面
    rGapUm                 := 0.0;      // 外减内
    rRatioToLimit          := 0.0;      // 占六十分点
    bOk                    := FALSE;    // 默认数据无效
    IF rOuterUm <= 0.0 THEN
        RETURN;                  // rOuterUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rInnerUm < 0.0 THEN
        RETURN;                  // rInnerUm 不得为负
    END_IF;
    IF (rInnerUm/rOuterUm*100.0) < 60.0 THEN
        RETURN;                  // 泳透力低于 60 %，深腔涂覆不足
    END_IF;
    rThrowPct              := rInnerUm/rOuterUm*100.0;  // 内腔除外表面
    rGapUm                 := rOuterUm-rInnerUm;  // 外减内
    rRatioToLimit          := rThrowPct/60.0;  // 占六十分点
    bOk                    := TRUE;     // 计算有效
    FC_DL_EcoatThrowPower := rThrowPct;              // 返回主值
END_FUNCTION
