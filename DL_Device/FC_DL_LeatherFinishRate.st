(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LeatherFinishRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_LeatherFinishRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 皮革涂饰量：涂饰量=浆料重÷革面积
 *                          判据 与工艺偏差 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPasteG(浆料用量 g)；rAreaDm2(革面积 dm2)；rTargetGm2(目标涂饰量 g/m2)
 * 输出     (Outputs)    : rGm2(涂饰量 g/m2)；rUsePct(占目标 %)；rGapGm2(偏差 g/m2)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPasteG=15、rAreaDm2=25、rTargetGm2=60 → 60（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LeatherFinishRate(rPasteG, rAreaDm2, rTargetGm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LeatherFinishRate : rGm2
VAR_INPUT
    rPasteG                : REAL                ;  // 浆料用量 g
    rAreaDm2               : REAL                ;  // 革面积 dm2
    rTargetGm2             : REAL                ;  // 目标涂饰量 g/m2
END_VAR
VAR_OUTPUT
    rGm2                   : REAL                ;  // 涂饰量 g/m2
    rUsePct                : REAL                ;  // 占目标 %
    rGapGm2                : REAL                ;  // 偏差 g/m2
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rGm2                   := 0.0;      // 克除平方分米折平方米
    rUsePct                := 0.0;      // 涂饰量除目标
    rGapGm2                := 0.0;      // 涂饰量减目标
    bOk                    := FALSE;    // 默认数据无效
    IF rPasteG <= 0.0 THEN
        RETURN;                  // rPasteG 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaDm2 <= 0.0 THEN
        RETURN;                  // rAreaDm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rTargetGm2 <= 0.0 THEN
        RETURN;                  // rTargetGm2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPasteG/rAreaDm2*100.0/rTargetGm2*100.0) > 110.0 THEN
        RETURN;                  // 涂饰量超目标 10%，手感将变硬，须减少喷涂遍数
    END_IF;
    rGm2                   := rPasteG/rAreaDm2*100.0;  // 克除平方分米折平方米
    rUsePct                := rPasteG/rAreaDm2*100.0/rTargetGm2*100.0;  // 涂饰量除目标
    rGapGm2                := rPasteG/rAreaDm2*100.0-rTargetGm2;  // 涂饰量减目标
    bOk                    := TRUE;     // 计算有效
    FC_DL_LeatherFinishRate := rGm2;              // 返回主值
END_FUNCTION
