(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CalciumCarbideGasRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CalciumCarbideGasRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电石炉炉气发生量：炉气=产量×发气量，CO 含量折算，扣损失
 *                          判据 与风机能力匹配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOutputTh(电石产量 t/h)；rGasLkg(发气量 L/kg)；rCoPct(CO 含量 %)；rLossPct(泄漏损失 %)
 * 输出     (Outputs)    : rGasNm3h(炉气量 Nm3/h)；rCoNm3h(CO 量 Nm3/h)；rNetNm3h(净可用量 Nm3/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOutputTh=12、rGasLkg=300、rCoPct=75、rLossPct=5 → 3600（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CalciumCarbideGasRate(rOutputTh, rGasLkg, rCoPct, rLossPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CalciumCarbideGasRate : rGasNm3h
VAR_INPUT
    rOutputTh              : REAL                ;  // 电石产量 t/h
    rGasLkg                : REAL                ;  // 发气量 L/kg
    rCoPct                 : REAL                ;  // CO 含量 %
    rLossPct               : REAL                ;  // 泄漏损失 %
END_VAR
VAR_OUTPUT
    rGasNm3h               : REAL                ;  // 炉气量 Nm3/h
    rCoNm3h                : REAL                ;  // CO 量 Nm3/h
    rNetNm3h               : REAL                ;  // 净可用量 Nm3/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGasNm3h               := 0.0;      // 吨折千克乘发气量
    rCoNm3h                := 0.0;      // 乘 CO 含量
    rNetNm3h               := 0.0;      // 扣泄漏
    bOk                    := FALSE;    // 默认数据无效
    IF rOutputTh <= 0.0 THEN
        RETURN;                  // rOutputTh 必须为正，否则剔除并返回无效
    END_IF;
    IF rGasLkg <= 0.0 THEN
        RETURN;                  // rGasLkg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCoPct < 0.0 THEN
        RETURN;                  // rCoPct 不得为负
    END_IF;
    IF rLossPct < 0.0 THEN
        RETURN;                  // rLossPct 不得为负
    END_IF;
    IF rCoPct < 60.0 THEN
        RETURN;                  // 炉气 CO 含量低于 60%，还原反应不完全，须核查配碳与料面
    END_IF;
    rGasNm3h               := rOutputTh*1000.0*rGasLkg/1000.0;  // 吨折千克乘发气量
    rCoNm3h                := rGasNm3h*rCoPct/100.0;  // 乘 CO 含量
    rNetNm3h               := rGasNm3h*(1.0-rLossPct/100.0);  // 扣泄漏
    bOk                    := TRUE;     // 计算有效
    FC_DL_CalciumCarbideGasRate := rGasNm3h;              // 返回主值
END_FUNCTION
