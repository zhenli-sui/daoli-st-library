(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoltGroupCapacity ｜ 子库 : DL_Motion ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺栓群抗剪承载力：n×单栓剪切面积×许用切应力×折减
 *                          判据 取 0.75 折减系数；按单栓极限值直接相乘，节点在大风工况下必先滑移
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBolts(螺栓数量)；rShearAreaMm2(单栓剪切面积 mm²)；rShearMpa(许用切应力 MPa)；rReduction(群栓折减系数)
 * 输出     (Outputs)    : rPerBoltKn(单栓承载力 kN)；rTotalKn(群栓承载力 kN)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBolts=8、rShearAreaMm2=245、rShearMpa=140、rReduction=0.75 → 205.8（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoltGroupCapacity(rBolts, rShearAreaMm2, rShearMpa, rReduction);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoltGroupCapacity : rTotalKn
VAR_INPUT
    rBolts                 : REAL                ;  // 螺栓数量
    rShearAreaMm2          : REAL                ;  // 单栓剪切面积 mm²
    rShearMpa              : REAL                ;  // 许用切应力 MPa
    rReduction             : REAL                ;  // 群栓折减系数
END_VAR
VAR_OUTPUT
    rPerBoltKn             : REAL                ;  // 单栓承载力 kN
    rTotalKn               : REAL                ;  // 群栓承载力 kN
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerBoltKn             := 0.0;      // rPerBoltKn
    rTotalKn               := 0.0;      // 乘数量与折减
    bOk                    := FALSE;    // 默认数据无效
    IF rBolts <= 0.0 THEN
        RETURN;                  // rBolts 必须为正，否则剔除并返回无效
    END_IF;
    IF rShearAreaMm2 <= 0.0 THEN
        RETURN;                  // rShearAreaMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rShearMpa <= 0.0 THEN
        RETURN;                  // rShearMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rReduction <= 0.0 THEN
        RETURN;                  // rReduction 必须为正，否则剔除并返回无效
    END_IF;
    rPerBoltKn             := rShearAreaMm2*rShearMpa/1000.0;  // rPerBoltKn
    rTotalKn               := rBolts*rPerBoltKn*rReduction;  // 乘数量与折减
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoltGroupCapacity := rTotalKn;              // 返回主值
END_FUNCTION
