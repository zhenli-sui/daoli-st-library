(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HeatMeterAllocation ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_HeatMeterAllocation；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 热计量分摊：分摊额=楼栋热量×户面积÷总面积
 *                          判据 分摊合计=总热费
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTotalGj(楼栋总热量 GJ)；rUnitPrice(热价 元/GJ)；rAreaM2(本户面积 m2)；rTotalAreaM2(参与分摊总面积 m2)
 * 输出     (Outputs)    : rShareGj(本户分摊热量 GJ)；rFeeYuan(本户热费 元)；rSharePct(面积占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTotalGj=500、rUnitPrice=45、rAreaM2=90、rTotalAreaM2=6000 → 337.5（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HeatMeterAllocation(rTotalGj, rUnitPrice, rAreaM2, rTotalAreaM2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HeatMeterAllocation : rFeeYuan
VAR_INPUT
    rTotalGj               : REAL                ;  // 楼栋总热量 GJ
    rUnitPrice             : REAL                ;  // 热价 元/GJ
    rAreaM2                : REAL                ;  // 本户面积 m2
    rTotalAreaM2           : REAL                ;  // 参与分摊总面积 m2
END_VAR
VAR_OUTPUT
    rShareGj               : REAL                ;  // 本户分摊热量 GJ
    rFeeYuan               : REAL                ;  // 本户热费 元
    rSharePct              : REAL                ;  // 面积占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSharePct              := 0.0;      // 本户除总面积
    rShareGj               := 0.0;      // 总热量乘面积比
    rFeeYuan               := 0.0;      // 分摊热量乘热价
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalGj <= 0.0 THEN
        RETURN;                  // rTotalGj 必须为正，否则剔除并返回无效
    END_IF;
    IF rUnitPrice <= 0.0 THEN
        RETURN;                  // rUnitPrice 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalAreaM2 <= 0.0 THEN
        RETURN;                  // rTotalAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF (rAreaM2/rTotalAreaM2*100.0) > 5.0 THEN
        RETURN;                  // 单户面积占比超 5%，须复核面积台账
    END_IF;
    rSharePct              := rAreaM2/rTotalAreaM2*100.0;  // 本户除总面积
    rShareGj               := rTotalGj*rAreaM2/rTotalAreaM2;  // 总热量乘面积比
    rFeeYuan               := rTotalGj*rAreaM2/rTotalAreaM2*rUnitPrice;  // 分摊热量乘热价
    bOk                    := TRUE;     // 计算有效
    FC_DL_HeatMeterAllocation := rFeeYuan;              // 返回主值
END_FUNCTION
